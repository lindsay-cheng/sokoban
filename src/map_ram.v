// 256x3 single-port on-chip Map RAM for the 12x10 Sokoban grid
module map_ram (
  address,
  clock,
  data,
  wren,
  q
);

  input wire [7:0] address; //2^8 memory locations
  input wire clock;
  input wire [2:0] data;
  input wire wren;
  output reg [2:0] q;

  // infer M10K block RAM in Quartus initialized from level1.mif
  (* ramstyle = "M10K", ram_init_file = "./mif/level1.mif" *) reg [2:0] mem [0:255];

`ifdef SIMULATION //compiler switch to use level1.mif
  initial begin
    $readmemh("mif/level1.hex", mem);
  end
`endif

  // synchronous write and synchronous read (1-cycle read latency)
  always @(posedge clock) //updates memory on second clock edge
  begin
    if (wren == 1'b1)
      mem[address] <= data;
    q <= mem[address];
  end

endmodule
