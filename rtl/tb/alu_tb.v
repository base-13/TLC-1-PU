`timescale 1ns / 1ps

`include "alu_opcodes.vh"
`include "sizes.vh"

module alu_tb;

  reg [`WORD_SIZE-1:0] a, b;
  reg [`ALU_OPCODE_WIDTH-1:0] opcode;

  wire [`WORD_SIZE-1:0] result;
  wire flag_c, flag_n, flag_v, flag_z;
  wire write_c, write_v;

  integer total;
  integer passed;
  integer failed;

  alu dut (
      .a(a),
      .b(b),
      .opcode(opcode),
      .result(result),
      .flag_c(flag_c),
      .flag_n(flag_n),
      .flag_v(flag_v),
      .flag_z(flag_z),
      .write_c(write_c),
      .write_v(write_v)
  );

  task static check;
    input [`WORD_SIZE-1:0] expected_result;
    input expected_c;
    input expected_n;
    input expected_v;
    input expected_z;
    input expected_write_c;
    input expected_write_v;

    begin
      #5;

      if (result !== expected_result ||
          flag_n !== expected_n ||
          flag_z !== expected_z ||
          flag_c !== expected_c ||
          flag_v !== expected_v ||
          write_c !== expected_write_c ||
          write_v !== expected_write_v) begin
        $display("=====FAIL #%0d opcode=%h a=%h b=%h", total + 1, opcode, a, b);
        $display("Result:     expected=%h actual=%h", expected_result, result);
        $display("Flags: CNVZ expected=%b%b%b%b actual=%b%b%b%b", expected_c, expected_n,
                 expected_v, expected_z, flag_c, flag_n, flag_v, flag_z);
        $display("Writes C V: expected=%b%b   actual=%b%b\n", expected_write_c, expected_write_v,
                 write_c, write_v);

        failed += 1;
      end else begin
        passed += 1;
      end
      total += 1;
    end
  endtask

  initial begin
    total = 0;
    passed = 0;
    failed = 0;

    // ADD
    opcode = `ALU_ADD;

    a = 32'd2;
    b = 32'd2;
    check(32'd4, 0, 0, 0, 0, 1, 1);

    // unsigned carry
    a = 32'hFFFFFFFF;
    b = 32'd1;
    check(32'h0, 1, 0, 0, 1, 1, 1);

    // signed overflow
    a = 32'h7FFFFFFF;
    b = 32'd1;
    check(32'h80000000, 0, 1, 1, 0, 1, 1);

    // negative signed overflow
    a = 32'h80000000;
    b = 32'hFFFFFFFF;
    check(32'h7FFFFFFF, 1, 0, 1, 0, 1, 1);

    // SUB
    opcode = `ALU_SUB;

    a = 32'd5;
    b = 32'd3;
    check(32'd2, 1, 0, 0, 0, 1, 1);

    // borrow
    a = 32'd3;
    b = 32'd5;
    check(32'hFFFFFFFE, 0, 1, 0, 0, 1, 1);

    // positive - negative overflow
    a = 32'h7FFFFFFF;
    b = 32'hFFFFFFFF;
    check(32'h80000000, 0, 1, 1, 0, 1, 1);

    // negative - positive overflow
    a = 32'h80000000;
    b = 32'd1;
    check(32'h7FFFFFFF, 1, 0, 1, 0, 1, 1);

    // equality
    a = 32'h12345678;
    b = 32'h12345678;
    check(32'h0, 1, 0, 0, 1, 1, 1);

    // MUL
    opcode = `ALU_MUL;

    a = 32'd10;
    b = 32'd20;
    check(32'd200, 0, 0, 0, 0, 0, 1);

    // signed overflow
    a = 32'h7FFFFFFF;
    b = 32'd2;
    check(32'hFFFFFFFE, 0, 1, 1, 0, 0, 1);

    // negative mul
    a = -32'sd10;
    b = 32'd5;
    check(-32'sd50, 0, 1, 0, 0, 0, 1);

    // zero mul
    a = 32'd0;
    b = 32'hFFFFFFFF;
    check(32'd0, 0, 0, 0, 1, 0, 1);

    // AND
    opcode = `ALU_AND;

    a = 32'hFFFFFFFF;
    b = 32'h12345678;
    check(32'h12345678, 0, 0, 0, 0, 0, 0);

    a = 32'h80000000;
    b = 32'h80000000;
    check(32'h80000000, 0, 1, 0, 0, 0, 0);

    a = 32'hAAAAAAAA;
    b = 32'h55555555;
    check(32'h00000000, 0, 0, 0, 1, 0, 0);

    // OR
    opcode = `ALU_OR;

    a = 32'hAAAAAAAA;
    b = 32'h55555555;
    check(32'hFFFFFFFF, 0, 1, 0, 0, 0, 0);

    a = 32'h00000000;
    b = 32'h12345678;
    check(32'h12345678, 0, 0, 0, 0, 0, 0);

    // XOR
    opcode = `ALU_XOR;

    a = 32'hAAAAAAAA;
    b = 32'h55555555;
    check(32'hFFFFFFFF, 0, 1, 0, 0, 0, 0);

    a = 32'h12345678;
    b = 32'h12345678;
    check(32'h00000000, 0, 0, 0, 1, 0, 0);

    // LS
    opcode = `ALU_LS;

    a = 32'h00000001;
    b = 32'd1;
    check(32'h00000002, 0, 0, 0, 0, 1, 0);

    // shifted-out bit
    a = 32'h80000000;
    b = 32'd1;
    check(32'h00000000, 1, 0, 0, 1, 1, 0);

    // zero shift
    a = 32'h12345678;
    b = 32'd0;
    check(32'h12345678, 0, 0, 0, 0, 0, 0);

    // RS
    opcode = `ALU_RS;

    a = 32'h80000000;
    b = 32'd1;
    check(32'h40000000, 0, 0, 0, 0, 1, 0);

    a = 32'h00000003;
    b = 32'd1;
    check(32'h00000001, 1, 0, 0, 0, 1, 0);

    // ARS
    opcode = `ALU_ARS;

    a = 32'h80000000;
    b = 32'd1;
    check(32'hC0000000, 0, 1, 0, 0, 1, 0);

    a = 32'hFFFFFFFF;
    b = 32'd4;
    check(32'hFFFFFFFF, 1, 1, 0, 0, 1, 0);

    // RRS
    opcode = `ALU_RRS;

    a = 32'h80000001;
    b = 32'd1;
    check(32'hC0000000, 1, 1, 0, 0, 1, 0);

    a = 32'h12345678;
    b = 32'd0;
    check(32'h12345678, 0, 0, 0, 0, 1, 0);

    // default opcode
    opcode = {`ALU_OPCODE_WIDTH{1'b1}};
    a = 32'hFFFFFFFF;
    b = 32'hFFFFFFFF;
    check(32'h0, 0, 0, 0, 1, 0, 0);

    $display("==========================");
    $display("Passed: %0d", passed);
    $display("Failed: %0d", failed);
    $display("Total : %0d", total);

    $finish;
  end

endmodule
