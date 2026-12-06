`timescale 1ns / 1ps

`include "sizes.vh"

module register_file_tb;

  reg clk;
  reg reset;

  reg [`REG_ADDR_WIDTH-1:0] r1_read_addr;
  wire [`WORD_SIZE-1:0] r1_read_value;

  reg [`REG_ADDR_WIDTH-1:0] r2_read_addr;
  wire [`WORD_SIZE-1:0] r2_read_value;

  reg [`REG_ADDR_WIDTH-1:0] r_write_addr;
  reg [`WORD_SIZE-1:0] r_write_value;

  reg write;

  wire [`WORD_SIZE-1:0] pc;

  register_file dut (
      .clk  (clk),
      .reset(reset),

      .r1_read_addr (r1_read_addr),
      .r1_read_value(r1_read_value),

      .r2_read_addr (r2_read_addr),
      .r2_read_value(r2_read_value),

      .r_write_addr (r_write_addr),
      .r_write_value(r_write_value),

      .write(write),

      .pc(pc)
  );

  initial clk = 0;
  always #5 clk = ~clk;

  initial begin
    $dumpfile("register_file.vcd");
    $dumpvars(0, register_file_tb);

    reset = 0;
    write = 0;
    r1_read_addr = 0;
    r2_read_addr = 0;
    r_write_addr = 0;
    r_write_value = 0;

    reset = 1;
    @(posedge clk);
    #1;
    reset = 0;

    for (integer i = 0; i < `REG_COUNT; i = i + 1) begin
      r1_read_addr = i;
      #1;
      if (r1_read_value !== 0) $display("Reset failed: regs[%0d] = %h", i, r1_read_value);
    end

    for (integer i = 0; i < `REG_COUNT; i += 1) begin
      @(negedge clk);
      write = 1;
      r_write_addr = i;
      r_write_value = 32'hA5000000 | i;

      @(posedge clk);
      #1;

      write = 0;
      r1_read_addr = i;
      #1;

      if (r1_read_value !== (32'hA5000000 | i))
        $display(
            "R/W failed: regs[%0d], expected %h, got %h", i, (32'hA5000000 | i), r1_read_value
        );
    end

    r1_read_addr = 3;
    r2_read_addr = 7;
    #1;

    if (r1_read_value !== 32'hA5000003)
      $display("Read port 1 failed: expected %h, got %h", 32'hA5000003, r1_read_value);

    if (r2_read_value !== 32'hA5000007)
      $display("Read port 2 failed: expected %h, got %h", 32'hA5000007, r2_read_value);

    r1_read_addr = 0;
    #1;

    if (pc !== r1_read_value)
      $display("PC output mismatch: expected %h, got %h", r1_read_value, pc);

    @(negedge clk);
    write = 1;
    r_write_addr = 5;
    r_write_value = 32'hFEEDCEED;

    @(posedge clk);
    #1;
    write = 0;

    r1_read_addr = 5;
    #1;

    if (r1_read_value !== 32'hFEEDCEED)
      $display("Overwrite failed: expected %h, got %h", 32'hFEEDCEED, r1_read_value);

    @(negedge clk);
    r_write_addr = 5;
    r_write_value = 32'h12345678;
    write = 0;

    @(posedge clk);
    #1;

    if (r1_read_value !== 32'hFEEDCEED)
      $display("Write disabled test failed: register changed unexpectedly");

    $finish;
  end

endmodule
