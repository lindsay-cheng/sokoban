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

  parameter S_IDLE = 2'd0; // waiting for start_draw
  parameter S_READ_TILE = 2'd1; // wait 1 clock cycle for map_ram output
  parameter S_DRAW_PIX = 2'd2; // paint all 12x12 pixels of current tile
  parameter S_DONE = 2'd3; // pulse draw_done for 1 clock cycle

  reg [1:0] y_Q, Y_D; // current state (y_Q) and next state (Y_D)

  reg [2:0] tile_x, tile_y; // which 8x8 board square we are on (0..7)
  reg [3:0] pix_x, pix_y; // which pixel inside the 12x12 tile (0..11)

  // map tile type to 3-bit RGB color
  reg [2:0] tile_color;
  always @(*)
  begin: color_lookup
    case (tile_id)
      TILE_FLOOR: tile_color = 3'b000; // black
      TILE_WALL: tile_color = 3'b111; // white
      TILE_GOAL: tile_color = 3'b110; // yellow
      TILE_BOX: tile_color = 3'b100; // red
      TILE_BOX_GOAL: tile_color = 3'b010; // green
      TILE_PLAYER: tile_color = 3'b011; // cyan
      TILE_PLAYER_GOAL: tile_color = 3'b001; // blue
      default: tile_color = 3'b000;
    endcase
  end

  // next-state logic for tile fetch and pixel sweep
  always @(*)
  begin: state_table
    Y_D = y_Q;
    case (y_Q)
      S_IDLE: begin
        if (start_draw == 1'b1)
          Y_D = S_READ_TILE;
        else
          Y_D = S_IDLE;
      end
      S_READ_TILE: begin
        // wait one cycle for synchronous map_ram read
        Y_D = S_DRAW_PIX;
      end
      S_DRAW_PIX: begin
        // check if we finished the bottom-right pixel (11, 11) of this tile
        if (pix_x == TILE_SIZE - 4'd1 && pix_y == TILE_SIZE - 4'd1)
        begin
          // if we are also on the last tile (7, 7), the whole board is done
          if (tile_x == 3'd7 && tile_y == 3'd7)
            Y_D = S_DONE;
          else
            // otherwise fetch the next tile from map_ram
            Y_D = S_READ_TILE;
        end
        else
          Y_D = S_DRAW_PIX;
      end
      S_DONE: begin
        // done flag lasts one cycle, then return to idle
        Y_D = S_IDLE;
      end
      default: Y_D = S_IDLE;
    endcase
  end

  // state flip-flops, nested counters, and VGA outputs
  always @(posedge Clock)
  begin: datapath_regs
    if (Reset_n == 1'b0)
    begin
      y_Q <= S_IDLE;
      tile_x <= 3'd0; // 0 to 7, which game square in the 8 x 8 board were on
      tile_y <= 3'd0; // 0 to 7, which game square in the 8 x 8 board were on
      pix_x <= 4'd0; // 0 to 12, which dot inside that 12 x 12 square were painting right now
      pix_y <= 4'd0; // 0 to 12, which dot inside that 12 x 12 square were painting right now
      ram_addr <= 6'd0; // fetch square # 0 to 63
      vga_x <= 8'd0; // dot on vga buffer
      vga_y <= 7'd0; // dot on vga buffer
      vga_color <= 3'd0;
      vga_plot <= 1'b0;
      draw_done <= 1'b0;
    end
    else
    begin
      y_Q <= Y_D;
      // default to not plotting or pulsing done unless S_DRAW_PIX / S_DONE sets them
      vga_plot <= 1'b0;
      draw_done <= 1'b0;

      case (y_Q)
        S_IDLE: begin
          if (start_draw == 1'b1)
          begin
            // start from top-left tile (0, 0), pixel (0, 0), RAM address 0
            tile_x <= 3'd0;
            tile_y <= 3'd0;
            pix_x <= 4'd0;
            pix_y <= 4'd0;
            ram_addr <= 6'd0;
          end
        end
        S_READ_TILE: begin
          // reset pixel offset while map_ram finishes returning tile_id
          pix_x <= 4'd0;
          pix_y <= 4'd0;
        end
        S_DRAW_PIX: begin
          // screen coordinate = board border offset + (tile index * 12) + pixel inside tile
          // leading 0s pad values to 8 bits (vga_x) and 7 bits (vga_y) so multiplication fits
          vga_x <= X_OFFSET + ({5'd0, tile_x} * {4'd0, TILE_SIZE}) + {4'd0, pix_x};
          vga_y <= Y_OFFSET + ({4'd0, tile_y} * {3'd0, TILE_SIZE}) + {3'd0, pix_y};
          vga_color <= tile_color;
          vga_plot <= 1'b1;

          // advance nested counters: pix_x -> pix_y -> tile_x -> tile_y
          if (pix_x == TILE_SIZE - 4'd1)
          begin
            pix_x <= 4'd0;
            if (pix_y == TILE_SIZE - 4'd1)
            begin
              pix_y <= 4'd0;
              // finished all 12x12 pixels of this tile; advance to next tile and preload its RAM address
              if (tile_x == 3'd7)
              begin
                tile_x <= 3'd0;
                tile_y <= tile_y + 3'd1;
                // {row, col} packs 3-bit y and 3-bit x into a 6-bit address (y * 8 + x)
                ram_addr <= {tile_y + 3'd1, 3'd0};
              end
              else
              begin
                tile_x <= tile_x + 3'd1;
                ram_addr <= {tile_y, tile_x + 3'd1};
              end
            end
            else
              pix_y <= pix_y + 4'd1;
          end
          else
            pix_x <= pix_x + 4'd1;
        end
        S_DONE: begin
          // signal that all 64 tiles (9216 pixels) have been drawn
          draw_done <= 1'b1;
        end
      endcase
    end
  end

endmodule
