`include "alu_opcodes.vh"
`include "sizes.vh"

module alu (
    input wire [`WORD_SIZE-1:0] a,
    input wire [`WORD_SIZE-1:0] b,
    input wire [`ALU_OPCODE_WIDTH-1:0] opcode,

    output reg [`WORD_SIZE-1:0] result,
    output reg flag_c,
    output reg flag_n,
    output reg flag_v,
    output reg flag_z,

    output reg write_c,
    output reg write_v
);
  reg [`WORD_SIZE:0] temp;
  reg signed [2*`WORD_SIZE-1:0] signed_prod;

  always @(*) begin
    result = 0;
    temp = 0;
    signed_prod = 0;

    flag_c = 0;
    flag_n = 0;
    flag_v = 0;
    flag_z = 0;

    write_c = 0;
    write_v = 0;

    case (opcode)
      `ALU_ADD: begin
        // C = produced bit 32
        // V = same sign operands producing different signed result

        temp = {1'b0, a} + {1'b0, b};
        flag_c = temp[`WORD_SIZE];
        flag_v = (~(a[`WORD_SIZE-1] ^ b[`WORD_SIZE-1])) & (temp[`WORD_SIZE-1] ^ a[`WORD_SIZE-1]);

        write_c = 1;
        write_v = 1;

        result = temp[`WORD_SIZE-1:0];
      end

      `ALU_SUB: begin
        // C = no borrow occured
        // V = different sign operands produce result with different sign from A

        temp = {1'b0, a} - {1'b0, b};
        flag_c = ~temp[`WORD_SIZE];
        flag_v = (a[`WORD_SIZE-1] ^ b[`WORD_SIZE-1]) & (temp[`WORD_SIZE-1] ^ a[`WORD_SIZE-1]);

        write_c = 1;
        write_v = 1;

        result = temp[`WORD_SIZE-1:0];
      end

      `ALU_MUL: begin
        // V = signed product can't fit in word size

        signed_prod = $signed(a) * $signed(b);
        flag_v = signed_prod[2*`WORD_SIZE-1:`WORD_SIZE] != {`WORD_SIZE{signed_prod[`WORD_SIZE-1]}};

        write_v = 1;

        result = signed_prod[`WORD_SIZE-1:0];
      end

      `ALU_AND: result = a & b;
      `ALU_OR:  result = a | b;
      `ALU_XOR: result = a ^ b;

      // C = last bit of shifted value
      `ALU_LS: begin
        result = a << b[4:0];
        if (b[4:0] != 0) begin
          flag_c  = a[`WORD_SIZE-b[4:0]];

          write_c = 1;
        end
      end

      `ALU_RS: begin
        result = a >> b[4:0];
        if (b[4:0] != 0) begin
          flag_c  = a[b[4:0]-1];

          write_c = 1;
        end
      end

      `ALU_ARS: begin
        result = $signed(a) >>> b[4:0];
        if (b[4:0] != 0) begin
          flag_c  = a[b[4:0]-1];

          write_c = 1;
        end
      end

      `ALU_RRS: begin
        // C = MSB of rotated result

        if (b[4:0] == 0) begin
          result = a;
        end else begin
          result = (a >> b[4:0]) | (a << (`WORD_SIZE - b[4:0]));
        end

        flag_c  = result[`WORD_SIZE-1];

        write_c = 1;
      end

      default: result = 0;
    endcase

    flag_n = result[`WORD_SIZE-1];
    flag_z = (result == 0);
  end

endmodule
