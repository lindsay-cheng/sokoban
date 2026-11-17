`timescale 1ns / 1ps

// testbench skeleton for vga_renderer + map_ram
module tb_vga_renderer;

  reg Clock;
  reg Reset_n;
  reg start_draw;

  wire [5:0] ram_addr;
  wire [2:0] tile_id;
  wire [7:0] vga_x;
  wire [6:0] vga_y;
  wire [2:0] vga_color;
  wire vga_plot, draw_done;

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
    .draw_done(draw_done)
  );

  // 50 MHz clock (20 ns period)
  initial Clock = 1'b0;
  always #10 Clock = ~Clock;

  initial begin
    $dumpfile("tb_vga_renderer.vcd");
    $dumpvars(0, tb_vga_renderer);

    Reset_n = 1'b0;
    start_draw = 1'b0;
    #35;
    Reset_n = 1'b1;

    // trigger a frame draw and verify tile coordinates
    @(negedge Clock);
    start_draw = 1'b1;
    @(negedge Clock);
    start_draw = 1'b0;
    #2000;

    $finish;
  end

endmodule
