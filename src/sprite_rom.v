// 12x12 sprite color ROM for sokoban tiles
module sprite_rom (
  tile_id,
  pix_x,
  pix_y,
  color
);

  input wire [2:0] tile_id;
  input wire [3:0] pix_x;
  input wire [3:0] pix_y;
  output reg [2:0] color;

  // tile codes
  parameter TILE_FLOOR = 3'b000;
  parameter TILE_WALL = 3'b001;
  parameter TILE_GOAL = 3'b010;
  parameter TILE_BOX = 3'b011;
  parameter TILE_BOX_GOAL = 3'b100;
  parameter TILE_PLAYER = 3'b101;
  parameter TILE_PLAYER_GOAL = 3'b110;

  // TODO:
  always @(*)
  begin: color_lookup
    case (tile_id)
      TILE_FLOOR: color = 3'b000;
      TILE_WALL: color = 3'b111;
      TILE_GOAL: color = 3'b110;
      TILE_BOX: color = 3'b100;
      TILE_BOX_GOAL: color = 3'b010;
      TILE_PLAYER: color = 3'b011;
      TILE_PLAYER_GOAL: color = 3'b001;
      default: color = 3'b000;
    endcase
  end

endmodule
