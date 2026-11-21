`timescale 1ns / 1ps

// testbench for game_fsm + map_ram
module tb_game_fsm;

  reg Clock;
  reg Reset_n;
  reg move_up, move_down, move_left, move_right, reset_lvl;

  wire [7:0] ram_addr;
  wire [2:0] ram_data, ram_q;
  wire ram_wren;
  wire [7:0] rom_addr;
  wire [2:0] rom_q;
  wire [3:0] player_x, player_y;
  wire [7:0] move_count;
  wire level_won, redraw_req;

  integer errors;

  parameter TILE_WALL_TB = 3'b001;

  map_ram u_ram (
    .address(ram_addr),
    .clock(Clock),
    .data(ram_data),
    .wren(ram_wren),
    .q(ram_q)
  );

  level1_rom u_rom (
    .address(rom_addr),
    .clock(Clock),
    .q(rom_q)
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

  task check_state;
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
    // wait for the level copy to finish
    @(posedge redraw_req); @(negedge Clock);
    check_state(4'd3, 4'd5, 8'd0, "reset_init");

    // 1. Valid move right: (3,5) -> (4,5), move_count = 1
    @(negedge Clock); move_right = 1'b1;
    @(negedge Clock); move_right = 1'b0;
    #100;
    check_state(4'd4, 4'd5, 8'd1, "move_right_4_5");

    // 2. Rock collision up: tries (4,4) which is a wall -> stays at (4,5), move_count stays 1
    @(negedge Clock); move_up = 1'b1;
    @(negedge Clock); move_up = 1'b0;
    #100;
    check_state(4'd4, 4'd5, 8'd1, "wall_up_4_4");

    // 3. Valid move right: (4,5) -> (5,5), move_count = 2
    @(negedge Clock); move_right = 1'b1;
    @(negedge Clock); move_right = 1'b0;
    #100;
    check_state(4'd5, 4'd5, 8'd2, "move_right_5_5");

    // 4. Reset then move left to (1,5) and test water border collision at (0,5)
    // dirty a map tile, then KEY0 reset should restore it from the rom
    u_ram.mem[8'h53] = TILE_WALL_TB;
    @(negedge Clock); Reset_n = 1'b0;
    @(negedge Clock); Reset_n = 1'b1;
    @(posedge redraw_req); @(negedge Clock);
    check_state(4'd3, 4'd5, 8'd0, "re_reset");
    if (u_ram.mem[8'h53] !== 3'b101)
    begin
      $display("FAIL map not restored: tile (3,5)=%b expected 101", u_ram.mem[8'h53]);
      errors = errors + 1;
    end

    @(negedge Clock); move_left = 1'b1;
    @(negedge Clock); move_left = 1'b0;
    #100;
    check_state(4'd2, 4'd5, 8'd1, "move_left_2_5");

    @(negedge Clock); move_left = 1'b1;
    @(negedge Clock); move_left = 1'b0;
    #100;
    check_state(4'd1, 4'd5, 8'd2, "move_left_1_5");

    @(negedge Clock); move_left = 1'b1;
    @(negedge Clock); move_left = 1'b0;
    #100;
    check_state(4'd1, 4'd5, 8'd2, "water_left_0_5");

    if (errors == 0)
      $display("PASS game_fsm: all checks passed");
    else
      $display("FAIL game_fsm: %0d errors", errors);

    $finish;
  end

endmodule
