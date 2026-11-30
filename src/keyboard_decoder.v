// decodes PS/2 set-2 scan codes into single-cycle pulses
module keyboard_decoder (
  Clock,
  Reset_n,
  received_data,
  received_data_en,
  move_up,
  move_down,
  move_left,
  move_right,
  reset_lvl,
  confirm_lvl,
  exit_lvl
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
  output reg confirm_lvl;
  output reg exit_lvl;

  // scan codes
  parameter KEY_W = 8'h1D;
  parameter KEY_A = 8'h1C;
  parameter KEY_S = 8'h1B;
  parameter KEY_D = 8'h23;
  parameter KEY_R = 8'h2D;
  parameter KEY_ENTER = 8'h5A;
  parameter KEY_ESC = 8'h76;
  parameter KEY_BREAK = 8'hF0;

  parameter S_IDLE = 1'b0;
  parameter S_BREAK = 1'b1;

  reg y_Q, Y_D;

  // next-state logic to filter 0xF0 key-release bytes
  // reads y_Q (curr state) and writes Y_D (next state)
  always @(*)
  begin: state_table
    Y_D = y_Q;
    case (y_Q)
      S_IDLE: begin // eq 0
        if (received_data_en == 1'b1 && received_data == KEY_BREAK) // if new byte arrived and user just let go of key
          Y_D = S_BREAK;
        else // otherwise no new byte arrived
          Y_D = S_IDLE;
      end
      S_BREAK: begin // eq 1
        if (received_data_en == 1'b1) // ignore next input byte
          Y_D = S_IDLE;
        else // otherwise no new byte arrived
          Y_D = S_BREAK;
      end
      default: Y_D = S_IDLE;
    endcase
  end

  // state flip-flop with synchronous active-low reset
  // memory
  // reads Y_D and writes y_Q
  always @(posedge Clock)
  begin: state_FFs
    if (Reset_n == 1'b0)
      y_Q <= S_IDLE;
    else
      y_Q <= Y_D;
  end

  // pulse matching output for one cycle on valid make code
  always @(posedge Clock)
  begin: pulse_outputs
    if (Reset_n == 1'b0)
    begin
      move_up <= 1'b0;
      move_down <= 1'b0;
      move_left <= 1'b0;
      move_right <= 1'b0;
      reset_lvl <= 1'b0;
      confirm_lvl <= 1'b0;
      exit_lvl <= 1'b0;
    end
    else
    begin
      move_up <= 1'b0;
      move_down <= 1'b0;
      move_left <= 1'b0;
      move_right <= 1'b0;
      reset_lvl <= 1'b0;
      confirm_lvl <= 1'b0;
      exit_lvl <= 1'b0;

      if (y_Q == S_IDLE && received_data_en == 1'b1)
      begin
        case (received_data)
          KEY_W: move_up <= 1'b1;
          KEY_A: move_left <= 1'b1;
          KEY_S: move_down <= 1'b1;
          KEY_D: move_right <= 1'b1;
          KEY_R: reset_lvl <= 1'b1;
          KEY_ENTER: confirm_lvl <= 1'b1;
          KEY_ESC: exit_lvl <= 1'b1;
          default: ;
        endcase
      end
    end
  end

endmodule
