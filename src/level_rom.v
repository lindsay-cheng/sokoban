// multi-level 256x3 read-only ROM wrapper for levels 1 to 5
module level_rom (
  level_sel,
  address,
  clock,
  q,
  init_x,
  init_y,
  num_goals
);

  input wire [2:0] level_sel;
  input wire [7:0] address;
  input wire clock;
  output wire [2:0] q;
  output reg [3:0] init_x;
  output reg [3:0] init_y;
  output reg [2:0] num_goals;

  wire [2:0] lvl1_q;

  level1_rom u_lvl1 (
    .address(address),
    .clock(clock),
    .q(lvl1_q)
  );

  // TODO: instantiate level2..level5 ROMs and mux q, init_x, init_y, num_goals by level_sel
  assign q = lvl1_q;

  always @(*)
  begin
    case (level_sel)
      default: begin
        init_x = 4'd3;
        init_y = 4'd5;
        num_goals = 3'd2;
      end
    endcase
  end

endmodule
