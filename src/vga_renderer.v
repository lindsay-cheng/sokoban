// draws the 8x8 map grid as 12x12 tiles on 160x120 VGA
module vga_renderer (
  Clock,
  Reset_n,
  start_draw,
  tile_id,
  ram_addr,
  vga_x,
  vga_y,
  vga_color,
  vga_plot,
  draw_done
);

  input wire Clock;
  input wire Reset_n;
  input wire start_draw;
  input wire [2:0] tile_id;

  output reg [5:0] ram_addr;
  output reg [7:0] vga_x;
  output reg [6:0] vga_y;
  output reg [2:0] vga_color;
  output reg vga_plot;
  output reg draw_done;

  // tile codes
  parameter TILE_FLOOR = 3'b000;
  parameter TILE_WALL = 3'b001;
  parameter TILE_GOAL = 3'b010;
  parameter TILE_BOX = 3'b011;
  parameter TILE_BOX_GOAL = 3'b100;
  parameter TILE_PLAYER = 3'b101;
  parameter TILE_PLAYER_GOAL = 3'b110;

  // offsets to center 96x96 board on 160x120 screen
  parameter X_OFFSET = 8'd32;
  parameter Y_OFFSET = 7'd12;
  parameter TILE_SIZE = 4'd12;

  parameter S_IDLE = 2'd0;
  parameter S_READ_TILE = 2'd1;
  parameter S_DRAW_PIX = 2'd2;
  parameter S_DONE = 2'd3;

  reg [1:0] y_Q, Y_D;

  reg [2:0] tile_x, tile_y;
  reg [3:0] pix_x, pix_y;

  // solid tile colors for milestone 1
  reg [2:0] tile_color;
  always @(*)
  begin: color_lookup
    case (tile_id)
      TILE_FLOOR: tile_color = 3'b000;
      TILE_WALL: tile_color = 3'b111;
      TILE_GOAL: tile_color = 3'b110;
      TILE_BOX: tile_color = 3'b100;
      TILE_BOX_GOAL: tile_color = 3'b010;
      TILE_PLAYER: tile_color = 3'b011;
      TILE_PLAYER_GOAL: tile_color = 3'b001;
      default: tile_color = 3'b000;
    endcase
  end

  always @(*)
  begin: state_table
    Y_D = y_Q;
    case (y_Q)
      S_IDLE: begin
        // YOUR CODE: if start_draw is 1, go to S_READ_TILE
      end
      S_READ_TILE: begin
        // YOUR CODE: wait 1 clock for map_ram to output tile_id, then go to S_DRAW_PIX
      end
      S_DRAW_PIX: begin
        // YOUR CODE: stay in S_DRAW_PIX until pix_x == TILE_SIZE-1 and pix_y == TILE_SIZE-1.
        // when the 12x12 tile finishes: if tile_x == 7 and tile_y == 7 go to S_DONE,
        // else go to S_READ_TILE to fetch the next tile
      end
      S_DONE: begin
        // YOUR CODE: go back to S_IDLE
      end
      default: Y_D = S_IDLE;
    endcase
  end

  always @(posedge Clock)
  begin: datapath_regs
    if (Reset_n == 1'b0)
    begin
      y_Q <= S_IDLE;
      tile_x <= 3'd0;
      tile_y <= 3'd0;
      pix_x <= 4'd0;
      pix_y <= 4'd0;
      ram_addr <= 6'd0;
      vga_x <= 8'd0;
      vga_y <= 7'd0;
      vga_color <= 3'd0;
      vga_plot <= 1'b0;
      draw_done <= 1'b0;
    end
    else
    begin
      y_Q <= Y_D;
      vga_plot <= 1'b0;
      draw_done <= 1'b0;

      case (y_Q)
        S_IDLE: begin
          // YOUR CODE: on start_draw, clear tile_x, tile_y, pix_x, pix_y to 0
          // and set ram_addr <= 6'd0
        end
        S_READ_TILE: begin
          // YOUR CODE: clear pix_x and pix_y to 0 while ram_q/tile_id loads
        end
        S_DRAW_PIX: begin
          // YOUR CODE:
          // 1) drive vga_x, vga_y (using X_OFFSET, Y_OFFSET, TILE_SIZE), vga_color <= tile_color, vga_plot <= 1'b1
          // 2) increment pix_x (0..11), then pix_y (0..11)
          // 3) when a 12x12 tile finishes, advance tile_x (0..7) and tile_y (0..7)
          //    and update ram_addr <= {next_tile_y, next_tile_x} for the next S_READ_TILE
        end
        S_DONE: begin
          // YOUR CODE: set draw_done <= 1'b1
        end
      endcase
    end
  end

endmodule
