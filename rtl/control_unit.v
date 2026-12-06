`include "alu_opcodes.vh"
`include "opcodes.vh"
`include "sizes.vh"

module control_unit (
    input wire clk,
    input wire reset,

    output reg  [`WORD_SIZE-1:0] mem_addr,
    output reg  [`WORD_SIZE-1:0] mem_wdata,
    input  wire [`WORD_SIZE-1:0] mem_rdata,

    output reg  mem_read,
    output reg  mem_write,
    output reg  mem_lock,
    input  wire mem_ready,

    output reg halted
);
  localparam reg [2:0] IFETCH = 0;
  localparam reg [2:0] IFETCH_WAIT = 1;
  localparam reg [2:0] DECODE = 2;
  localparam reg [2:0] EXECUTE = 3;
  localparam reg [2:0] PC_ADVANCE = 4;
  localparam reg [2:0] MOP = 5;
  localparam reg [2:0] MOP_WAIT = 6;
  localparam reg [2:0] HALTED = 7;

  localparam reg PRIVILEGED = 0;
  localparam reg RESTRICTED = 1;

  reg [2:0] state, next_state;
  reg mode;

  reg buffer_valid;
  reg [`WORD_SIZE-1:0] buffer_addr;
  reg [`WORD_SIZE-1:0] instruction_buffer;
  reg instruction_hi;

  wire [`INSTR_WIDTH-1:0] cur_instruction;

  wire [`OPCODE_WIDTH-1:0] opcode;
  wire [`REG_ADDR_WIDTH-1:0] r1, r2, r3;
  wire [9:0] imm;
  wire invalid_instruction;
  reg [`WORD_SIZE-1:0] temp;
  reg [1:0] exec_ret_state;

  reg [`WORD_SIZE-1:0] mem_req_addr;
  reg mem_req_read;
  reg mem_req_write;

  reg decoder_enable;

  reg [`REG_ADDR_WIDTH-1:0] r1_read_addr;
  reg [`REG_ADDR_WIDTH-1:0] r2_read_addr;

  wire [`WORD_SIZE-1:0] r1_read_value;
  wire [`WORD_SIZE-1:0] r2_read_value;

  reg [`REG_ADDR_WIDTH-1:0] r_write_addr;
  reg [`WORD_SIZE-1:0] r_write_value;
  reg r_write;

  reg [`WORD_SIZE-1:0] alu_a;
  reg [`WORD_SIZE-1:0] alu_b;
  reg [`ALU_OPCODE_WIDTH-1:0] alu_opcode;

  wire [`WORD_SIZE-1:0] alu_result;
  reg p_n, p_z, p_c, p_v;
  reg r_n, r_z, r_c, r_v;
  wire alu_n, alu_z, alu_c, alu_v;
  wire alu_w_c, alu_w_v;

  wire [`WORD_SIZE-1:0] pc;

  assign halted = (state == HALTED);

  assign cur_instruction = instruction_hi ? instruction_buffer[31:16] : instruction_buffer[15:0];

  register_file regs (
      .clk  (clk),
      .reset(reset),

      .r1_read_addr (r1_read_addr),
      .r1_read_value(r1_read_value),

      .r2_read_addr (r2_read_addr),
      .r2_read_value(r2_read_value),

      .r_write_addr (r_write_addr),
      .r_write_value(r_write_value),

      .write(r_write),

      .pc(pc)
  );

  decoder decoder_inst (
      .clk        (clk),
      .enable     (decoder_enable),
      .instruction(cur_instruction),

      .opcode             (opcode),
      .r1                 (r1),
      .r2                 (r2),
      .r3                 (r3),
      .imm                (imm),
      .invalid_instruction(invalid_instruction)
  );

  alu alu_inst (
      .a     (alu_a),
      .b     (alu_b),
      .opcode(alu_opcode),

      .result(alu_result),
      .flag_n(alu_n),
      .flag_z(alu_z),
      .flag_c(alu_c),
      .flag_v(alu_v),

      .write_c(alu_w_c),
      .write_v(alu_w_v)
  );

  function automatic is_buffer_valid;
    begin
      is_buffer_valid = buffer_valid && ((buffer_addr == pc) || (buffer_addr == pc + 2));
    end
  endfunction

  function automatic get_n;
    begin
      get_n = mode == PRIVILEGED ? p_n : r_n;
    end
  endfunction

  function automatic get_c;
    begin
      get_c = mode == PRIVILEGED ? p_c : r_c;
    end
  endfunction


  function automatic get_v;
    begin
      get_v = mode == PRIVILEGED ? p_v : r_v;
    end
  endfunction

  function automatic get_z;
    begin
      get_z = mode == PRIVILEGED ? p_z : r_z;
    end
  endfunction

  function automatic update_flags;
    begin
      if (mode == PRIVILEGED) begin
        if (alu_w_c) p_c = alu_c;
        p_n = alu_n;
        if (alu_w_v) p_v = alu_v;
        p_z = alu_z;
      end else begin
        if (alu_w_c) r_c = alu_c;
        r_n = alu_n;
        if (alu_w_v) r_v = alu_v;
        r_z = alu_z;
      end
    end
  endfunction

  function automatic iupdate_flags;
    input flag_m, flag_c, flag_n, flag_v, flag_z;

    begin
      if (mode == PRIVILEGED) begin
        mode = flag_m;

        p_c  = flag_c;
        p_n  = flag_n;
        p_v  = flag_v;
        p_z  = flag_z;
      end else begin
        r_c = flag_c;
        r_n = flag_n;
        r_v = flag_v;
        r_z = flag_z;
      end
    end
  endfunction

  always @(posedge clk) begin
    state   = next_state;
    r_write = 0;

    if (reset) begin
      p_c            <= 0;
      p_n            <= 0;
      p_v            <= 0;
      p_z            <= 0;

      r_c            <= 0;
      r_n            <= 0;
      r_v            <= 0;
      r_z            <= 0;

      alu_c          <= 0;
      alu_n          <= 0;
      alu_v          <= 0;
      alu_z          <= 0;

      mem_read       <= 0;
      mem_write      <= 0;
      mem_lock       <= 0;
      mem_req_read   <= 0;
      mem_req_write  <= 0;

      state          <= IFETCH;
      mode           <= PRIVILEGED;

      buffer_valid   <= 0;

      decoder_enable <= 0;
    end

    case (state)
      IFETCH: begin
        if (!is_buffer_valid()) begin
          // if memory bus is busy, skip operation, next state will be IFETCH
          if (!mem_ready) begin
            mem_read       <= 1;
            mem_addr       <= pc;

            buffer_addr    <= pc;
            instruction_hi <= 0;

            next_state     <= IFETCH_WAIT;
          end
        end
      end

      IFETCH_WAIT: begin
        if (mem_ready) begin
          instruction_buffer <= mem_rdata;
          buffer_valid       <= 1;

          mem_read           <= 0;

          next_state         <= DECODE;
        end
      end

      DECODE: begin
        decoder_enable <= 1;

        next_state     <= EXECUTE;
      end

      EXECUTE: begin
        decoder_enable <= 0;

        if (invalid_instruction) begin
          r_write_addr  <= 0;
          r_write_value <= 32'h8;  // invalid instruction exception vector
          r_write       <= 1;

          next_state    <= IFETCH;
        end else begin
          case (opcode)
            `ADD, `SUB, `MUL, `AND, `OR, `XOR, `LS, `RS, `ARS, `RRS, `ADC: begin
              r1_read_addr = r1;
              r2_read_addr = r2;

              alu_a        = r1_read_value;
              alu_b        = r2_read_value;

              case (opcode)
                `ADD: alu_opcode = `ALU_ADD;
                `SUB: alu_opcode = `ALU_SUB;
                `MUL: alu_opcode = `ALU_MUL;
                `AND: alu_opcode = `ALU_AND;
                `OR:  alu_opcode = `ALU_OR;
                `XOR: alu_opcode = `ALU_XOR;
                `LS:  alu_opcode = `ALU_LS;
                `RS:  alu_opcode = `ALU_RS;
                `ARS: alu_opcode = `ALU_ARS;
                `RRS: alu_opcode = `ALU_RRS;
                `ADC: alu_opcode = `ALU_ADD;
              endcase

              update_flags();

              if (alu_opcode == `ADC) begin
                alu_a = get_c();
                alu_b = alu_result;
              end

              r_write_addr  <= r3;
              r_write_value <= alu_result;
              r_write       <= 1;

              next_state    <= r3 == 0 ? IFETCH : PC_ADVANCE;
            end

            `ILS, `IRS, `IARS, `IRRS: begin
              r1_read_addr = r1;

              alu_a = r1_read_value;
              alu_b = imm;

              case (opcode)
                `LS:  alu_opcode = `ALU_LS;
                `RS:  alu_opcode = `ALU_RS;
                `ARS: alu_opcode = `ALU_ARS;
                `RRS: alu_opcode = `ALU_RRS;
              endcase

              r_write_addr  <= r3;
              r_write_value <= alu_result;
              r_write       <= 1;

              update_flags();

              next_state <= r3 == 0 ? IFETCH : PC_ADVANCE;
            end

            `BZ, `BV, `BC, `BN, `BLT, `BGT, `BULE, `BUGT, `B: begin
              // sign extend imm9
              temp = {{22{imm[8]}}, imm, 0};

              r_write_addr  <= 0;
              r_write_value <= pc + $signed(temp);

              case (opcode)
                `BZ: begin
                  if (get_z()) begin
                    r_write <= 1;

                    next_state <= IFETCH;
                  end else begin
                    next_state <= PC_ADVANCE;
                  end
                end

                `BN: begin
                  if (get_n()) begin
                    r_write <= 1;

                    next_state <= IFETCH;
                  end else begin
                    next_state <= PC_ADVANCE;
                  end
                end

                `BC: begin
                  if (get_c()) begin
                    r_write <= 1;

                    next_state <= IFETCH;
                  end else begin
                    next_state <= PC_ADVANCE;
                  end
                end

                `BV: begin
                  if (get_v()) begin
                    r_write <= 1;

                    next_state <= IFETCH;
                  end else begin
                    next_state <= PC_ADVANCE;
                  end
                end

                `BLT: begin
                  if (get_n() != get_v()) begin
                    r_write <= 1;

                    next_state <= IFETCH;
                  end else begin
                    next_state <= PC_ADVANCE;
                  end
                end

                `BGT: begin
                  if (!get_z() & (get_n() == get_v())) begin
                    r_write <= 1;

                    next_state <= IFETCH;
                  end else begin
                    next_state <= PC_ADVANCE;
                  end
                end

                `BULE: begin
                  if (!get_c() | get_z()) begin
                    r_write <= 1;

                    next_state <= IFETCH;
                  end else begin
                    next_state <= PC_ADVANCE;
                  end
                end

                `BUGT: begin
                  if (get_c() & !get_z()) begin
                    r_write <= 1;

                    next_state <= IFETCH;
                  end else begin
                    next_state <= PC_ADVANCE;
                  end
                end

                `B: begin
                  r_write <= 1;

                  next_state <= IFETCH;
                end
              endcase
            end

            `LVAL: begin
              r1_read_addr = 7;

              r_write_addr  <= 7;
              r_write_value <= {r1_read_value[31:10], imm};
              r_write       <= 1;
            end

            `MFR: begin
              r1_read_addr = r1;

              r_write_addr  <= r1;
              r_write_value <= {r1_read_value[31:5], mode, get_c(), get_n(), get_v(), get_z()};
              r_write       <= 1;

              next_state    <= PC_ADVANCE;
            end

            `MRF: begin
              r1_read_addr = r1;

              iupdate_flags(r1_read_value[4], r1_read_value[3], r1_read_value[2], r1_read_value[1],
                            r1_read_value[0]);

              next_state <= PC_ADVANCE;
            end

            `LOAD, `STORE: begin
              if (exec_ret_state == 0) begin
                // sign extend imm6
                temp         = {{26{imm[5]}}, imm};

                r1_read_addr = r1;
                r2_read_addr = r2;
                temp         = $signed(temp) + r1_read_value;

                mem_req_addr <= temp;

                if (opcode == `LOAD) begin
                  mem_req_read  <= 1;
                  mem_req_write <= 0;
                end else begin
                  mem_req_read  <= 0;
                  mem_req_write <= 1;

                  mem_wdata     <= r2_read_value;
                end

                next_state <= MOP;

                exec_ret_state <= 1;
              end else if (exec_ret_state == 1) begin
                next_state <= PC_ADVANCE;

                mem_req_read <= 0;
                mem_req_write <= 0;

                if (opcode == `LOAD) begin
                  r_write_addr  <= r2;
                  r_write_value <= mem_rdata;
                  r_write       <= 1;

                  if (r2 == 0) next_state <= IFETCH;
                end

                exec_ret_state <= 0;
              end
            end

            `CMP: begin
              r1_read_addr = r1;
              r2_read_addr = r2;

              alu_a        = r1_read_value;
              alu_b        = r2_read_value << imm;
              alu_opcode   = `ALU_SUB;

              update_flags();

              next_state <= PC_ADVANCE;
            end

            `SWI: begin
              r_write_addr  <= 0;
              r_write_value <= 32'h4;  // SW interrupt vector
              r_write       <= 1;

              mode          <= PRIVILEGED;

              next_state    <= IFETCH;
            end

            `CP: begin
              // sign extend imm6
              temp         = {{26{imm[5]}}, imm};

              r1_read_addr = r1;
              temp         = $signed(temp) + r1_read_value;

              r_write_addr  <= r3;
              r_write_value <= temp;
              r_write       <= 1;

              next_state    <= r3 == 0 ? IFETCH : PC_ADVANCE;
            end

            `HALT: begin
              if (mode == PRIVILEGED) begin
                halted     <= 1;
                next_state <= HALTED;
              end else begin
                next_state <= PC_ADVANCE;
              end
            end

            `ALOAD, `ASTORE: begin
              if (exec_ret_state == 0) begin
                mem_lock <= 1;

                // sign extend imm6
                temp         = {{26{imm[5]}}, imm};

                r1_read_addr = r1;
                r2_read_addr = r2;
                temp         = $signed(temp) + r1_read_value;

                mem_req_addr <= temp;

                if (opcode == `ALOAD) begin
                  mem_req_read  <= 1;
                  mem_req_write <= 0;
                end else begin
                  mem_req_read <= 0;
                  mem_req_write <= 1;

                  mem_wdata <= r2_read_value;
                end

                next_state <= MOP;

                exec_ret_state <= 1;
              end else if (exec_ret_state == 1) begin
                next_state <= PC_ADVANCE;

                mem_req_read <= 0;
                mem_req_write <= 0;

                if (opcode == `ALOAD) begin

                  r_write_addr  <= r2;
                  r_write_value <= mem_rdata;
                  r_write       <= 1;

                  if (r2 == 0) next_state <= IFETCH;
                end

                exec_ret_state <= 0;

                mem_lock <= 0;
              end
            end

            `BL: begin
              if (exec_ret_state == 0) begin
                // sign extend imm9
                temp = {{22{imm[8]}}, imm, 0};

                // write LR
                r_write_addr   <= 1;
                r_write_value  <= pc;
                r_write        <= 1;

                exec_ret_state <= 1;
              end else if (exec_ret_state == 1) begin
                r1_read_addr   <= r1;

                r_write_addr   <= 0;
                r_write_value  <= $signed(temp) + r1_read_value;
                r_write        <= 1;

                next_state     <= IFETCH;

                exec_ret_state <= 0;
              end
            end

            `SWAP: begin
              if (exec_ret_state == 0) begin
                mem_lock <= 1;

                // sign extend imm6
                temp         = {{26{imm[5]}}, imm};

                r1_read_addr = r1;
                r2_read_addr = r3;
                temp         = $signed(temp) + r1_read_value;

                mem_req_addr   <= temp;
                mem_req_read   <= 1;
                mem_req_write  <= 0;

                next_state     <= MOP;

                exec_ret_state <= 1;
              end else if (exec_ret_state == 1) begin
                r_write_addr <= r3;
                r_write_value = mem_rdata;

                mem_wdata = r2_read_value;

                mem_req_read   <= 0;
                mem_req_read   <= 1;

                next_state     <= MOP;

                exec_ret_state <= 2;
              end else if (exec_ret_state == 2) begin
                mem_lock       <= 0;

                next_state     <= r3 == 0 ? IFETCH : PC_ADVANCE;

                exec_ret_state <= 0;
              end
            end

            `BD: begin
              if (mode == PRIVILEGED) begin
                r1_read_addr = r1;
                temp = r1_read_value + {{24{imm[6]}}, imm, 0};

                r_write_addr  <= 0;
                r_write_value <= tmep;
                r_write       <= 1;

                mode          <= RESTRICTED;

                next_state    <= IFETCH;
              end else begin
                next_state <= PC_ADVANCE;
              end
            end

            default: begin
            end
          endcase
        end
      end

      MOP: begin
        // if memory bus is busy, skip operation, next state will be MOP
        if (!mem_ready) begin
          mem_addr      <= mem_req_addr;
          mem_read      <= mem_req_read;
          mem_write     <= mem_req_write;

          mem_req_read  <= 0;
          mem_req_write <= 0;

          next_state    <= MOP_WAIT;
        end
      end

      MOP_WAIT: begin
        if (mem_ready) begin
          mem_read  <= 0;
          mem_write <= 0;

          next_state = EXECUTE;
        end
      end

      PC_ADVANCE: begin
        r_write_addr  <= 0;
        r_write_value <= pc + 2;
        r_write       <= 1;

        if (is_buffer_valid()) begin
          if (!instruction_hi) instruction_hi <= 1;

          next_state <= EXECUTE;
        end else begin
          next_state <= IFETCH;
        end
      end
    endcase
  end

endmodule
