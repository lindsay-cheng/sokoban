module sprite_rom (
  address,
  clock,
  q
);

  input wire [10:0] address; // {tile_id, pix_y, pix_x}
  input wire clock;
  output wire [5:0] q; // {r, g, b}, 2 bits each

  // M10K block with synchronous read (1-cycle read latency)
  altsyncram altsyncram_component (
    .address_a(address),
    .clock0(clock),
    .q_a(q)
  );
  defparam
    altsyncram_component.operation_mode = "ROM",
    altsyncram_component.width_a = 6,
    altsyncram_component.widthad_a = 11,
    altsyncram_component.numwords_a = 2048,
    altsyncram_component.outdata_reg_a = "UNREGISTERED",
    altsyncram_component.address_aclr_a = "NONE",
    altsyncram_component.outdata_aclr_a = "NONE",
    altsyncram_component.clock_enable_input_a = "BYPASS",
    altsyncram_component.clock_enable_output_a = "BYPASS",
    altsyncram_component.init_file = "./mif/sprites.mif",
    altsyncram_component.intended_device_family = "Cyclone V",
    altsyncram_component.ram_block_type = "M10K",
    altsyncram_component.lpm_type = "altsyncram";

endmodule
