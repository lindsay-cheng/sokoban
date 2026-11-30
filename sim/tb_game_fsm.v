`timescale 1ns / 1ps

// testbench for game_fsm + map_ram + level_rom (Milestone 3 menu, multi-level, Esc exit, win->menu)
module tb_game_fsm;

  reg Clock;
  reg Reset_n;
  reg move_up, move_down, move_left, move_right;
  reg reset_lvl, confirm_lvl, exit_lvl;

  wire [7:0] ram_addr, rom_addr;
  wire [2:0] ram_data, ram_q, rom_q;
  wire ram_wren;
  wire [3:0] init_x, init_y;
  wire [2:0] num_goals;
  wire [3:0] player_x, player_y;
  wire [7:0] move_count;
  wire level_won, redraw_req, menu_active;
  wire [2:0] selected_lvl;

  integer errors;

  localparam TILE_FLOOR       = 3'b000;
  localparam TILE_WALL        = 3'b001;
  localparam TILE_GOAL        = 3'b010;
  localparam TILE_BOX         = 3'b011;
  localparam TILE_BOX_GOAL    = 3'b100;
  localparam TILE_PLAYER      = 3'b101;
  localparam TILE_PLAYER_GOAL = 3'b110;
  localparam TILE_WATER       = 3'b111;

  level_rom u_rom (
    .level_sel(selected_lvl),
    .address(rom_addr),
    .clock(Clock),
    .q(rom_q),
    .init_x(init_x),
    .init_y(init_y),
    .num_goals(num_goals)
  );

  map_ram u_ram (
    .address(ram_addr),
    .clock(Clock),
    .data(ram_data),
    .wren(ram_wren),
    .q(ram_q)
  );

  // override WIN_DELAY to 10 cycles for fast ModelSim verification
  game_fsm #(.WIN_DELAY(28'd10)) dut (
    .Clock(Clock),
    .Reset_n(Reset_n),
    .move_up(move_up),
    .move_down(move_down),
    .move_left(move_left),
    .move_right(move_right),
    .reset_lvl(reset_lvl),
    .confirm_lvl(confirm_lvl),
    .exit_lvl(exit_lvl),
    .vga_busy(1'b0),
    .ram_q(ram_q),
    .ram_addr(ram_addr),
    .ram_data(ram_data),
    .ram_wren(ram_wren),
    .rom_q(rom_q),
    .rom_addr(rom_addr),
    .init_x(init_x),
    .init_y(init_y),
    .num_goals(num_goals),
    .player_x(player_x),
    .player_y(player_y),
    .move_count(move_count),
    .level_won(level_won),
    .redraw_req(redraw_req),
    .menu_active(menu_active),
    .selected_lvl(selected_lvl)
  );

  // 50 MHz clock (20 ns period)
  initial Clock = 1'b0;
  always #10 Clock = ~Clock;

  task do_up;
    begin
      @(negedge Clock); move_up = 1'b1;
      @(negedge Clock); move_up = 1'b0;
      repeat (12) @(posedge Clock);
    end
  endtask

  task do_down;
    begin
      @(negedge Clock); move_down = 1'b1;
      @(negedge Clock); move_down = 1'b0;
      repeat (12) @(posedge Clock);
    end
  endtask

  task do_left;
    begin
      @(negedge Clock); move_left = 1'b1;
      @(negedge Clock); move_left = 1'b0;
      repeat (12) @(posedge Clock);
    end
  endtask

  task do_right;
    begin
      @(negedge Clock); move_right = 1'b1;
      @(negedge Clock); move_right = 1'b0;
      repeat (12) @(posedge Clock);
    end
  endtask

  task do_confirm;
    begin
      @(negedge Clock); confirm_lvl = 1'b1;
      @(negedge Clock); confirm_lvl = 1'b0;
      repeat (265) @(posedge Clock);
    end
  endtask

  task do_exit;
    begin
      @(negedge Clock); exit_lvl = 1'b1;
      @(negedge Clock); exit_lvl = 1'b0;
      repeat (4) @(posedge Clock);
    end
  endtask

  task do_reset_lvl;
    begin
      @(negedge Clock); reset_lvl = 1'b1;
      @(negedge Clock); reset_lvl = 1'b0;
      repeat (265) @(posedge Clock);
    end
  endtask

  task check_menu;
    input exp_menu;
    input [2:0] exp_lvl;
    input [8*28-1:0] label;
    begin
      if (menu_active !== exp_menu || selected_lvl !== exp_lvl)
      begin
        $display("FAIL %0s: menu=%0b lvl=%0d expected menu=%0b lvl=%0d",
                 label, menu_active, selected_lvl, exp_menu, exp_lvl);
        errors = errors + 1;
      end
    end
  endtask

  task check_state;
    input [3:0] exp_x;
    input [3:0] exp_y;
    input [7:0] exp_moves;
    input exp_won;
    input [8*28-1:0] label;
    begin
      if (player_x !== exp_x || player_y !== exp_y || move_count !== exp_moves || level_won !== exp_won)
      begin
        $display("FAIL %0s: pos=(%0d,%0d) moves=%0d won=%0b expected (%0d,%0d) moves=%0d won=%0b",
                 label, player_x, player_y, move_count, level_won, exp_x, exp_y, exp_moves, exp_won);
        errors = errors + 1;
      end
    end
  endtask

  task check_tile;
    input [3:0] tx;
    input [3:0] ty;
    input [2:0] exp_tile;
    input [8*28-1:0] label;
    begin
      if (u_ram.mem[{ty, tx}] !== exp_tile)
      begin
        $display("FAIL %0s: tile(%0d,%0d)=%0d expected %0d",
                 label, tx, ty, u_ram.mem[{ty, tx}], exp_tile);
        errors = errors + 1;
      end
    end
  endtask

  initial begin
    $dumpfile("tb_game_fsm.vcd");
    $dumpvars(0, tb_game_fsm);

    errors      = 0;
    Reset_n     = 1'b0;
    move_up     = 1'b0;
    move_down   = 1'b0;
    move_left   = 1'b0;
    move_right  = 1'b0;
    reset_lvl   = 1'b0;
    confirm_lvl = 1'b0;
    exit_lvl    = 1'b0;
    #35;
    Reset_n = 1'b1;
    repeat (3) @(posedge Clock);

    // 1. Starts in S_MENU at selected_lvl = 0
    check_menu(1'b1, 3'd0, "boot_in_menu");

    // 2. Test W/S menu navigation + wraparound (0 -> 4 -> 0 -> 1)
    do_up();
    check_menu(1'b1, 3'd4, "menu_wrap_up_to_4");
    do_down();
    check_menu(1'b1, 3'd0, "menu_wrap_down_to_0");
    do_down();
    check_menu(1'b1, 3'd1, "menu_select_lvl2");

    // 3. Confirm Level 2 -> loads Level 2 from level_rom, init=(4,3)
    do_confirm();
    check_menu(1'b0, 3'd1, "lvl2_active");
    check_state(4'd4, 4'd3, 8'd0, 1'b0, "lvl2_init_pos");
    check_tile(4'd4, 4'd3, TILE_PLAYER, "lvl2_player_4_3");
    check_tile(4'd5, 4'd3, TILE_BOX,    "lvl2_box1_5_3");
    check_tile(4'd6, 4'd3, TILE_BOX,    "lvl2_box2_6_3");

    // Walk up in Level 2, then press Esc (exit_lvl) to abort back to S_MENU
    do_up();
    check_state(4'd4, 4'd2, 8'd1, 1'b0, "lvl2_walk_up");
    do_exit();
    check_menu(1'b1, 3'd1, "esc_back_to_menu");

    // 4. Select Level 5 (selected_lvl = 4), load it, verify init=(6,6) & boxes, then Esc back
    do_down(); // 2
    do_down(); // 3
    do_down(); // 4
    check_menu(1'b1, 3'd4, "menu_select_lvl5");
    do_confirm();
    check_menu(1'b0, 3'd4, "lvl5_active");
    check_state(4'd6, 4'd6, 8'd0, 1'b0, "lvl5_init_pos");
    check_tile(4'd6, 4'd6, TILE_PLAYER, "lvl5_player_6_6");
    check_tile(4'd5, 4'd4, TILE_BOX,    "lvl5_box1_5_4");
    check_tile(4'd6, 4'd5, TILE_BOX,    "lvl5_box3_6_5");
    do_exit();
    check_menu(1'b1, 3'd4, "lvl5_esc_to_menu");

    // 5. Select Level 1 (wrap 4 -> 0), solve it -> verify S_WIN -> auto delay returns to S_MENU
    do_down(); // 0
    check_menu(1'b1, 3'd0, "menu_select_lvl1");
    do_confirm();
    check_state(4'd7, 4'd5, 8'd0, 1'b0, "lvl1_loaded");

    // Solve Level 1 (Microban #21) in 17 moves: SAAWSAWAWWDSDSSAW
    do_down();  // 1
    do_left();  // 2
    do_left();  // 3
    do_up();    // 4
    do_down();  // 5
    do_left();  // 6
    do_up();    // 7
    do_left();  // 8
    do_up();    // 9
    do_up();    // 10
    do_right(); // 11
    do_down();  // 12
    do_right(); // 13
    do_down();  // 14
    do_down();  // 15
    do_left();  // 16
    // Final winning push (W): check level_won asserts, then wait for WIN_DELAY -> S_MENU
    @(negedge Clock); move_up = 1'b1;
    @(negedge Clock); move_up = 1'b0;
    repeat (11) @(posedge Clock);
    check_state(4'd4, 4'd5, 8'd17, 1'b1, "lvl1_in_S_WIN");

    // Wait past WIN_DELAY (10 cycles) -> should automatically return to S_MENU
    repeat (15) @(posedge Clock);
    check_menu(1'b1, 3'd0, "win_delay_to_menu");
    if (level_won !== 1'b0)
    begin
      $display("FAIL win_delay_clear: level_won=%0b expected 0", level_won);
      errors = errors + 1;
    end

    if (errors == 0)
      $display("PASS game_fsm: all Milestone 3 checks passed");
    else
      $display("FAIL game_fsm: %0d errors", errors);

    $finish;
  end

endmodule
