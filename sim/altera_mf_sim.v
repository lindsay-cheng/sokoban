`timescale 1ns / 1ps

// simulation-only behavioral stubs for Altera IP primitives (iverilog use only)
module altsyncram (
  wren_a,
  wren_b,
  rden_a,
  rden_b,
  data_a,
  data_b,
  address_a,
  address_b,
  clock0,
  clock1,
  clocken0,
  clocken1,
  clocken2,
  clocken3,
  aclr0,
  aclr1,
  byteena_a,
  byteena_b,
  addressstall_a,
  addressstall_b,
  q_a,
  q_b,
  eccstatus
);

  parameter operation_mode = "SINGLE_PORT";
  parameter width_a = 1;
  parameter widthad_a = 1;
  parameter numwords_a = 1;
  parameter width_b = 1;
  parameter widthad_b = 1;
  parameter numwords_b = 1;
  parameter lpm_type = "altsyncram";
  parameter width_byteena_a = 1;
  parameter width_byteena_b = 1;
  parameter outdata_reg_a = "UNREGISTERED";
  parameter outdata_reg_b = "UNREGISTERED";
  parameter outdata_aclr_a = "NONE";
  parameter outdata_aclr_b = "NONE";
  parameter indata_aclr_a = "NONE";
  parameter address_aclr_a = "NONE";
  parameter address_aclr_b = "NONE";
  parameter address_reg_b = "CLOCK1";
  parameter wrcontrol_aclr_a = "NONE";
  parameter clock_enable_input_a = "BYPASS";
  parameter clock_enable_output_a = "BYPASS";
  parameter clock_enable_input_b = "BYPASS";
  parameter clock_enable_output_b = "BYPASS";
  parameter power_up_uninitialized = "FALSE";
  parameter init_file = "UNUSED";
  parameter intended_device_family = "Cyclone V";
  parameter ram_block_type = "AUTO";

  input wire wren_a;
  input wire wren_b;
  input wire rden_a;
  input wire rden_b;
  input wire [width_a-1:0] data_a;
  input wire [width_b-1:0] data_b;
  input wire [widthad_a-1:0] address_a;
  input wire [widthad_b-1:0] address_b;
  input wire clock0;
  input wire clock1;
  input wire clocken0;
  input wire clocken1;
  input wire clocken2;
  input wire clocken3;
  input wire aclr0;
  input wire aclr1;
  input wire [width_byteena_a-1:0] byteena_a;
  input wire [width_byteena_b-1:0] byteena_b;
  input wire addressstall_a;
  input wire addressstall_b;
  output wire [width_a-1:0] q_a;
  output wire [width_b-1:0] q_b;
  output wire [1:0] eccstatus;

  localparam DEPTH = (numwords_a > numwords_b) ? numwords_a : numwords_b;

  reg [width_a-1:0] mem [0:DEPTH-1];
  reg [width_a-1:0] q_a_reg;
  reg [width_a-1:0] q_a_out;
  reg [width_b-1:0] q_b_reg;
  reg [width_b-1:0] q_b_out;

  integer idx;
  integer fd;
  integer rc;
  reg [8*256-1:0] line;
  reg [31:0] mif_addr;
  reg [63:0] mif_val;

  initial begin
    for (idx = 0; idx < DEPTH; idx = idx + 1)
      mem[idx] = {width_a{1'b0}};
    q_a_reg = {width_a{1'b0}};
    q_a_out = {width_a{1'b0}};
    q_b_reg = {width_b{1'b0}};
    q_b_out = {width_b{1'b0}};

    if (init_file != "UNUSED" && init_file != "")
    begin
      fd = $fopen(init_file, "r");
      if (fd != 0)
      begin
        while (!$feof(fd))
        begin
          line = 0;
          rc = $fgets(line, fd);
          if (rc > 0)
          begin
            if ($sscanf(line, "%x : %b;", mif_addr, mif_val) == 2)
            begin
              if (mif_addr < DEPTH)
                mem[mif_addr] = mif_val[width_a-1:0];
            end
          end
        end
        $fclose(fd);
      end
    end
  end

  always @(posedge clock0)
  begin
    if (operation_mode != "ROM" && wren_a === 1'b1)
      mem[address_a] <= data_a;
    q_a_reg <= mem[address_a];
    q_a_out <= q_a_reg;
  end

  always @(posedge clock1)
  begin
    q_b_reg <= mem[address_b];
    q_b_out <= q_b_reg;
  end

  assign q_a = (outdata_reg_a == "CLOCK0") ? q_a_out : q_a_reg;
  assign q_b = (outdata_reg_b == "CLOCK1") ? q_b_out : q_b_reg;
  assign eccstatus = 2'b00;

endmodule

module altpll (
  inclk,
  areset,
  pllena,
  clk,
  locked
);

  parameter operation_mode = "NORMAL";
  parameter intended_device_family = "Cyclone II";
  parameter lpm_type = "altpll";
  parameter pll_type = "FAST";
  parameter inclk0_input_frequency = 20000;
  parameter primary_clock = "INCLK0";
  parameter compensate_clock = "CLK0";
  parameter clk0_phase_shift = "0";
  parameter clk0_divide_by = 2;
  parameter clk0_multiply_by = 1;
  parameter clk0_duty_cycle = 50;

  input wire [1:0] inclk;
  input wire areset;
  input wire pllena;
  output wire [5:0] clk;
  output wire locked;

  reg clk0_reg;
  initial clk0_reg = 1'b0;

  always @(posedge inclk[0])
    clk0_reg <= ~clk0_reg;

  assign clk = {5'b00000, clk0_reg};
  assign locked = 1'b1;

endmodule
