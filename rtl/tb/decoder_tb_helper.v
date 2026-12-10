`timescale 1ns / 1ps

`include "sizes.vh"

module decoder_tb_helper;

  reg clk;
  reg enable;
  reg [`INSTR_WIDTH-1:0] instruction;

  wire [`OPCODE_WIDTH-1:0] opcode;
  wire [`REG_ADDR_WIDTH-1:0] r1;
  wire [`REG_ADDR_WIDTH-1:0] r2;
  wire [`REG_ADDR_WIDTH-1:0] r3;
  wire [9:0] imm;
  wire invalid_instruction;

  integer total;
  integer passed;
  integer failed;

  decoder dut (
      .clk   (clk),
      .enable(enable),

      .instruction(instruction),

      .opcode(opcode),
      .r1    (r1),
      .r2    (r2),
      .r3    (r3),
      .imm   (imm),

      .invalid_instruction(invalid_instruction)
  );

  task finish;
    begin
      $display("==========================");
      $display("Passed: %0d", passed);
      $display("Failed: %0d", failed);
      $display("Total : %0d", total);

      $finish();
    end
  endtask

  task test;
    input [`INSTR_WIDTH-1:0] test_instruction;

    input [`OPCODE_WIDTH-1:0] expected_opcode;
    input [`REG_ADDR_WIDTH-1:0] expected_r1;
    input [`REG_ADDR_WIDTH-1:0] expected_r2;
    input [`REG_ADDR_WIDTH-1:0] expected_r3;
    input [9:0] expected_imm;
    input expected_invalid_instruction;

    begin
      @(posedge clk);
      instruction = test_instruction;
      enable = 1;

      @(negedge clk);
      @(posedge clk);
      enable = 0;
      #1;

      total += 1;

      if (opcode !== expected_opcode ||
          r1 !== expected_r1 ||
          r2 !== expected_r2 ||
          r3 !== expected_r3 ||
          imm !== expected_imm ||
          invalid_instruction !== expected_invalid_instruction) begin
        $display("==== FAIL #%0d instruction=%b", total, instruction);
        $display("Expected:");
        $display("opcode=%d actual=%d", expected_opcode, opcode);
        $display("r1=%b actual=%b", expected_r1, r1);
        $display("r2=%b actual=%b", expected_r2, r2);
        $display("r3=%b actual=%b", expected_r3, r3);
        $display("imm=%b actual=%b", expected_imm, imm);
        $display("invalid_instruction=%b actual=%b\n", expected_invalid_instruction,
                 invalid_instruction);

        failed += 1;
      end else begin
        passed += 1;
      end
    end
  endtask

  task test_enable;
    input [`INSTR_WIDTH-1:0] test_instruction;

    reg [`OPCODE_WIDTH-1:0] expected_opcode;
    reg [`REG_ADDR_WIDTH-1:0] expected_r1;
    reg [`REG_ADDR_WIDTH-1:0] expected_r2;
    reg [`REG_ADDR_WIDTH-1:0] expected_r3;
    reg [9:0] expected_imm;
    reg expected_invalid_instruction;

    begin
      @(posedge clk);
      enable = 1;

      @(negedge clk);
      @(posedge clk);
      enable = 0;

      expected_opcode = opcode;
      expected_r1 = r1;
      expected_r2 = r2;
      expected_r3 = r3;
      expected_imm = imm;
      expected_invalid_instruction = invalid_instruction;

      instruction = ~instruction;

      @(negedge clk);
      @(posedge clk);

      if (opcode !== expected_opcode ||
          r1 !== expected_r1 ||
          r2 !== expected_r2 ||
          r3 !== expected_r3 ||
          imm !== expected_imm ||
          invalid_instruction !== expected_invalid_instruction) begin
        $display("=====FAIL: enable test");
        $finish();
      end
    end
  endtask

  initial clk = 0;
  always #5 clk = ~clk;

  initial begin
    $dumpfile("decoder.vcd");
    $dumpvars(0, decoder_tb_helper);

    total = 0;
    passed = 0;
    failed = 0;

    enable = 0;
    instruction = 0;
  end

endmodule
