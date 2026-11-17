// top-level DE1-SoC module
module sokoban_top (
  CLOCK_50,
  SW,
  KEY,
  LEDR,
  PS2_CLK,
  PS2_DAT,
  HEX5,
  HEX4,
  HEX3,
  HEX2,
  HEX1,
  HEX0,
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
  input wire [9:0] SW;
  input wire [3:0] KEY;
  output wire [9:0] LEDR;
  inout wire PS2_CLK;
  inout wire PS2_DAT;
  output wire [6:0] HEX5, HEX4, HEX3, HEX2, HEX1, HEX0;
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

  // keyboard signals
  wire [7:0] ps2_data;
  wire ps2_data_en;
  wire move_up, move_down, move_left, move_right, reset_lvl;

  // hook up PS2_Controller here for milestone 2
  assign ps2_data = 8'd0;
  assign ps2_data_en = 1'b0;

  keyboard_decoder u_kbd (
    .Clock(CLOCK_50),
    .Reset_n(reset_n),
    .received_data(ps2_data),
    .received_data_en(ps2_data_en),
    .move_up(move_up),
    .move_down(move_down),
    .move_left(move_left),
    .move_right(move_right),
    .reset_lvl(reset_lvl)
  );

  // map ram and game fsm signals
  wire [5:0] game_ram_addr, vga_ram_addr, mux_ram_addr;
  wire [2:0] game_ram_data, ram_q;
  wire game_ram_wren;
  wire [2:0] player_x, player_y;
  wire [7:0] move_count;
  wire level_won, redraw_req;

  // mux ram address between game_fsm and vga_renderer in milestone 2
  assign mux_ram_addr = vga_ram_addr;

  map_ram u_ram (
    .address(mux_ram_addr),
    .clock(CLOCK_50),
    .data(game_ram_data),
    .wren(game_ram_wren),
    .q(ram_q)
  );

  game_fsm u_game (
    .Clock(CLOCK_50),
    .Reset_n(reset_n),
    .move_up(move_up),
    .move_down(move_down),
    .move_left(move_left),
    .move_right(move_right),
    .reset_lvl(reset_lvl),
    .ram_q(ram_q),
    .ram_addr(game_ram_addr),
    .ram_data(game_ram_data),
    .ram_wren(game_ram_wren),
    .player_x(player_x),
    .player_y(player_y),
    .move_count(move_count),
    .level_won(level_won),
    .redraw_req(redraw_req)
  );

  // vga renderer and adapter
  wire start_draw;
  wire [7:0] vga_x;
  wire [6:0] vga_y;
  wire [2:0] vga_color;
  wire vga_plot, draw_done;

  // KEY[1] triggers static draw for milestone 1
  assign start_draw = ~KEY[1] | redraw_req;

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

  // 7-seg and LEDs
  hex7seg u_h0 (.hex(move_count[3:0]), .display(HEX0));
  hex7seg u_h1 (.hex(move_count[7:4]), .display(HEX1));
  assign HEX2 = 7'b1111111;
  assign HEX3 = 7'b1111111;
  assign HEX4 = 7'b1111111;
  assign HEX5 = 7'b1111111;

  assign LEDR[0] = level_won;
  assign LEDR[1] = draw_done;
  assign LEDR[9:2] = 8'd0;

endmodule
