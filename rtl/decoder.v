`include "sizes.vh"
`include "opcodes.vh"

module decoder (
    input wire clk,
    input wire enable,
    input wire [`INSTR_WIDTH-1:0] instruction,

    output reg [`OPCODE_WIDTH-1:0] opcode,
    output reg [`REG_ADDR_WIDTH-1:0] r1,
    r2,
    r3,
    output reg [9:0] imm,
    output reg invalid_instruction
);

  always @(negedge clk) begin
    if (enable) begin
      imm = 0;
      opcode              <= 0;
      r1                  <= 0;
      r2                  <= 0;
      r3                  <= 0;
      invalid_instruction <= 0;

      case (instruction[15:12])
        4'b0000, 4'b0001, 4'b0010, 4'b0011, 4'b0100, 4'b0101: begin
          case (instruction[10:9])
            2'b00: begin
              r1 <= instruction[5:3];
              r2 <= instruction[8:6];
              r3 <= instruction[2:0];

              case (instruction[14:11])
                4'b0000: opcode <= `ADD;
                4'b0010: opcode <= `SUB;
                4'b0100: opcode <= `MUL;
                4'b0110: opcode <= `AND;
                4'b1000: opcode <= `OR;
                4'b1010: opcode <= `XOR;
                4'b0001: opcode <= `NOT;
                4'b0011: opcode <= `LS;
                4'b0101: opcode <= `RS;
                4'b0111: opcode <= `ARS;
                4'b1001: opcode <= `RRS;
                4'b1011: opcode <= `ADC;

                default: invalid_instruction <= 1;
              endcase

            end

            2'b10, 2'b11: begin
              if (instruction[15:10] != 1) begin
                invalid_instruction <= 1;
              end else begin
                r1       <= instruction[2:0];
                imm[6:0] <= instruction[9:3];

                opcode   <= `BD;
              end
            end

            default: invalid_instruction <= 1;
          endcase
        end

        4'b0110: begin
          imm[8:0] <= instruction[8:0];

          case (instruction[11:9])
            3'b000: opcode <= `BZ;
            3'b001: opcode <= `BV;
            3'b010: opcode <= `BC;
            3'b011: opcode <= `BN;
            3'b100: opcode <= `BLT;
            3'b101: opcode <= `BGT;
            3'b110: opcode <= `BULE;
            3'b111: opcode <= `BUGT;

            default: invalid_instruction <= 1;
          endcase
        end

        4'b0111: begin
          case (instruction[11:9])
            3'b000: opcode <= `SWI;
            3'b001: opcode <= `HALT;

            3'b010, 3'b011: begin
              imm[9:0] <= instruction[9:0];

              opcode   <= `LVAL;
            end

            3'b100, 3'b101: begin
              r1       <= instruction[2:0];
              r2       <= instruction[5:3];
              imm[3:0] <= instruction[9:6];

              opcode   <= `CMP;
            end

            3'b110: begin
              r1     <= instruction[2:0];

              opcode <= instruction[8] ? `MRF : `MFR;
            end

            3'b111: begin
              imm[8:0] <= instruction[8:0];

              opcode   <= `B;
            end

            default: invalid_instruction <= 1;
          endcase
        end

        4'b1000: begin
          r1       <= instruction[5:3];
          r3       <= instruction[2:0];
          imm[3:0] <= instruction[11:8];

          case (instruction[7:6])
            2'b00: opcode <= `ILS;
            2'b01: opcode <= `IRS;
            2'b10: opcode <= `IARS;
            2'b11: opcode <= `IRRS;

            default: invalid_instruction <= 1;
          endcase
        end

        4'b1001: begin
          r1       <= instruction[5:3];
          r3       <= instruction[2:0];
          imm[5:0] <= instruction[11:6];

          opcode   <= `CP;
        end

        4'b1010, 4'b1011: begin
          r1       <= instruction[2:0];
          r2       <= instruction[5:3];
          imm[5:0] <= instruction[11:6];

          opcode   <= instruction[12] ? `ALOAD : `ASTORE;
        end

        4'b1100: begin
          r1       <= instruction[2:0];
          imm[8:0] <= instruction[11:3];

          opcode   <= `BL;
        end

        4'b1101: begin
          r1       <= instruction[5:3];
          r3       <= instruction[2:0];
          imm[5:0] <= instruction[11:6];

          opcode   <= `SWAP;
        end

        4'b1110, 4'b1111: begin
          r1       <= instruction[2:0];
          r2       <= instruction[5:3];
          imm[5:0] <= instruction[11:6];

          opcode   <= instruction[12] ? `LOAD : `STORE;
        end

        default: invalid_instruction <= 1;
      endcase
    end
  end

endmodule
