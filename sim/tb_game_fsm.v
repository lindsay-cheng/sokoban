`timescale 1ns / 1ps

// testbench skeleton for game_fsm + map_ram
module tb_game_fsm;

  reg Clock;
  reg Reset_n;
  reg move_up, move_down, move_left, move_right, reset_lvl;

  wire [5:0] ram_addr;
  wire [2:0] ram_data, ram_q;
  wire ram_wren;
  wire [2:0] player_x, player_y;
  wire [7:0] move_count;
  wire level_won, redraw_req;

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
    .ram_q(ram_q),
    .ram_addr(ram_addr),
    .ram_data(ram_data),
    .ram_wren(ram_wren),
    .player_x(player_x),
    .player_y(player_y),
    .move_count(move_count),
    .level_won(level_won),
    .redraw_req(redraw_req)
  );

  // 50 MHz clock (20 ns period)
  initial Clock = 1'b0;
  always #10 Clock = ~Clock;

  initial begin
    $dumpfile("tb_game_fsm.vcd");
    $dumpvars(0, tb_game_fsm);

    Reset_n = 1'b0;
    move_up = 1'b0;
    move_down = 1'b0;
    move_left = 1'b0;
    move_right = 1'b0;
    reset_lvl = 1'b0;
    #35;
    Reset_n = 1'b1;

    // add movement and wall-collision stimulus here
    @(negedge Clock);
    move_right = 1'b1;
    @(negedge Clock);
    move_right = 1'b0;
    #200;

    $finish;
  end

endmodule
