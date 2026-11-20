// draws the 12x10 map grid as 12x12 tiles on 160x120 VGA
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
  draw_done,
  vga_busy
);

  input wire Clock;
  input wire Reset_n;
  input wire start_draw;
  input wire [2:0] tile_id;

  output reg [7:0] ram_addr;
  output reg [7:0] vga_x;
  output reg [6:0] vga_y;
  output reg [5:0] vga_color;
  output reg vga_plot;
  output reg draw_done;
  output wire vga_busy;

  // tile codes
  parameter TILE_FLOOR = 3'b000;
  parameter TILE_WALL = 3'b001;
  parameter TILE_GOAL = 3'b010;
  parameter TILE_BOX = 3'b011;
  parameter TILE_BOX_GOAL = 3'b100;
  parameter TILE_PLAYER = 3'b101;
  parameter TILE_PLAYER_GOAL = 3'b110;
  parameter TILE_WATER = 3'b111;

  // offsets to center 144x120 board on 160x120 screen
  parameter X_OFFSET = 8'd8;
  parameter Y_OFFSET = 7'd0;
  parameter TILE_SIZE = 4'd12;

  parameter S_IDLE = 2'd0; // waiting for start_draw
  parameter S_READ_TILE = 2'd1; // wait 1 clock cycle for map_ram output
  parameter S_DRAW_PIX = 2'd2; // paint all 12x12 pixels of current tile
  parameter S_DONE = 2'd3; // pulse draw_done for 1 clock cycle

  reg [1:0] y_Q, Y_D; // current state (y_Q) and next state (Y_D)

  reg [3:0] tile_x, tile_y; // which 12x10 board square we are on (0..11, 0..9)
  reg [3:0] pix_x, pix_y; // which pixel inside the 12x12 tile (0..11)

  assign vga_busy = (y_Q != S_IDLE);

  // look up 6-bit RGB pixel color from sprite ROM
  wire [5:0] tile_color;
  sprite_rom u_sprite (
    .tile_id(tile_id),
    .pix_x(pix_x),
    .pix_y(pix_y),
    .color(tile_color)
  );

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
          // if we are also on the last tile (11, 9), the whole board is done
          if (tile_x == 4'd11 && tile_y == 4'd9)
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
      tile_x <= 4'd0; // 0 to 11, which game square in the 12 x 10 board were on
      tile_y <= 4'd0;
      pix_x <= 4'd0; // 0 to 11, which dot inside that 12 x 12 square were painting right now
      pix_y <= 4'd0;
      ram_addr <= 8'd0; // fetch square # 0 to 255
      vga_x <= 8'd0; // dot on vga buffer
      vga_y <= 7'd0;
      vga_color <= 6'd0;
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
            tile_x <= 4'd0;
            tile_y <= 4'd0;
            pix_x <= 4'd0;
            pix_y <= 4'd0;
            ram_addr <= 8'd0;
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
          vga_x <= X_OFFSET + ({4'd0, tile_x} * {4'd0, TILE_SIZE}) + {4'd0, pix_x};
          vga_y <= Y_OFFSET + ({3'd0, tile_y} * {3'd0, TILE_SIZE}) + {3'd0, pix_y};
          vga_color <= tile_color;
          vga_plot <= 1'b1;

          // advance nested counters:  pix_x -> pix_y -> tile_x -> tile_y
          if (pix_x == TILE_SIZE - 4'd1)
          begin
            pix_x <= 4'd0;
            if (pix_y == TILE_SIZE - 4'd1)
            begin
              pix_y <= 4'd0;
              // finished all 12x12 pixels of this tile; advance to next tile and preload its RAM address
              if (tile_x == 4'd11)
              begin
                tile_x <= 4'd0;
                tile_y <= tile_y + 4'd1;
                // {row, col} packs 4-bit y and 4-bit x into an 8-bit address (y * 16 + x)
                ram_addr <= {tile_y + 4'd1, 4'd0};
              end
              else
              begin
                tile_x <= tile_x + 4'd1;
                ram_addr <= {tile_y, tile_x + 4'd1};
              end
            end
            else
              pix_y <= pix_y + 4'd1;
          end
          else
            pix_x <= pix_x + 4'd1;
        end
        S_DONE: begin
          // signal that all 120 tiles (17280 pixels) have been drawn
          draw_done <= 1'b1;
        end
      endcase
    end
  end

endmodule
