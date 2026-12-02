// 2048x3 ROM for levels 1 to 5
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

  (* romstyle = "M10K", ram_init_file = "./mif/levels.mif" *) reg [2:0] mem [0:2047];

`ifdef SIMULATION
  initial begin
    $readmemh("mif/levels.hex", mem);
  end
`endif

  always @(posedge clock)
  begin
    q <= mem[{level_sel, address}];
  end

  always @(*)
  begin
    case (level_sel)
      3'd0: begin
        init_x = 4'd7;
        init_y = 4'd5;
        num_goals = 3'd2;
      end
      3'd1: begin
        init_x = 4'd4;
        init_y = 4'd3;
        num_goals = 3'd2;
      end
      3'd2: begin
        init_x = 4'd7;
        init_y = 4'd6;
        num_goals = 3'd2;
      end
      3'd3: begin
        init_x = 4'd6;
        init_y = 4'd3;
        num_goals = 3'd3;
      end
      3'd4: begin
        init_x = 4'd6;
        init_y = 4'd6;
        num_goals = 3'd3;
      end
      default: begin
        init_x = 4'd7;
        init_y = 4'd5;
        num_goals = 3'd2;
      end
    endcase
  end

endmodule
