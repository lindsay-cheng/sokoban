// top-level DE1-SoC module
module sokoban_top (
  CLOCK_50,
  KEY,
  LEDR,
  VGA_R,
  VGA_G,
  VGA_B,
  VGA_HS,
  VGA_VS,
  VGA_BLANK_N,
  VGA_SYNC_N,
  VGA_CLK
);

  input wire CLOCK_50;
  input wire [3:0] KEY;
  output wire [9:0] LEDR;
  output wire [7:0] VGA_R;
  output wire [7:0] VGA_G;
  output wire [7:0] VGA_B;
  output wire VGA_HS;
  output wire VGA_VS;
  output wire VGA_BLANK_N;
  output wire VGA_SYNC_N;
  output wire VGA_CLK;

  wire reset_n;
  assign reset_n = KEY[0];

  wire [5:0] vga_ram_addr;
  wire [2:0] ram_q;

  map_ram u_ram (
    .address(vga_ram_addr),
    .clock(CLOCK_50),
    .data(3'd0),
    .wren(1'b0),
    .q(ram_q)
  );

  // vga renderer and adapter
  wire start_draw;
  wire [7:0] vga_x;
  wire [6:0] vga_y;
  wire [2:0] vga_color;
  wire vga_plot, draw_done;

  assign start_draw = ~KEY[1];

  vga_renderer u_vga_ren (
    .Clock(CLOCK_50),
    .Reset_n(reset_n),
    .start_draw(start_draw),
    .tile_id(ram_q),
    .ram_addr(vga_ram_addr),
    .vga_x(vga_x),
    .vga_y(vga_y),
    .vga_color(vga_color),
    .vga_plot(vga_plot),
    .draw_done(draw_done)
  );

  vga_adapter u_vga (
    .resetn(reset_n),
    .clock(CLOCK_50),
    .color(vga_color),
    .x(vga_x),
    .y(vga_y),
    .write(vga_plot),
    .VGA_R(VGA_R),
    .VGA_G(VGA_G),
    .VGA_B(VGA_B),
    .VGA_HS(VGA_HS),
    .VGA_VS(VGA_VS),
    .VGA_BLANK_N(VGA_BLANK_N),
    .VGA_SYNC_N(VGA_SYNC_N),
    .VGA_CLK(VGA_CLK)
  );
  defparam u_vga.RESOLUTION = "160x120";
  defparam u_vga.COLOR_DEPTH = 3;
  defparam u_vga.BACKGROUND_IMAGE = "./mif/black.mif";

  assign LEDR[0] = draw_done;
  assign LEDR[9:1] = 9'd0;

endmodule
