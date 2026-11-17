`timescale 1ns / 1ps

// testbench for keyboard_decoder
module tb_keyboard_decoder;

  reg Clock;
  reg Reset_n;
  reg [7:0] received_data;
  reg received_data_en;

  wire move_up, move_down, move_left, move_right, reset_lvl;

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
    .reset_lvl(reset_lvl)
  );

  // 50 MHz clock (20 ns period)
  initial Clock = 1'b0;
  always #10 Clock = ~Clock;

  // send one scan code byte and check outputs on the next two clocks
  task send_and_check;
    input [7:0] byte_val;
    input [4:0] expected;
    input [8*16-1:0] label;
    begin
      @(negedge Clock);
      received_data = byte_val;
      received_data_en = 1'b1;
      @(posedge Clock);
      #1;
      if ({move_up, move_left, move_down, move_right, reset_lvl} !== expected)
      begin
        $display("FAIL %0s: got %b expected %b at %0t", label,
                 {move_up, move_left, move_down, move_right, reset_lvl}, expected, $time);
        errors = errors + 1;
      end
      @(negedge Clock);
      received_data_en = 1'b0;
      @(posedge Clock);
      #1;
      if ({move_up, move_left, move_down, move_right, reset_lvl} !== 5'b00000)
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
    send_and_check(8'h1D, 5'b10000, "W_make");
    send_and_check(8'hF0, 5'b00000, "W_break_prefix");
    send_and_check(8'h1D, 5'b00000, "W_break_code");

    // A press then release
    send_and_check(8'h1C, 5'b01000, "A_make");
    send_and_check(8'hF0, 5'b00000, "A_break_prefix");
    send_and_check(8'h1C, 5'b00000, "A_break_code");

    // S, D, R presses
    send_and_check(8'h1B, 5'b00100, "S_make");
    send_and_check(8'h23, 5'b00010, "D_make");
    send_and_check(8'h2D, 5'b00001, "R_make");

    // unrecognized key should produce no pulse
    send_and_check(8'h5A, 5'b00000, "Enter_ignored");

    if (errors == 0)
      $display("PASS keyboard_decoder: all tests passed");
    else
      $display("FAIL keyboard_decoder: %0d errors", errors);

    #20;
    $finish;
  end

endmodule
