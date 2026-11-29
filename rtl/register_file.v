`include "sizes.vh"

module register_file (
    input wire clk,
    input wire reset,

    // allow reading 2 registers in single cycle
    input wire [`REG_ADDR_WIDTH-1:0] r1_read_addr,
    output wire [`WORD_SIZE-1:0] r1_read_value,

    input wire [`REG_ADDR_WIDTH-1:0] r2_read_addr,
    output wire [`WORD_SIZE-1:0] r2_read_value,

    input wire [`REG_ADDR_WIDTH-1:0] r_write_addr,
    input wire [`WORD_SIZE-1:0] r_write_value,

    input wire write,

    output wire [`WORD_SIZE-1:0] pc
);

  reg [`WORD_SIZE-1:0] regs[`REG_COUNT];

  assign r1_read_value = regs[r1_read_addr];
  assign r2_read_value = regs[r2_read_addr];
  assign pc = regs[0];

  always @(posedge clk) begin
    if (reset) begin
      for (integer i = 0; i < `REG_COUNT; i = i + 1) regs[i] <= 32'b0;
    end

    if (write) begin
      regs[r_write_addr] <= r_write_value;
    end
  end

endmodule
