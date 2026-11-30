// game logic FSM for menu selection, movement, collisions, box pushing, win delay, and multi-level reset
module game_fsm (
  Clock,
  Reset_n,
  move_up,
  move_down,
  move_left,
  move_right,
  reset_lvl,
  confirm_lvl,
  exit_lvl,
  vga_busy,
  ram_q,
  ram_addr,
  ram_data,
  ram_wren,
  rom_q,
  rom_addr,
  init_x,
  init_y,
  num_goals,
  player_x,
  player_y,
  move_count,
  level_won,
  redraw_req,
  menu_active,
  selected_lvl
);

  input wire Clock;
  input wire Reset_n;
  input wire move_up;
  input wire move_down;
  input wire move_left;
  input wire move_right;
  input wire reset_lvl;
  input wire confirm_lvl;
  input wire exit_lvl;
  input wire vga_busy;
  input wire [2:0] ram_q; // 3-bit tile ID coming out of Map RAM
  input wire [2:0] rom_q; // 3-bit tile ID coming out of Level ROM
  input wire [3:0] init_x;    // starting player x for selected_lvl
  input wire [3:0] init_y;    // starting player y for selected_lvl
  input wire [2:0] num_goals; // total goals for selected_lvl

  output reg [7:0] ram_addr; // tile address {y, x} in Map RAM
  output reg [2:0] ram_data; // new 3-bit tile ID to write into Map RAM
  output reg ram_wren;       // write enable for Map RAM
  output reg [7:0] rom_addr; // tile address {y, x} in Level ROM
  output reg [3:0] player_x; // current horizontal column
  output reg [3:0] player_y; // current vertical row
  output reg [7:0] move_count;
  output reg level_won;
  output reg redraw_req;
  output reg menu_active;
  output reg [2:0] selected_lvl;

  // tile codes
  parameter TILE_FLOOR       = 3'b000;
  parameter TILE_WALL        = 3'b001;
  parameter TILE_GOAL        = 3'b010;
  parameter TILE_BOX         = 3'b011;
  parameter TILE_BOX_GOAL    = 3'b100;
  parameter TILE_PLAYER      = 3'b101;
  parameter TILE_PLAYER_GOAL = 3'b110;
  parameter TILE_WATER       = 3'b111;

  // number of levels (0..4) and ~3 second win screen delay at 50 MHz (overridden in sim)
  parameter MAX_LVL   = 3'd4;
  parameter WIN_DELAY = 28'd150_000_000;

  // FSM states
  parameter S_WAIT_INPUT   = 4'd0;
  parameter S_READ_ADJ1    = 4'd1;
  parameter S_WAIT_ADJ1    = 4'd2;
  parameter S_EVAL_ADJ1    = 4'd3;
  parameter S_READ_ADJ2    = 4'd4;
  parameter S_WAIT_ADJ2    = 4'd5;
  parameter S_EVAL_ADJ2    = 4'd6;
  parameter S_WRITE_OLD    = 4'd7;
  parameter S_WRITE_PLAYER = 4'd8;
  parameter S_WRITE_BOX    = 4'd9;
  parameter S_FINISH_MOVE  = 4'd10;
  parameter S_WIN          = 4'd11;
  parameter S_RESET_LVL    = 4'd12;
  parameter S_MENU         = 4'd13;

  reg [3:0] y_Q, Y_D;
  reg signed [3:0] dx, dy;
  reg player_on_goal;
  reg is_push;
  reg [2:0] adj1_tile;
  reg [2:0] adj2_tile;
  reg [2:0] boxes_on_goal;
  reg [8:0] rst_cnt;
  reg [27:0] win_cnt;

  wire [3:0] next_x  = player_x + dx[3:0];
  wire [3:0] next_y  = player_y + dy[3:0];
  wire [3:0] next2_x = next_x   + dx[3:0];
  wire [3:0] next2_y = next_y   + dy[3:0];

  always @(*)
  begin: state_table
    Y_D = y_Q;
    case (y_Q)
      S_MENU: begin
        if (!vga_busy && !redraw_req && confirm_lvl)
          Y_D = S_RESET_LVL;
        else
          Y_D = S_MENU;
      end

      S_WAIT_INPUT: begin
        // redraw_req is checked too since vga_busy goes high one cycle after it
        if (!vga_busy && !redraw_req)
        begin
          if (exit_lvl)
            Y_D = S_MENU;
          else if (reset_lvl)
            Y_D = S_RESET_LVL;
          else if (move_up || move_down || move_left || move_right)
            Y_D = S_READ_ADJ1;
        end
      end

      S_READ_ADJ1: begin // 2 cycles needed for ram_addr register + synchronous map_ram read
        Y_D = S_WAIT_ADJ1;
      end

      S_WAIT_ADJ1: begin
        Y_D = S_EVAL_ADJ1;
      end

      S_EVAL_ADJ1: begin
        if (ram_q == TILE_FLOOR || ram_q == TILE_GOAL)
          Y_D = S_WRITE_OLD;
        else if (ram_q == TILE_BOX || ram_q == TILE_BOX_GOAL)
          Y_D = S_READ_ADJ2;
        else
          Y_D = S_WAIT_INPUT; // WALL or WATER (blocked)
      end

      S_READ_ADJ2: begin
        Y_D = S_WAIT_ADJ2;
      end

      S_WAIT_ADJ2: begin
        Y_D = S_EVAL_ADJ2;
      end

      S_EVAL_ADJ2: begin
        if (ram_q == TILE_FLOOR || ram_q == TILE_GOAL)
          Y_D = S_WRITE_OLD;
        else
          Y_D = S_WAIT_INPUT; // WALL, WATER, BOX, or BOX_GOAL (blocked)
      end

      S_WRITE_OLD: begin
        Y_D = S_WRITE_PLAYER;
      end

      S_WRITE_PLAYER: begin
        if (is_push)
          Y_D = S_WRITE_BOX;
        else
          Y_D = S_FINISH_MOVE;
      end

      S_WRITE_BOX: begin
        Y_D = S_FINISH_MOVE;
      end

      S_FINISH_MOVE: begin
        if (boxes_on_goal == num_goals)
          Y_D = S_WIN;
        else
          Y_D = S_WAIT_INPUT;
      end

      S_WIN: begin
        if (!vga_busy && !redraw_req)
        begin
          if (exit_lvl || win_cnt >= WIN_DELAY)
            Y_D = S_MENU;
          else if (reset_lvl)
            Y_D = S_RESET_LVL;
          else
            Y_D = S_WIN;
        end
        else
          Y_D = S_WIN;
      end

      S_RESET_LVL: begin
        if (rst_cnt == 9'd257)
          Y_D = S_WAIT_INPUT;
        else
          Y_D = S_RESET_LVL;
      end

      default: Y_D = S_MENU;
    endcase
  end

  always @(posedge Clock)
  begin: datapath_regs
    if (Reset_n == 1'b0)
    begin
      // KEY0 starts in the level select menu and triggers initial menu draw
      y_Q            <= S_MENU;
      ram_addr       <= 8'd0;
      ram_data       <= 3'd0;
      ram_wren       <= 1'b0;
      rom_addr       <= 8'd0;
      player_x       <= init_x;
      player_y       <= init_y;
      move_count     <= 8'd0;
      level_won      <= 1'b0;
      menu_active    <= 1'b1;
      selected_lvl   <= 3'd0;
      redraw_req     <= 1'b1;
      dx             <= 4'sd0;
      dy             <= 4'sd0;
      player_on_goal <= 1'b0;
      is_push        <= 1'b0;
      adj1_tile      <= TILE_FLOOR;
      adj2_tile      <= TILE_FLOOR;
      boxes_on_goal  <= 3'd0;
      rst_cnt        <= 9'd0;
      win_cnt        <= 28'd0;
    end
    else
    begin
      y_Q         <= Y_D;
      level_won   <= (Y_D == S_WIN);
      menu_active <= (Y_D == S_MENU);
      ram_wren    <= 1'b0;
      redraw_req  <= 1'b0;

      case (y_Q)
        S_MENU: begin
          if (!vga_busy && !redraw_req) begin
            if (confirm_lvl) begin
              rom_addr <= 8'd0;
              rst_cnt  <= 9'd0;
            end
            else if (move_up) begin
              selected_lvl <= (selected_lvl == 3'd0) ? MAX_LVL : (selected_lvl - 3'd1);
              redraw_req   <= 1'b1;
            end
            else if (move_down) begin
              selected_lvl <= (selected_lvl == MAX_LVL) ? 3'd0 : (selected_lvl + 3'd1);
              redraw_req   <= 1'b1;
            end
          end
        end

        S_WAIT_INPUT: begin
          if (!vga_busy && !redraw_req) begin
            if (exit_lvl) begin
              move_count <= 8'd0;
              redraw_req <= 1'b1;
              dx         <= 4'sd0;
              dy         <= 4'sd0;
            end
            else if (reset_lvl) begin
              rom_addr <= 8'd0;
              rst_cnt  <= 9'd0;
              dx       <= 4'sd0;
              dy       <= 4'sd0;
            end
            else if (move_up) begin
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

        S_EVAL_ADJ1: begin
          adj1_tile <= ram_q;
          if (ram_q == TILE_BOX || ram_q == TILE_BOX_GOAL)
            is_push <= 1'b1;
          else
            is_push <= 1'b0;
        end

        S_READ_ADJ2: begin
          ram_addr <= {next2_y, next2_x};
        end

        S_EVAL_ADJ2: begin
          adj2_tile <= ram_q;
        end

        S_WRITE_OLD: begin
          ram_addr <= {player_y, player_x};
          ram_data <= player_on_goal ? TILE_GOAL : TILE_FLOOR;
          ram_wren <= 1'b1;
        end

        S_WRITE_PLAYER: begin
          ram_addr <= {next_y, next_x};
          ram_data <= (adj1_tile == TILE_GOAL || adj1_tile == TILE_BOX_GOAL) ? TILE_PLAYER_GOAL : TILE_PLAYER;
          ram_wren <= 1'b1;
        end

        S_WRITE_BOX: begin
          ram_addr <= {next2_y, next2_x};
          ram_data <= (adj2_tile == TILE_GOAL) ? TILE_BOX_GOAL : TILE_BOX;
          ram_wren <= 1'b1;

          // track how many boxes are sitting on goal tiles
          if (adj1_tile == TILE_BOX && adj2_tile == TILE_GOAL)
            boxes_on_goal <= boxes_on_goal + 3'd1;
          else if (adj1_tile == TILE_BOX_GOAL && adj2_tile == TILE_FLOOR)
            boxes_on_goal <= boxes_on_goal - 3'd1;
        end

        S_FINISH_MOVE: begin
          player_x       <= next_x;
          player_y       <= next_y;
          player_on_goal <= (adj1_tile == TILE_GOAL || adj1_tile == TILE_BOX_GOAL);
          move_count     <= move_count + 8'd1;
          redraw_req     <= 1'b1;
          win_cnt        <= 28'd0;
        end

        S_WIN: begin
          if (!vga_busy && !redraw_req) begin
            if (exit_lvl || win_cnt >= WIN_DELAY) begin
              win_cnt    <= 28'd0;
              move_count <= 8'd0;
              redraw_req <= 1'b1;
            end
            else if (reset_lvl) begin
              rom_addr <= 8'd0;
              rst_cnt  <= 9'd0;
              win_cnt  <= 28'd0;
            end
            else begin
              win_cnt <= win_cnt + 28'd1;
            end
          end
        end

        S_RESET_LVL: begin
          // pipelined copy from synchronous level_rom[selected_lvl][0..255] -> map_ram[0..255]
          if (rst_cnt < 9'd255)
            rom_addr <= rst_cnt[7:0] + 8'd1;

          if (rst_cnt >= 9'd1 && rst_cnt <= 9'd256) begin
            ram_addr <= rst_cnt[7:0] - 8'd1;
            ram_data <= rom_q;
            ram_wren <= 1'b1;
          end

          if (rst_cnt == 9'd257) begin
            player_x       <= init_x;
            player_y       <= init_y;
            player_on_goal <= 1'b0;
            move_count     <= 8'd0;
            boxes_on_goal  <= 3'd0;
            redraw_req     <= 1'b1;
            rst_cnt        <= 9'd0;
          end
          else begin
            rst_cnt <= rst_cnt + 9'd1;
          end
        end
      endcase
    end
  end

endmodule
