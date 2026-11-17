// PS/2 keyboard decoder for WASD and R
module keyboard_decoder (
  Clock,
  Reset_n,
  received_data,
  received_data_en,
  move_up,
  move_down,
  move_left,
  move_right,
  reset_lvl
);

  input wire Clock;
  input wire Reset_n;
  input wire [7:0] received_data;
  input wire received_data_en;

  output reg move_up;
  output reg move_down;
  output reg move_left;
  output reg move_right;
  output reg reset_lvl;

  // scan codes
  parameter KEY_W = 8'h1D;
  parameter KEY_A = 8'h1C;
  parameter KEY_S = 8'h1B;
  parameter KEY_D = 8'h23;
  parameter KEY_R = 8'h2D;
  parameter KEY_BREAK = 8'hF0;

  parameter S_IDLE = 1'b0;
  parameter S_BREAK = 1'b1;

  reg y_Q, Y_D;

  always @(*)
  begin: state_table
    Y_D = y_Q;
    case (y_Q)
      S_IDLE: begin
        // check for 0xF0 break code
      end
      S_BREAK: begin
        // skip released key byte
      end
      default: Y_D = S_IDLE;
    endcase
  end

  always @(posedge Clock)
  begin: state_FFs
    if (Reset_n == 1'b0)
      y_Q <= S_IDLE;
    else
      y_Q <= Y_D;
  end

  // output 1-cycle movement pulses
  always @(posedge Clock)
  begin: pulse_outputs
    if (Reset_n == 1'b0)
    begin
      move_up <= 1'b0;
      move_down <= 1'b0;
      move_left <= 1'b0;
      move_right <= 1'b0;
      reset_lvl <= 1'b0;
    end
    else
    begin
      move_up <= 1'b0;
      move_down <= 1'b0;
      move_left <= 1'b0;
      move_right <= 1'b0;
      reset_lvl <= 1'b0;

      // decode received_data here
    end
  end

endmodule
