`timescale 1ns / 1ps

// end-to-end Milestone 2 integration testbench:
// keyboard_decoder -> game_fsm -> map_ram/level1_rom -> vga_renderer -> vga_adapter
module tb_sokoban_m2;

  reg CLOCK_50;
  reg Reset_n;
  reg [7:0] received_data;
  reg received_data_en;

  wire move_up, move_down, move_left, move_right, reset_lvl;
  wire confirm_lvl, exit_lvl;

  wire [7:0] rom_addr;
  wire [2:0] rom_q;
  wire [3:0] lvl_init_x, lvl_init_y;
  wire [2:0] lvl_num_goals;
  wire [7:0] vga_ram_addr, game_ram_addr, ram_addr;
  wire [2:0] game_ram_data, ram_q;
  wire game_ram_wren, ram_wren;
  wire vga_busy;
  wire [3:0] player_x, player_y;
  wire [7:0] move_count;
  wire level_won, redraw_req;
  wire menu_active;
  wire [2:0] selected_lvl;

  wire [7:0] vga_x;
  wire [6:0] vga_y;
  wire [5:0] vga_color;
  wire vga_plot, draw_done;

  wire [7:0] VGA_R, VGA_G, VGA_B;
  wire VGA_HS, VGA_VS, VGA_BLANK_N, VGA_SYNC_N, VGA_CLK;

  integer errors;
  integer frame_pixels;
  integer vga_fd;
  integer vga_active_pixels;
  integer capturing_vga;
  reg prev_vs;

  keyboard_decoder u_kbd (
    .Clock(CLOCK_50),
    .Reset_n(Reset_n),
    .received_data(received_data),
    .received_data_en(received_data_en),
    .move_up(move_up),
    .move_down(move_down),
    .move_left(move_left),
    .move_right(move_right),
    .reset_lvl(reset_lvl),
    .confirm_lvl(confirm_lvl),
    .exit_lvl(exit_lvl)
  );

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

  game_fsm u_game (
    .Clock(CLOCK_50),
    .Reset_n(Reset_n),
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
    .player_x(player_x),
    .player_y(player_y),
    .move_count(move_count),
    .level_won(level_won),
    .redraw_req(redraw_req),
    .menu_active(menu_active),
    .selected_lvl(selected_lvl)
  );

  vga_renderer u_vga_ren (
    .Clock(CLOCK_50),
    .Reset_n(Reset_n),
    .start_draw(redraw_req),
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
    .resetn(Reset_n),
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

  // 50 MHz clock (20 ns period)
  initial CLOCK_50 = 1'b0;
  always #10 CLOCK_50 = ~CLOCK_50;

  // count plotted pixels per redraw
  always @(posedge CLOCK_50)
  begin
    if (Reset_n == 1'b0)
      frame_pixels <= 0;
    else if (redraw_req == 1'b1)
      frame_pixels <= 0;
    else if (vga_plot == 1'b1)
      frame_pixels <= frame_pixels + 1;
  end

  // capture VGA_R/G/B/HS/VS/BLANK_N on VGA_CLK when capturing_vga == 1
  always @(posedge VGA_CLK)
  begin
    if (capturing_vga == 1)
    begin
      $fwrite(vga_fd, "%0d %0d %0d %0d %0d %0d\n",
              VGA_HS, VGA_VS, VGA_BLANK_N, VGA_R, VGA_G, VGA_B);
      if (VGA_BLANK_N === 1'b1)
        vga_active_pixels = vga_active_pixels + 1;
    end
  end

  // send one PS/2 byte for 1 clock cycle
  task send_ps2_byte;
    input [7:0] code;
    begin
      @(negedge CLOCK_50);
      received_data = code;
      received_data_en = 1'b1;
      @(negedge CLOCK_50);
      received_data_en = 1'b0;
    end
  endtask

  // send make + break (0xF0 + code)
  task press_key;
    input [7:0] code;
    begin
      send_ps2_byte(code);
      #60;
      send_ps2_byte(8'hF0);
      #60;
      send_ps2_byte(code);
    end
  endtask

  task check_player;
    input [3:0] exp_x;
    input [3:0] exp_y;
    input [7:0] exp_moves;
    input [8*24-1:0] label;
    begin
      if (player_x !== exp_x || player_y !== exp_y || move_count !== exp_moves)
      begin
        $display("FAIL %0s: pos=(%0d,%0d) moves=%0d expected (%0d,%0d) moves=%0d",
                 label, player_x, player_y, move_count, exp_x, exp_y, exp_moves);
        errors = errors + 1;
      end
    end
  endtask

  task wait_redraw;
    input [8*24-1:0] label;
    begin
      @(posedge draw_done);
      @(negedge CLOCK_50);
      if (frame_pixels !== 17280)
      begin
        $display("FAIL %0s: frame_pixels=%0d expected 17280", label, frame_pixels);
        errors = errors + 1;
      end
      if (vga_busy !== 1'b0)
      begin
        $display("FAIL %0s: vga_busy=%b after draw_done", label, vga_busy);
        errors = errors + 1;
      end
    end
  endtask

  initial begin
    $dumpfile("tb_sokoban_m2.vcd");
    $dumpvars(0, tb_sokoban_m2);

    errors = 0;
    capturing_vga = 0;
    vga_active_pixels = 0;
    vga_fd = 0;
    Reset_n = 1'b0;
    received_data = 8'h00;
    received_data_en = 1'b0;
    #55;
    Reset_n = 1'b1;

    // 1. Initial reset draws menu, then Enter loads Level 1
    wait_redraw("init_menu");
    press_key(8'h5A);
    wait_redraw("init_reset");
    check_player(4'd3, 4'd5, 8'd0, "init_reset");

    // 2. Press D -> move right (3,5) -> (4,5), triggers redraw
    press_key(8'h23);
    wait_redraw("move_D_1");
    check_player(4'd4, 4'd5, 8'd1, "move_D_1");

    // 3. Press W -> wall at (4,4), blocked, no move or redraw
    press_key(8'h1D);
    #200;
    check_player(4'd4, 4'd5, 8'd1, "wall_W_blocked");

    // 4. Press D -> move right (4,5) -> (5,5), triggers redraw
    press_key(8'h23);
    wait_redraw("move_D_2");
    check_player(4'd5, 4'd5, 8'd2, "move_D_2");

    // 5. Press R -> reset level, restores player to (3,5) and redraws
    press_key(8'h2D);
    wait_redraw("reset_R");
    check_player(4'd3, 4'd5, 8'd0, "reset_R");

    // 6. Capture one complete 640x480 VGA frame from vga_adapter signals
    vga_fd = $fopen("sim_vga_frame.txt", "w");
    @(negedge VGA_VS);
    capturing_vga = 1;
    @(negedge VGA_VS);
    capturing_vga = 0;
    $fclose(vga_fd);

    if (vga_active_pixels !== 307200)
    begin
      $display("FAIL vga_frame: active_pixels=%0d expected 307200 (640x480)", vga_active_pixels);
      errors = errors + 1;
    end

    if (errors == 0)
      $display("PASS tb_sokoban_m2: all integration and VGA frame checks passed (307200 VGA pixels)");
    else
      $display("FAIL tb_sokoban_m2: %0d errors", errors);

    $finish;
  end

endmodule
