package cpu8_pkg;
    typedef enum logic [4:0] {
        OP_NOP = 5'h00,
        OP_LDI = 5'h01,
        OP_LDA = 5'h02,
        OP_STA = 5'h03,
        OP_ADD = 5'h04,
        OP_SUB = 5'h05,
        OP_AND = 5'h06,
        OP_OR  = 5'h07,
        OP_XOR = 5'h08,
        OP_ADI = 5'h09,
        OP_SUI = 5'h0A,
        OP_SHL = 5'h0B,
        OP_SHR = 5'h0C,
        OP_INC = 5'h0D,
        OP_DEC = 5'h0E,
        OP_CMP = 5'h0F,
        OP_JMP = 5'h10,
        OP_JZ  = 5'h11,
        OP_JNZ = 5'h12,
        OP_JC  = 5'h13,
        OP_JNC = 5'h14,
        OP_JN  = 5'h15,
        OP_OUT = 5'h16,
        OP_IN  = 5'h17,
        OP_HLT = 5'h1F
    } cpu8_opcode_t;

    typedef enum logic [1:0] {
        STATE_FETCH   = 2'b00,
        STATE_EXECUTE = 2'b01,
        STATE_HALTED  = 2'b10
    } cpu8_state_t;

    typedef enum logic [3:0] {
        ALU_PASS_A = 4'h0,
        ALU_ADD    = 4'h1,
        ALU_SUB    = 4'h2,
        ALU_AND    = 4'h3,
        ALU_OR     = 4'h4,
        ALU_XOR    = 4'h5,
        ALU_SHL    = 4'h6,
        ALU_SHR    = 4'h7
    } cpu8_alu_op_t;
endpackage