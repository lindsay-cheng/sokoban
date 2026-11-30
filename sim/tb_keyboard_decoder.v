`timescale 1ns / 1ps

// testbench for keyboard_decoder
module tb_keyboard_decoder;

  reg Clock;
  reg Reset_n;
  reg [7:0] received_data;
  reg received_data_en;

  wire move_up, move_down, move_left, move_right, reset_lvl;
  wire confirm_lvl, exit_lvl;

  integer errors;

  keyboard_decoder dut (
    .Clock(Clock),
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

  // 50 MHz clock (20 ns period)
  initial Clock = 1'b0;
  always #10 Clock = ~Clock;

  // send one scan code byte and check outputs on the next two clocks
  task send_and_check;
    input [7:0] byte_val;
    input [6:0] expected;
    input [8*16-1:0] label;
    begin
      @(negedge Clock);
      received_data = byte_val;
      received_data_en = 1'b1;
      @(posedge Clock);
      #1;
      if ({move_up, move_left, move_down, move_right, reset_lvl, confirm_lvl, exit_lvl} !== expected)
      begin
        $display("FAIL %0s: got %b expected %b at %0t", label,
                 {move_up, move_left, move_down, move_right, reset_lvl, confirm_lvl, exit_lvl}, expected, $time);
        errors = errors + 1;
      end
      @(negedge Clock);
      received_data_en = 1'b0;
      @(posedge Clock);
      #1;
      if ({move_up, move_left, move_down, move_right, reset_lvl, confirm_lvl, exit_lvl} !== 7'b0000000)
      begin
        $display("FAIL %0s pulse lasted >1 cycle at %0t", label, $time);
        errors = errors + 1;
      end
    end
  endtask

  initial begin
    $dumpfile("tb_keyboard_decoder.vcd");
    $dumpvars(0, tb_keyboard_decoder);

    errors = 0;
    Reset_n = 1'b0;
    received_data = 8'h00;
    received_data_en = 1'b0;
    #35;
    Reset_n = 1'b1;

    // W press then release (0xF0, 0x1D)
    send_and_check(8'h1D, 7'b1000000, "W_make");
    send_and_check(8'hF0, 7'b0000000, "W_break_prefix");
    send_and_check(8'h1D, 7'b0000000, "W_break_code");

    // A press then release
    send_and_check(8'h1C, 7'b0100000, "A_make");
    send_and_check(8'hF0, 7'b0000000, "A_break_prefix");
    send_and_check(8'h1C, 7'b0000000, "A_break_code");

    // S, D, R, Enter, Esc presses
    send_and_check(8'h1B, 7'b0010000, "S_make");
    send_and_check(8'h23, 7'b0001000, "D_make");
    send_and_check(8'h2D, 7'b0000100, "R_make");
    send_and_check(8'h5A, 7'b0000010, "Enter_make");
    send_and_check(8'h76, 7'b0000001, "Esc_make");

    // unrecognized key should produce no pulse
    send_and_check(8'h59, 7'b0000000, "Shift_ignored");

    if (errors == 0)
      $display("PASS keyboard_decoder: all tests passed");
    else
      $display("FAIL keyboard_decoder: %0d errors", errors);

    #20;
    $finish;
  end

endmodule
