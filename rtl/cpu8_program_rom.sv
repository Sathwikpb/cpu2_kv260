module cpu8_program_rom #(
    parameter string PROGRAM_FILE = "demo_cpu8.mem"
) (
    input  logic [7:0]  address,
    output logic [15:0] instruction
);
    logic [15:0] memory [0:255];
    integer index;

    initial begin
        for (index = 0; index < 256; index = index + 1) begin
            memory[index] = 16'h0000;
        end

        if (PROGRAM_FILE != "") begin
            $readmemh(PROGRAM_FILE, memory);
        end
    end

    assign instruction = memory[address];
endmodule