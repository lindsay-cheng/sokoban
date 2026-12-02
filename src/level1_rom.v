
module level1_rom (
  address,
  clock,
  q
);

  input wire [7:0] address; // tile y, tile x
  input wire clock;
  output reg [2:0] q; // outputs tile id

  // initialize level rom
  (* romstyle = "M10K", ram_init_file = "./mif/level1.mif" *) reg [2:0] mem [0:255]; // 3 x 256

// for modelsim
`ifdef SIMULATION
  initial begin
    $readmemh("mif/level1.hex", mem);
  end
`endif

  // synchronous read 
  always @(posedge clock)
  begin
    q <= mem[address];
  end

endmodule
