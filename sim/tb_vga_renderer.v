`timescale 1ns / 1ps

// testbench for vga_renderer + map_ram
module tb_vga_renderer;

  reg Clock;
  reg Reset_n;
  reg start_draw;

  wire [5:0] ram_addr;
  wire [2:0] tile_id;
  wire [7:0] vga_x;
  wire [6:0] vga_y;
  wire [2:0] vga_color;
  wire vga_plot, draw_done, vga_busy;

  integer pixel_count;
  integer errors;

  map_ram u_ram (
    .address(ram_addr),
    .clock(Clock),
    .data(3'd0),
    .wren(1'b0),
    .q(tile_id)
  );

  vga_renderer dut (
    .Clock(Clock),
    .Reset_n(Reset_n),
    .start_draw(start_draw),
    .tile_id(tile_id),
    .ram_addr(ram_addr),
    .vga_x(vga_x),
    .vga_y(vga_y),
    .vga_color(vga_color),
    .vga_plot(vga_plot),
    .draw_done(draw_done),
    .vga_busy(vga_busy)
  );

  // 50 MHz clock (20 ns period)
  initial Clock = 1'b0;
  always #10 Clock = ~Clock;

  // track every plotted pixel and spot-check key coordinates
  always @(posedge Clock)
  begin
    if (vga_plot == 1'b1)
    begin
      if (vga_busy !== 1'b1)
      begin
        $display("FAIL vga_busy=%b while plotting, expected 1", vga_busy);
        errors = errors + 1;
      end
      pixel_count = pixel_count + 1;
      if (vga_x < 8'd32 || vga_x > 8'd127 || vga_y < 7'd12 || vga_y > 7'd107)
      begin
        $display("FAIL out of bounds: (%0d, %0d)", vga_x, vga_y);
        errors = errors + 1;
      end
      // top-left wall tile (0,0) -> (32,12) should be white (3'b111)
      if (vga_x == 8'd32 && vga_y == 7'd12 && vga_color !== 3'b111)
      begin
        $display("FAIL wall (0,0) color=%b", vga_color);
        errors = errors + 1;
      end
      // player at tile (2,4) -> x=32+24=56, y=12+48=60 should be cyan (3'b011)
      if (vga_x == 8'd56 && vga_y == 7'd60 && vga_color !== 3'b011)
      begin
        $display("FAIL player (2,4) color=%b", vga_color);
        errors = errors + 1;
      end
      // box at tile (4,2) -> x=32+48=80, y=12+24=36 should be red (3'b100)
      if (vga_x == 8'd80 && vga_y == 7'd36 && vga_color !== 3'b100)
      begin
        $display("FAIL box (4,2) color=%b", vga_color);
        errors = errors + 1;
      end
      // goal at tile (2,2) -> x=32+24=56, y=12+24=36 should be yellow (3'b110)
      if (vga_x == 8'd56 && vga_y == 7'd36 && vga_color !== 3'b110)
      begin
        $display("FAIL goal (2,2) color=%b", vga_color);
        errors = errors + 1;
      end
    end
  end

  initial begin
    $dumpfile("tb_vga_renderer.vcd");
    $dumpvars(0, tb_vga_renderer);

    pixel_count = 0;
    errors = 0;
    Reset_n = 1'b0;
    start_draw = 1'b0;
    #35;
    Reset_n = 1'b1;

    if (vga_busy !== 1'b0)
    begin
      $display("FAIL vga_busy=%b after reset, expected 0", vga_busy);
      errors = errors + 1;
    end

    // start one full 8x8 frame draw and wait for draw_done
    @(negedge Clock);
    start_draw = 1'b1;
    @(negedge Clock);
    start_draw = 1'b0;

    @(posedge draw_done);
    #40;

    if (vga_busy !== 1'b0)
    begin
      $display("FAIL vga_busy=%b after draw_done, expected 0", vga_busy);
      errors = errors + 1;
    end

    if (pixel_count !== 9216)
    begin
      $display("FAIL pixel_count=%0d expected 9216", pixel_count);
      errors = errors + 1;
    end

    if (errors == 0)
      $display("PASS vga_renderer: %0d pixels drawn, all checks passed", pixel_count);
    else
      $display("FAIL vga_renderer: %0d errors", errors);

    $finish;
  end

endmodule
