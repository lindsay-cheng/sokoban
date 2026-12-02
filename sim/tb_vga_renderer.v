`timescale 1ns / 1ps

module tb_vga_renderer;

  reg Clock;
  reg Reset_n;
  reg start_draw;
  reg menu_active;
  reg [2:0] selected_lvl;
  reg level_won;

  wire [7:0] ram_addr;
  wire [2:0] tile_id;
  wire [7:0] vga_x;
  wire [6:0] vga_y;
  wire [5:0] vga_color;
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
    .menu_active(menu_active),
    .selected_lvl(selected_lvl),
    .level_won(level_won),
    .tile_id(tile_id),
    .ram_addr(ram_addr),
    .vga_x(vga_x),
    .vga_y(vga_y),
    .vga_color(vga_color),
    .vga_plot(vga_plot),
    .draw_done(draw_done),
    .vga_busy(vga_busy)
  );

  initial Clock = 1'b0;
  always #10 Clock = ~Clock;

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
      if (vga_x < 8'd8 || vga_x > 8'd151 || vga_y > 7'd119)
      begin
        $display("FAIL out of bounds: (%0d, %0d)", vga_x, vga_y);
        errors = errors + 1;
      end

      if (vga_x == 8'd8 && vga_y == 7'd0 && vga_color !== 6'b000110)
      begin
        $display("FAIL water (0,0) color=%b", vga_color);
        errors = errors + 1;
      end

      if (vga_x == 8'd151 && vga_y == 7'd119 && vga_color !== 6'b000110)
      begin
        $display("FAIL water (11,9) color=%b", vga_color);
        errors = errors + 1;
      end

      if (!menu_active && !level_won && vga_x == 8'd25 && vga_y == 7'd17 && vga_color !== 6'b101010)
      begin
        $display("FAIL wall (1,1) color=%b", vga_color);
        errors = errors + 1;
      end

      if (!menu_active && !level_won && vga_x == 8'd49 && vga_y == 7'd42 && vga_color !== 6'b100100)
      begin
        $display("FAIL goal (3,3) color=%b", vga_color);
        errors = errors + 1;
      end

      if (!menu_active && !level_won && vga_x == 8'd73 && vga_y == 7'd41 && vga_color !== 6'b111111)
      begin
        $display("FAIL box (5,3) color=%b", vga_color);
        errors = errors + 1;
      end

      if (!menu_active && !level_won && vga_x == 8'd49 && vga_y == 7'd66 && vga_color !== 6'b011001)
      begin
        $display("FAIL player (3,5) color=%b", vga_color);
        errors = errors + 1;
      end

      if (!menu_active && !level_won && vga_x == 8'd56 && vga_y == 7'd60 && vga_color !== 6'b111001)
      begin
        $display("FAIL floor (4,5) color=%b", vga_color);
        errors = errors + 1;
      end

      if (!menu_active && !level_won && vga_x == 8'd57 && vga_y == 7'd62 && vga_color !== 6'b111000)
      begin
        $display("FAIL floor (4,5) ripple color=%b", vga_color);
        errors = errors + 1;
      end

      if (menu_active && vga_x == 8'd52 && vga_y == 7'd14 && vga_color !== 6'b010000)
      begin
        $display("FAIL menu title color=%b", vga_color);
        errors = errors + 1;
      end

      if (!menu_active && level_won && vga_x == 8'd44 && vga_y == 7'd48 && vga_color !== 6'b010000)
      begin
        $display("FAIL win banner border color=%b", vga_color);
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
    menu_active = 1'b0;
    selected_lvl = 3'd0;
    level_won = 1'b0;
    #35;
    Reset_n = 1'b1;

    if (vga_busy !== 1'b0)
    begin
      $display("FAIL vga_busy=%b after reset, expected 0", vga_busy);
      errors = errors + 1;
    end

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

    if (pixel_count !== 17280)
    begin
      $display("FAIL pixel_count=%0d expected 17280", pixel_count);
      errors = errors + 1;
    end

    pixel_count = 0;
    menu_active = 1'b1;
    selected_lvl = 3'd2;
    @(negedge Clock);
    start_draw = 1'b1;
    @(negedge Clock);
    start_draw = 1'b0;
    @(posedge draw_done);
    #40;
    if (pixel_count !== 17280)
    begin
      $display("FAIL menu pixel_count=%0d expected 17280", pixel_count);
      errors = errors + 1;
    end

    pixel_count = 0;
    menu_active = 1'b0;
    level_won = 1'b1;
    @(negedge Clock);
    start_draw = 1'b1;
    @(negedge Clock);
    start_draw = 1'b0;
    @(posedge draw_done);
    #40;
    if (pixel_count !== 17280)
    begin
      $display("FAIL win pixel_count=%0d expected 17280", pixel_count);
      errors = errors + 1;
    end

    if (errors == 0)
      $display("PASS vga_renderer: %0d pixels drawn, all checks passed", pixel_count);
    else
      $display("FAIL vga_renderer: %0d errors", errors);

    $finish;
  end

endmodule
