module cpu8_core #(
    parameter string PROGRAM_FILE = "demo_cpu8.mem"
) (
    input  logic        clk,
    input  logic        reset,
    input  logic        enable,
    input  logic [7:0]  input_port,

    output logic [7:0]  output_port,
    output logic        halted,
    output logic        flag_zero,
    output logic        flag_carry,
    output logic        flag_negative,

    output logic [7:0]  debug_pc,
    output logic [7:0]  debug_accumulator,
    output logic [15:0] debug_instruction,
    output logic [1:0]  debug_state,
    output logic [7:0]  debug_ram_data,
    output logic [7:0]  debug_alu_result
);
    import cpu8_pkg::*;

    logic [7:0]  program_counter;
    logic [15:0] instruction_register;
    logic [7:0]  accumulator;
    cpu8_state_t state;

    logic [15:0] rom_instruction;
    cpu8_opcode_t opcode;
    logic [7:0] operand;

    logic       ram_write_enable;
    logic [7:0] ram_read_data;

    cpu8_alu_op_t alu_operation;
    logic [7:0]   alu_operand_b;
    logic [7:0]   alu_result;
    logic         alu_carry;
    logic         alu_zero;
    logic         alu_negative;

    cpu8_program_rom #(
        .PROGRAM_FILE(PROGRAM_FILE)
    ) u_program_rom (
        .address     (program_counter),
        .instruction (rom_instruction)
    );

    cpu8_data_ram u_data_ram (
        .clk          (clk),
        .write_enable (ram_write_enable),
        .address      (operand),
        .write_data   (accumulator),
        .read_data    (ram_read_data)
    );

    assign opcode  = cpu8_opcode_t'(instruction_register[15:11]);
    assign operand = instruction_register[7:0];

    always_comb begin
        alu_operation = ALU_PASS_A;
        alu_operand_b = ram_read_data;

        unique case (opcode)
            OP_ADD: begin alu_operation = ALU_ADD; alu_operand_b = ram_read_data; end
            OP_SUB: begin alu_operation = ALU_SUB; alu_operand_b = ram_read_data; end
            OP_AND: begin alu_operation = ALU_AND; alu_operand_b = ram_read_data; end
            OP_OR : begin alu_operation = ALU_OR;  alu_operand_b = ram_read_data; end
            OP_XOR: begin alu_operation = ALU_XOR; alu_operand_b = ram_read_data; end
            OP_ADI: begin alu_operation = ALU_ADD; alu_operand_b = operand; end
            OP_SUI: begin alu_operation = ALU_SUB; alu_operand_b = operand; end
            OP_SHL: begin alu_operation = ALU_SHL; alu_operand_b = 8'h00; end
            OP_SHR: begin alu_operation = ALU_SHR; alu_operand_b = 8'h00; end
            OP_INC: begin alu_operation = ALU_ADD; alu_operand_b = 8'h01; end
            OP_DEC: begin alu_operation = ALU_SUB; alu_operand_b = 8'h01; end
            OP_CMP: begin alu_operation = ALU_SUB; alu_operand_b = ram_read_data; end
            default: begin alu_operation = ALU_PASS_A; alu_operand_b = ram_read_data; end
        endcase
    end

    cpu8_alu u_alu (
        .a         (accumulator),
        .b         (alu_operand_b),
        .operation (alu_operation),
        .result    (alu_result),
        .carry     (alu_carry),
        .zero      (alu_zero),
        .negative  (alu_negative)
    );

    assign ram_write_enable = enable &&
                              (state == STATE_EXECUTE) &&
                              (opcode == OP_STA);

    always_ff @(posedge clk) begin
        if (reset) begin
            program_counter      <= 8'h00;
            instruction_register <= 16'h0000;
            accumulator          <= 8'h00;
            output_port          <= 8'h00;
            flag_zero            <= 1'b1;
            flag_carry           <= 1'b0;
            flag_negative        <= 1'b0;
            state                <= STATE_FETCH;
        end else if (enable) begin
            unique case (state)
                STATE_FETCH: begin
                    instruction_register <= rom_instruction;
                    program_counter      <= program_counter + 8'd1;
                    state                <= STATE_EXECUTE;
                end

                STATE_EXECUTE: begin
                    unique case (opcode)
                        OP_NOP: ;

                        OP_LDI: begin
                            accumulator   <= operand;
                            flag_zero     <= (operand == 8'h00);
                            flag_negative <= operand[7];
                        end

                        OP_LDA: begin
                            accumulator   <= ram_read_data;
                            flag_zero     <= (ram_read_data == 8'h00);
                            flag_negative <= ram_read_data[7];
                        end

                        OP_STA: ;

                        OP_ADD,
                        OP_SUB,
                        OP_AND,
                        OP_OR,
                        OP_XOR,
                        OP_ADI,
                        OP_SUI,
                        OP_SHL,
                        OP_SHR,
                        OP_INC,
                        OP_DEC: begin
                            accumulator   <= alu_result;
                            flag_zero     <= alu_zero;
                            flag_carry    <= alu_carry;
                            flag_negative <= alu_negative;
                        end

                        OP_CMP: begin
                            flag_zero     <= alu_zero;
                            flag_carry    <= alu_carry;
                            flag_negative <= alu_negative;
                        end

                        OP_JMP: program_counter <= operand;
                        OP_JZ : if (flag_zero)     program_counter <= operand;
                        OP_JNZ: if (!flag_zero)    program_counter <= operand;
                        OP_JC : if (flag_carry)    program_counter <= operand;
                        OP_JNC: if (!flag_carry)   program_counter <= operand;
                        OP_JN : if (flag_negative) program_counter <= operand;

                        OP_OUT: output_port <= accumulator;

                        OP_IN: begin
                            accumulator   <= input_port;
                            flag_zero     <= (input_port == 8'h00);
                            flag_negative <= input_port[7];
                        end

                        OP_HLT: state <= STATE_HALTED;
                        default: ;
                    endcase

                    if (opcode != OP_HLT) begin
                        state <= STATE_FETCH;
                    end
                end

                STATE_HALTED: begin
                    state <= STATE_HALTED;
                end

                default: state <= STATE_FETCH;
            endcase
        end
    end

    assign halted             = (state == STATE_HALTED);
    assign debug_pc           = program_counter;
    assign debug_accumulator  = accumulator;
    assign debug_instruction  = instruction_register;
    assign debug_state        = state;
    assign debug_ram_data     = ram_read_data;
    assign debug_alu_result   = alu_result;
endmodule