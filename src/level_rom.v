// multi-level 2048x3 read-only M10K ROM for Levels 1 to 5 (8 slots x 256 words)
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
  output reg [2:0] q;
  output reg [3:0] init_x;
  output reg [3:0] init_y;
  output reg [2:0] num_goals;

  // infer M10K block ROM in Quartus initialized from levels.mif
  (* romstyle = "M10K", ram_init_file = "./mif/levels.mif" *) reg [2:0] mem [0:2047];

`ifdef SIMULATION
  initial begin
    $readmemh("mif/levels.hex", mem);
  end
`endif

  // synchronous read indexed by {level_sel[2:0], address[7:0]} (1-cycle read latency)
  always @(posedge clock)
  begin
    q <= mem[{level_sel, address}];
  end

  // per-level starting player coordinates and goal count
  always @(*)
  begin
    case (level_sel)
      3'd0: begin // Level 1
        init_x    = 4'd3;
        init_y    = 4'd5;
        num_goals = 3'd2;
      end
      3'd1: begin // Level 2
        init_x    = 4'd2;
        init_y    = 4'd5;
        num_goals = 3'd2;
      end
      3'd2: begin // Level 3
        init_x    = 4'd2;
        init_y    = 4'd4;
        num_goals = 3'd3;
      end
      3'd3: begin // Level 4
        init_x    = 4'd2;
        init_y    = 4'd5;
        num_goals = 3'd3;
      end
      3'd4: begin // Level 5
        init_x    = 4'd2;
        init_y    = 4'd5;
        num_goals = 3'd4;
      end
      default: begin
        init_x    = 4'd3;
        init_y    = 4'd5;
        num_goals = 3'd2;
      end
    endcase
  end

endmodule
