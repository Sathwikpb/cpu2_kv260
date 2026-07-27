module cpu8_alu (
    input  logic [7:0]              a,
    input  logic [7:0]              b,
    input  cpu8_pkg::cpu8_alu_op_t operation,
    output logic [7:0]              result,
    output logic                    carry,
    output logic                    zero,
    output logic                    negative
);
    import cpu8_pkg::*;

    logic [8:0] wide_result;

    always_comb begin
        result      = a;
        carry       = 1'b0;
        wide_result = 9'b0;

        unique case (operation)
            ALU_PASS_A: result = a;

            ALU_ADD: begin
                wide_result = {1'b0, a} + {1'b0, b};
                result       = wide_result[7:0];
                carry        = wide_result[8];
            end

            ALU_SUB: begin
                result = a - b;
                carry  = (a >= b); // Carry=1 means no unsigned borrow.
            end

            ALU_AND: begin
                result = a & b;
                carry  = 1'b0;
            end

            ALU_OR: begin
                result = a | b;
                carry  = 1'b0;
            end

            ALU_XOR: begin
                result = a ^ b;
                carry  = 1'b0;
            end

            ALU_SHL: begin
                result = {a[6:0], 1'b0};
                carry  = a[7];
            end

            ALU_SHR: begin
                result = {1'b0, a[7:1]};
                carry  = a[0];
            end

            default: begin
                result = a;
                carry  = 1'b0;
            end
        endcase
    end

    assign zero     = (result == 8'h00);
    assign negative = result[7];
endmodule