// top-level DE1-SoC module
module sokoban_top (
  CLOCK_50,
  KEY,
  PS2_CLK,
  PS2_DAT,
  LEDR,
  HEX0,
  HEX1,
  HEX2,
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
  inout wire PS2_CLK;
  inout wire PS2_DAT;
  output wire [9:0] LEDR;
  output wire [6:0] HEX0;
  output wire [6:0] HEX1;
  output wire [6:0] HEX2;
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

  // PS/2 controller and keyboard decoder
  wire [7:0] ps2_data;
  wire ps2_en;
  wire move_up, move_down, move_left, move_right, reset_lvl;

  PS2_Controller u_ps2 (
    .CLOCK_50(CLOCK_50),
    .reset(~reset_n),
    .the_command(8'd0),
    .send_command(1'b0),
    .PS2_CLK(PS2_CLK),
    .PS2_DAT(PS2_DAT),
    .command_was_sent(),
    .error_communication_timed_out(),
    .received_data(ps2_data),
    .received_data_en(ps2_en)
  );

  wire confirm_lvl, exit_lvl;

  keyboard_decoder u_kbd (
    .Clock(CLOCK_50),
    .Reset_n(reset_n),
    .received_data(ps2_data),
    .received_data_en(ps2_en),
    .move_up(move_up),
    .move_down(move_down),
    .move_left(move_left),
    .move_right(move_right),
    .reset_lvl(reset_lvl),
    .confirm_lvl(confirm_lvl),
    .exit_lvl(exit_lvl)
  );

  // Multi-level ROM, Map RAM, and 2-to-1 RAM mux controlled by vga_busy
  wire [7:0] rom_addr;
  wire [2:0] rom_q;
  wire [3:0] lvl_init_x, lvl_init_y;
  wire [2:0] lvl_num_goals;
  wire [7:0] vga_ram_addr, game_ram_addr, ram_addr;
  wire [2:0] game_ram_data, ram_q;
  wire game_ram_wren, ram_wren;
  wire vga_busy;
  wire level_won, redraw_req;
  wire menu_active;
  wire [2:0] selected_lvl;
  wire [7:0] move_count;

  level_rom u_rom (
    .level_sel(selected_lvl),
    .address(rom_addr),
    .clock(CLOCK_50),
    .q(rom_q),
    .init_x(lvl_init_x),
    .init_y(lvl_init_y),
    .num_goals(lvl_num_goals)
  );

  assign ram_addr = vga_busy ? vga_ram_addr : game_ram_addr;
  assign ram_wren = vga_busy ? 1'b0 : game_ram_wren;

  map_ram u_ram (
    .address(ram_addr),
    .clock(CLOCK_50),
    .data(game_ram_data),
    .wren(ram_wren),
    .q(ram_q)
  );

  // game FSM
  game_fsm u_game (
    .Clock(CLOCK_50),
    .Reset_n(reset_n),
    .move_up(move_up),
    .move_down(move_down),
    .move_left(move_left),
    .move_right(move_right),
    .reset_lvl(reset_lvl),
    .confirm_lvl(confirm_lvl),
    .exit_lvl(exit_lvl),
    .vga_busy(vga_busy),
    .ram_q(ram_q),
    .ram_addr(game_ram_addr),
    .ram_data(game_ram_data),
    .ram_wren(game_ram_wren),
    .rom_q(rom_q),
    .rom_addr(rom_addr),
    .init_x(lvl_init_x),
    .init_y(lvl_init_y),
    .num_goals(lvl_num_goals),
    .player_x(),
    .player_y(),
    .move_count(move_count),
    .level_won(level_won),
    .redraw_req(redraw_req),
    .menu_active(menu_active),
    .selected_lvl(selected_lvl)
  );

  // 7-seg move counter
  wire [3:0] move_ones = move_count % 8'd10;
  wire [3:0] move_tens = (move_count / 8'd10) % 8'd10;
  wire [3:0] move_hundreds = move_count / 8'd100;

  hex_decoder u_hex0 (.hex_digit(move_ones), .segments(HEX0));
  hex_decoder u_hex1 (.hex_digit(move_tens), .segments(HEX1));
  hex_decoder u_hex2 (.hex_digit(move_hundreds), .segments(HEX2));

  // vga renderer and adapter
  wire start_draw;
  wire [7:0] vga_x;
  wire [6:0] vga_y;
  wire [5:0] vga_color;
  wire vga_plot, draw_done;

  assign start_draw = redraw_req;

  vga_renderer u_vga_ren (
    .Clock(CLOCK_50),
    .Reset_n(reset_n),
    .start_draw(start_draw),
    .menu_active(menu_active),
    .selected_lvl(selected_lvl),
    .level_won(level_won),
    .tile_id(ram_q),
    .ram_addr(vga_ram_addr),
    .vga_x(vga_x),
    .vga_y(vga_y),
    .vga_color(vga_color),
    .vga_plot(vga_plot),
    .draw_done(draw_done),
    .vga_busy(vga_busy)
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
  defparam u_vga.COLOR_DEPTH = 6;
  defparam u_vga.BACKGROUND_IMAGE = "./mif/black.mif";

  assign LEDR[0] = level_won;
  assign LEDR[1] = draw_done;
  assign LEDR[9:2] = 8'd0;

endmodule
