// game logic FSM for movement, collisions, box pushing, and reset
module game_fsm (
  Clock,
  Reset_n,
  move_up,
  move_down,
  move_left,
  move_right,
  reset_lvl,
  ram_q,
  ram_addr,
  ram_data,
  ram_wren,
  player_x,
  player_y,
  move_count,
  level_won,
  redraw_req
);

  input wire Clock;
  input wire Reset_n;
  input wire move_up;
  input wire move_down;
  input wire move_left;
  input wire move_right;
  input wire reset_lvl;
  input wire [2:0] ram_q;

  output reg [5:0] ram_addr;
  output reg [2:0] ram_data;
  output reg ram_wren;
  output reg [2:0] player_x;
  output reg [2:0] player_y;
  output reg [7:0] move_count;
  output reg level_won;
  output reg redraw_req;

  // tile codes
  parameter TILE_FLOOR = 3'b000;
  parameter TILE_WALL = 3'b001;
  parameter TILE_GOAL = 3'b010;
  parameter TILE_BOX = 3'b011;
  parameter TILE_BOX_GOAL = 3'b100;
  parameter TILE_PLAYER = 3'b101;
  parameter TILE_PLAYER_GOAL = 3'b110;

  // starting player position in level1
  parameter INIT_PLAYER_X = 3'd2;
  parameter INIT_PLAYER_Y = 3'd4;

  parameter S_WAIT_INPUT = 3'd0;
  parameter S_READ_ADJ1 = 3'd1;
  parameter S_WAIT_ADJ1 = 3'd2;
  parameter S_READ_ADJ2 = 3'd3;
  parameter S_WAIT_ADJ2 = 3'd4;
  parameter S_UPDATE_MAP = 3'd5;
  parameter S_CHECK_WIN = 3'd6;
  parameter S_RESET_LVL = 3'd7;

  reg [2:0] y_Q, Y_D;
  reg signed [2:0] dx, dy;

  always @(*)
  begin: state_table
    Y_D = y_Q;
    case (y_Q)
      S_WAIT_INPUT: begin
        // wait for move or reset pulse
      end
      S_READ_ADJ1: begin
        // read target tile at player + (dx, dy)
      end
      S_WAIT_ADJ1: begin
        // check wall vs box vs floor
      end
      S_READ_ADJ2: begin
        // read tile behind box (milestone 2)
      end
      S_WAIT_ADJ2: begin
        // check if box can be pushed (milestone 2)
      end
      S_UPDATE_MAP: begin
        // write updated tiles to map_ram
      end
      S_CHECK_WIN: begin
        // check if all goals have boxes (milestone 2)
      end
      S_RESET_LVL: begin
        // reload map_ram from initial layout (milestone 2)
      end
      default: Y_D = S_WAIT_INPUT;
    endcase
  end

  always @(posedge Clock)
  begin: datapath_regs
    if (Reset_n == 1'b0)
    begin
      y_Q <= S_WAIT_INPUT;
      ram_addr <= 6'd0;
      ram_data <= 3'd0;
      ram_wren <= 1'b0;
      player_x <= INIT_PLAYER_X;
      player_y <= INIT_PLAYER_Y;
      move_count <= 8'd0;
      level_won <= 1'b0;
      redraw_req <= 1'b0;
      dx <= 3'sd0;
      dy <= 3'sd0;
    end
    else
    begin
      y_Q <= Y_D;
      ram_wren <= 1'b0;
      redraw_req <= 1'b0;

      // update position and memory signals here
    end
  end

endmodule
