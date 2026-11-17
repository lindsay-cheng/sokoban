`timescale 1ns / 1ps

// testbench skeleton for keyboard_decoder
module tb_keyboard_decoder;

  reg Clock;
  reg Reset_n;
  reg [7:0] received_data;
  reg received_data_en;

  wire move_up, move_down, move_left, move_right, reset_lvl;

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

  // helper task to send one byte from PS2_Controller
  task send_byte;
    input [7:0] byte_val;
    begin
      @(negedge Clock);
      received_data = byte_val;
      received_data_en = 1'b1;
      @(negedge Clock);
      received_data_en = 1'b0;
    end
  endtask

  initial begin
    $dumpfile("tb_keyboard_decoder.vcd");
    $dumpvars(0, tb_keyboard_decoder);

    Reset_n = 1'b0;
    received_data = 8'h00;
    received_data_en = 1'b0;
    #35;
    Reset_n = 1'b1;

    // test W press and release, add A/S/D/R tests below
    send_byte(8'h1D);
    #40;
    send_byte(8'hF0);
    send_byte(8'h1D);
    #40;

    $finish;
  end

endmodule
