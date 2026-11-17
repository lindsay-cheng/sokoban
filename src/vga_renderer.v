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

  // map tile type to 3-bit RGB color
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
        if (pix_x == TILE_SIZE - 4'd1 && pix_y == TILE_SIZE - 4'd1)
        begin
          if (tile_x == 3'd7 && tile_y == 3'd7)
            Y_D = S_DONE;
          else
            Y_D = S_READ_TILE;
        end
        else
          Y_D = S_DRAW_PIX;
      end
      S_DONE: begin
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
          if (start_draw == 1'b1)
          begin
            tile_x <= 3'd0;
            tile_y <= 3'd0;
            pix_x <= 4'd0;
            pix_y <= 4'd0;
            ram_addr <= 6'd0;
          end
        end
        S_READ_TILE: begin
          pix_x <= 4'd0;
          pix_y <= 4'd0;
        end
        S_DRAW_PIX: begin
          vga_x <= X_OFFSET + ({5'd0, tile_x} * {4'd0, TILE_SIZE}) + {4'd0, pix_x};
          vga_y <= Y_OFFSET + ({4'd0, tile_y} * {3'd0, TILE_SIZE}) + {3'd0, pix_y};
          vga_color <= tile_color;
          vga_plot <= 1'b1;

          if (pix_x == TILE_SIZE - 4'd1)
          begin
            pix_x <= 4'd0;
            if (pix_y == TILE_SIZE - 4'd1)
            begin
              pix_y <= 4'd0;
              if (tile_x == 3'd7)
              begin
                tile_x <= 3'd0;
                tile_y <= tile_y + 3'd1;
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
          draw_done <= 1'b1;
        end
      endcase
    end
  end

endmodule
