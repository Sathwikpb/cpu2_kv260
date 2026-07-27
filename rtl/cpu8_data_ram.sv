module cpu8_data_ram (
    input  logic       clk,
    input  logic       write_enable,
    input  logic [7:0] address,
    input  logic [7:0] write_data,
    output logic [7:0] read_data
);
    logic [7:0] memory [0:255];
    integer index;

    initial begin
        for (index = 0; index < 256; index = index + 1) begin
            memory[index] = 8'h00;
        end
    end

    always_ff @(posedge clk) begin
        if (write_enable) begin
            memory[address] <= write_data;
        end
    end

    assign read_data = memory[address];
endmodule