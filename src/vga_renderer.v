// draws the 12x10 map grid as 12x12 tiles on 160x120 VGA
module vga_renderer (
  Clock,
  Reset_n,
  start_draw,
  menu_active,
  selected_lvl,
  level_won,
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
  input wire menu_active;
  input wire [2:0] selected_lvl;
  input wire level_won;
  input wire [2:0] tile_id;

  output reg [7:0] ram_addr;
  output reg [7:0] vga_x;
  output reg [6:0] vga_y;
  output wire [5:0] vga_color;
  output reg vga_plot;
  output reg draw_done;
  output wire vga_busy;

  parameter TILE_FLOOR = 3'b000;
  parameter TILE_WALL = 3'b001;
  parameter TILE_GOAL = 3'b010;
  parameter TILE_BOX = 3'b011;
  parameter TILE_BOX_GOAL = 3'b100;
  parameter TILE_PLAYER = 3'b101;
  parameter TILE_PLAYER_GOAL = 3'b110;
  parameter TILE_WATER = 3'b111;

  parameter X_OFFSET = 8'd8;
  parameter Y_OFFSET = 7'd0;
  parameter TILE_SIZE = 4'd12;

  parameter S_IDLE = 2'd0;
  parameter S_READ_TILE = 2'd1;
  parameter S_DRAW_PIX = 2'd2;
  parameter S_DONE = 2'd3;

  reg [1:0] y_Q, Y_D;

  reg [3:0] tile_x, tile_y;
  reg [3:0] pix_x, pix_y;

  wire [5:0] sprite_color;
  wire [2:0] active_tile;

  assign vga_busy = (y_Q != S_IDLE);

  assign active_tile = !menu_active ? tile_id :
    ((tile_x == 4'd0 || tile_x == 4'd11 || tile_y == 4'd0 || tile_y == 4'd9) ? TILE_WATER :
     ((tile_x == 4'd3 && tile_y == (4'd3 + {1'b0, selected_lvl})) ? TILE_PLAYER : TILE_FLOOR));

  // 6 bit RGB pixel color from sprite ROM look up
  sprite_rom u_sprite (
    .address({active_tile, pix_y, pix_x}),
    .clock(Clock),
    .q(sprite_color)
  );

  vga_overlay u_overlay (
    .menu_active(menu_active),
    .selected_lvl(selected_lvl),
    .level_won(level_won),
    .vga_x(vga_x),
    .vga_y(vga_y),
    .sprite_color(sprite_color),
    .vga_color(vga_color)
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
        Y_D = S_DRAW_PIX;
      end
      S_DRAW_PIX: begin
        if (pix_x == TILE_SIZE - 4'd1 && pix_y == TILE_SIZE - 4'd1)
        begin
          if (tile_x == 4'd11 && tile_y == 4'd9)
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
      tile_x <= 4'd0;
      tile_y <= 4'd0;
      pix_x <= 4'd0;
      pix_y <= 4'd0;
      ram_addr <= 8'd0;
      vga_x <= 8'd0;
      vga_y <= 7'd0;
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
            tile_x <= 4'd0;
            tile_y <= 4'd0;
            pix_x <= 4'd0;
            pix_y <= 4'd0;
            ram_addr <= 8'd0;
          end
        end
        S_READ_TILE: begin
          pix_x <= 4'd0;
          pix_y <= 4'd0;
        end
        S_DRAW_PIX: begin
          vga_x <= X_OFFSET + ({4'd0, tile_x} * {4'd0, TILE_SIZE}) + {4'd0, pix_x};
          vga_y <= Y_OFFSET + ({3'd0, tile_y} * {3'd0, TILE_SIZE}) + {3'd0, pix_y};
          vga_plot <= 1'b1;

          // advance nested counters: pix_x -> pix_y -> tile_x -> tile_y
          if (pix_x == TILE_SIZE - 4'd1) // rightmost pixel
          begin
            pix_x <= 4'd0;
            if (pix_y == TILE_SIZE - 4'd1) // bottom most pixel/
            begin
              pix_y <= 4'd0;
              if (tile_x == 4'd11) // right most tile column
              begin
                tile_x <= 4'd0;
                tile_y <= tile_y + 4'd1;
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
          draw_done <= 1'b1;
        end
      endcase
    end
  end

endmodule
