// game logic FSM for movement, collisions, box pushing, and reset
module game_fsm (
  Clock,
  Reset_n,
  move_up,
  move_down,
  move_left,
  move_right,
  reset_lvl,
  vga_busy,
  ram_q, 
  ram_addr,
  ram_data,
  ram_wren,
  rom_q,
  rom_addr,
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
  input wire vga_busy;
  input wire [2:0] ram_q; //3 bit tile id coming out the RAM (Floor,Wall, Box,...)
  input wire [2:0] rom_q;

  output reg [7:0] ram_addr; //pick which tile on 12x10 to modify or look at
  output reg [2:0] ram_data; // new 3 biut tile to write into ram
  output reg ram_wren; //write enable, overwrites whatever is at ram_addr with ram_data
  output reg [7:0] rom_addr;
  output reg [3:0] player_x; //curr horizontal column
  output reg [3:0] player_y; //curr vertical column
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
  parameter TILE_WATER = 3'b111;

  // starting player position in level1
  parameter INIT_PLAYER_X = 4'd3;
  parameter INIT_PLAYER_Y = 4'd5;

  parameter S_WAIT_INPUT = 4'd0;
  parameter S_READ_ADJ1 = 4'd1;
  parameter S_WAIT_ADJ1 = 4'd2;
  parameter S_EVAL_ADJ1 = 4'd3;
  parameter S_UPDATE_MAP = 4'd6;

  // milestone 2 states
  parameter S_READ_ADJ2  = 4'd4;  // TODO:
  parameter S_WAIT_ADJ2  = 4'd5;  // TODO:
  parameter S_EVAL_ADJ2  = 4'd7;  // TODO:
  parameter S_WRITE_OLD  = 4'd8;  // TODO:
  parameter S_WRITE_NEW  = 4'd9;  // TODO:
  parameter S_WRITE_BOX  = 4'd10; // TODO:
  parameter S_CHECK_WIN  = 4'd11; // TODO:
  parameter S_RESET_LVL  = 4'd12; // send rom address
  parameter S_RESET_WAIT = 4'd13; // wait for rom output
  parameter S_RESET_WRITE = 4'd14; // write rom tile into map ram

  reg [3:0] y_Q, Y_D;
  reg [7:0] copy_addr; // tile being copied from level rom to map ram
  reg signed [3:0] dx, dy;
  wire [3:0] next_x = player_x + dx[3:0];
  wire [3:0] next_y = player_y + dy[3:0];

  always @(*)
  begin: state_table
    Y_D = y_Q;
    case (y_Q)
      S_WAIT_INPUT: begin
        // redraw_req is checked too since vga_busy goes high one cycle after it
        if (!vga_busy && !redraw_req)
        begin
          if (reset_lvl)
            Y_D = S_RESET_LVL;
          else if (move_up || move_down || move_left || move_right)
            Y_D = S_READ_ADJ1;
        end
      end
      S_READ_ADJ1: begin //we need S_read and S_wait because we need two clock cycles(ram_addr+sram internal flip flops)
        Y_D = S_WAIT_ADJ1;
      end
      S_WAIT_ADJ1: begin
        Y_D = S_EVAL_ADJ1;
      end
      S_EVAL_ADJ1: begin
        if (ram_q == TILE_FLOOR || ram_q == TILE_GOAL) 
          Y_D = S_UPDATE_MAP; 
        // TODO:
        else 
          Y_D = S_WAIT_INPUT;
      end
      S_UPDATE_MAP: begin
        Y_D = S_WAIT_INPUT;
      end
      // TODO:
      S_READ_ADJ2:  Y_D = S_WAIT_INPUT;
      S_WAIT_ADJ2:  Y_D = S_WAIT_INPUT;
      S_EVAL_ADJ2:  Y_D = S_WAIT_INPUT;
      S_WRITE_OLD:  Y_D = S_WAIT_INPUT;
      S_WRITE_NEW:  Y_D = S_WAIT_INPUT;
      S_WRITE_BOX:  Y_D = S_WAIT_INPUT;
      S_CHECK_WIN:  Y_D = S_WAIT_INPUT;
      // copy all 256 tiles from level rom into map ram, 3 cycles per tile
      S_RESET_LVL:  Y_D = S_RESET_WAIT;
      S_RESET_WAIT: Y_D = S_RESET_WRITE;
      S_RESET_WRITE: begin
        if (copy_addr == 8'd255)
          Y_D = S_WAIT_INPUT;
        else
          Y_D = S_RESET_LVL;
      end
      default: Y_D = S_WAIT_INPUT;
    endcase
  end

  always @(posedge Clock)
  begin: datapath_regs
    if (Reset_n == 1'b0)
    begin
      // KEY0 reloads the level so map ram matches the player registers
      y_Q <= S_RESET_LVL;
      copy_addr <= 8'd0;
      ram_addr <= 8'd0;
      ram_data <= 3'd0;
      ram_wren <= 1'b0;
      rom_addr <= 8'd0;
      player_x <= INIT_PLAYER_X;
      player_y <= INIT_PLAYER_Y;
      move_count <= 8'd0;
      level_won <= 1'b0;
      redraw_req <= 1'b0;
      dx <= 4'sd0;
      dy <= 4'sd0;
    end
    else
    begin
      y_Q <= Y_D;
      ram_wren <= 1'b0;
      redraw_req <= 1'b0;

      // update position and memory signals here
      case (y_Q)
        S_WAIT_INPUT: begin
          if (!vga_busy && !redraw_req && !reset_lvl) begin
            if (move_up) begin
              dx <= 4'sd0;
              dy <= -4'sd1;
            end
            else if (move_down) begin
              dx <= 4'sd0;
              dy <= 4'sd1;
            end
            else if (move_left) begin
              dx <= -4'sd1;
              dy <= 4'sd0;
            end
            else if (move_right) begin
              dx <= 4'sd1;
              dy <= 4'sd0;
            end
            else begin
              dx <= 4'sd0;
              dy <= 4'sd0;
            end
          end
          else begin
            dx <= 4'sd0;
            dy <= 4'sd0;
          end
        end

        S_READ_ADJ1: begin
          ram_addr <= {next_y, next_x};
        end

        S_UPDATE_MAP: begin
          player_x   <= next_x;
          player_y   <= next_y;
          move_count <= move_count + 8'd1;
          redraw_req <= 1'b1;
        end

        S_RESET_LVL: begin
          rom_addr <= copy_addr;
        end

        S_RESET_WRITE: begin
          ram_addr <= copy_addr;
          ram_data <= rom_q;
          ram_wren <= 1'b1;
          copy_addr <= copy_addr + 8'd1;
          // last tile copied, put player back at start and redraw
          if (copy_addr == 8'd255)
          begin
            player_x <= INIT_PLAYER_X;
            player_y <= INIT_PLAYER_Y;
            move_count <= 8'd0;
            level_won <= 1'b0;
            redraw_req <= 1'b1;
          end
        end
      endcase
    end
  end

endmodule
