// 256x3 read-only Level 1 ROM for resetting the 12x10 Sokoban grid
module level1_rom (
  address,
  clock,
  q
);

  input wire [7:0] address;
  input wire clock;
  output reg [2:0] q;

  // infer M10K block ROM in Quartus initialized from level1.mif
  (* romstyle = "M10K", ram_init_file = "./mif/level1.mif" *) reg [2:0] mem [0:255];

`ifdef SIMULATION
  initial begin
    $readmemh("mif/level1.hex", mem);
  end
`endif

  // synchronous read (1-cycle read latency)
  always @(posedge clock)
  begin
    q <= mem[address];
  end

endmodule
