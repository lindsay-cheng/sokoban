// 256x3 read-only Level 1 ROM for resetting the 12x10 Sokoban grid
module level1_rom (
  address,
  clock,
  q
);

  input wire [7:0] address; // tile y, tile x
  input wire clock;
  output reg [2:0] q; // outputs tile id

  // initialize level rom in m10k rom and prefill 256 slots with level1.mif when fpga turns on
  (* romstyle = "M10K", ram_init_file = "./mif/level1.mif" *) reg [2:0] mem [0:255]; // 3 x 256

// for modelsim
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
