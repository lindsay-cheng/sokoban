`timescale 1ns / 1ps

// testbench for game_fsm + map_ram + level1_rom (Milestone 2 full verification)
module tb_game_fsm;

  reg Clock;
  reg Reset_n;
  reg move_up, move_down, move_left, move_right, reset_lvl;

  wire [7:0] ram_addr, rom_addr;
  wire [2:0] ram_data, ram_q, rom_q;
  wire ram_wren;
  wire [3:0] player_x, player_y;
  wire [7:0] move_count;
  wire level_won, redraw_req;

  integer errors;

  // tile codes for readability
  localparam TILE_FLOOR       = 3'b000;
  localparam TILE_WALL        = 3'b001;
  localparam TILE_GOAL        = 3'b010;
  localparam TILE_BOX         = 3'b011;
  localparam TILE_BOX_GOAL    = 3'b100;
  localparam TILE_PLAYER      = 3'b101;
  localparam TILE_PLAYER_GOAL = 3'b110;
  localparam TILE_WATER       = 3'b111;

  level1_rom u_rom (
    .address(rom_addr),
    .clock(Clock),
    .q(rom_q)
  );

  map_ram u_ram (
    .address(ram_addr),
    .clock(Clock),
    .data(ram_data),
    .wren(ram_wren),
    .q(ram_q)
  );

  game_fsm dut (
    .Clock(Clock),
    .Reset_n(Reset_n),
    .move_up(move_up),
    .move_down(move_down),
    .move_left(move_left),
    .move_right(move_right),
    .reset_lvl(reset_lvl),
    .vga_busy(1'b0),
    .ram_q(ram_q),
    .ram_addr(ram_addr),
    .ram_data(ram_data),
    .ram_wren(ram_wren),
    .rom_q(rom_q),
    .rom_addr(rom_addr),
    .player_x(player_x),
    .player_y(player_y),
    .move_count(move_count),
    .level_won(level_won),
    .redraw_req(redraw_req)
  );

  // 50 MHz clock (20 ns period)
  initial Clock = 1'b0;
  always #10 Clock = ~Clock;

  // helper tasks to pulse inputs cleanly for 1 clock cycle and wait for FSM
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

  task do_reset_lvl;
    begin
      @(negedge Clock); reset_lvl = 1'b1;
      @(negedge Clock); reset_lvl = 1'b0;
      repeat (265) @(posedge Clock);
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

    errors = 0;
    Reset_n = 1'b0;
    move_up = 1'b0;
    move_down = 1'b0;
    move_left = 1'b0;
    move_right = 1'b0;
    reset_lvl = 1'b0;
    #35;
    Reset_n = 1'b1;
    // wait for initial ROM -> RAM level reload after Reset_n
    @(posedge redraw_req); @(negedge Clock);
    check_state(4'd3, 4'd5, 8'd0, 1'b0, "reset_init");

    // 1. Walk right, collide with wall at (4,4), then walk back left to (3,5)
    do_right();
    check_state(4'd4, 4'd5, 8'd1, 1'b0, "walk_right_4_5");
    check_tile(4'd3, 4'd5, TILE_FLOOR,  "old_tile_cleared");
    check_tile(4'd4, 4'd5, TILE_PLAYER, "new_tile_player");

    do_up(); // blocked by wall at (4,4)
    check_state(4'd4, 4'd5, 8'd1, 1'b0, "wall_block_4_4");

    do_left(); // proves RAM write-back cleared (3,5)
    check_state(4'd3, 4'd5, 8'd2, 1'b0, "walk_back_3_5");
    check_tile(4'd3, 4'd5, TILE_PLAYER, "back_at_3_5");
    check_tile(4'd4, 4'd5, TILE_FLOOR,  "cleared_4_5");

    // 2. Push Box2 from (6,6) onto Goal2 (8,6), off Goal2 to (9,6), then test water block at (11,6)
    do_down();  // (3,6), moves=3
    do_right(); // (4,6), moves=4
    do_right(); // (5,6), moves=5
    do_right(); // push Box2 (6,6)->(7,6), player=(6,6), moves=6
    check_state(4'd6, 4'd6, 8'd6, 1'b0, "push_box_to_floor");
    check_tile(4'd6, 4'd6, TILE_PLAYER, "player_at_6_6");
    check_tile(4'd7, 4'd6, TILE_BOX,    "box_at_7_6");

    do_right(); // push Box2 (7,6)->(8,6) onto Goal2 -> BOX_GOAL! moves=7
    check_state(4'd7, 4'd6, 8'd7, 1'b0, "push_box_onto_goal");
    check_tile(4'd8, 4'd6, TILE_BOX_GOAL, "box_green_at_8_6");

    do_right(); // push Box2 OFF Goal2 (8,6)->(9,6) -> back to BOX, player on Goal2! moves=8
    check_state(4'd8, 4'd6, 8'd8, 1'b0, "push_box_off_goal");
    check_tile(4'd8, 4'd6, TILE_PLAYER_GOAL, "player_on_goal_8_6");
    check_tile(4'd9, 4'd6, TILE_BOX,         "box_red_at_9_6");

    do_right(); // push Box2 (9,6)->(10,6), player leaves Goal2 -> Goal2 restored! moves=9
    check_state(4'd9, 4'd6, 8'd9, 1'b0, "leave_goal_tile");
    check_tile(4'd8, 4'd6, TILE_GOAL,   "goal_restored_8_6");
    check_tile(4'd10, 4'd6, TILE_BOX,   "box_at_10_6");

    do_right(); // blocked! water at (11,6) is in front of box at (10,6)
    check_state(4'd9, 4'd6, 8'd9, 1'b0, "box_water_block");
    check_tile(4'd10, 4'd6, TILE_BOX,   "box_stayed_10_6");

    // 3. Mid-game Level Reset (R key)
    do_reset_lvl();
    check_state(4'd3, 4'd5, 8'd0, 1'b0, "mid_reset_lvl");
    check_tile(4'd3, 4'd5, TILE_PLAYER, "reset_player_3_5");
    check_tile(4'd6, 4'd6, TILE_BOX,    "reset_box2_6_6");
    check_tile(4'd10, 4'd6, TILE_FLOOR, "reset_cleared_10_6");
    check_tile(4'd8, 4'd6, TILE_GOAL,   "reset_goal2_8_6");

    // 4. Solve Level 1 completely -> test S_WIN (level_won = 1)
    // Push Box2 (6,6) -> Goal2 (8,6)
    do_down();  // (3,6), 1
    do_right(); // (4,6), 2
    do_right(); // (5,6), 3
    do_right(); // (6,6), 4
    do_right(); // (7,6), 5 (Box2 on Goal2)
    check_tile(4'd8, 4'd6, TILE_BOX_GOAL, "solve_box2_on_goal");

    // Walk to (6,3) and push Box1 (5,3) -> Goal1 (3,3)
    do_up();    // (7,5), 6
    do_up();    // (7,4), 7
    do_up();    // (7,3), 8
    do_left();  // (6,3), 9
    do_left();  // (5,3), 10 (Box1 at 4,3)
    do_left();  // (4,3), 11 (Box1 on Goal1 -> WIN!)
    check_state(4'd4, 4'd3, 8'd11, 1'b1, "level_won_state");
    check_tile(4'd3, 4'd3, TILE_BOX_GOAL, "solve_box1_on_goal");

    // Movement should be locked in S_WIN
    do_right();
    check_state(4'd4, 4'd3, 8'd11, 1'b1, "locked_in_win");

    // Level Reset from S_WIN should exit S_WIN and restore board
    do_reset_lvl();
    check_state(4'd3, 4'd5, 8'd0, 1'b0, "reset_from_win");
    check_tile(4'd5, 4'd3, TILE_BOX,  "win_reset_box1");
    check_tile(4'd3, 4'd3, TILE_GOAL, "win_reset_goal1");

    if (errors == 0)
      $display("PASS game_fsm: all Milestone 2 checks passed");
    else
      $display("FAIL game_fsm: %0d errors", errors);

    $finish;
  end

endmodule
