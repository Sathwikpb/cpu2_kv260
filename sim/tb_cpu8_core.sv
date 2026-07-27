`timescale 1ns/1ps

module tb_cpu8_core;
    logic clk;
    logic reset;
    logic enable;
    logic [7:0] input_port;
    logic [7:0] output_port;
    logic halted;
    logic flag_zero;
    logic flag_carry;
    logic flag_negative;
    logic [7:0] debug_pc;
    logic [7:0] debug_accumulator;
    logic [15:0] debug_instruction;
    logic [1:0] debug_state;
    logic [7:0] debug_ram_data;
    logic [7:0] debug_alu_result;

    cpu8_core #(
        .PROGRAM_FILE("demo_cpu8.mem")
    ) dut (
        .clk               (clk),
        .reset             (reset),
        .enable            (enable),
        .input_port        (input_port),
        .output_port       (output_port),
        .halted            (halted),
        .flag_zero         (flag_zero),
        .flag_carry        (flag_carry),
        .flag_negative     (flag_negative),
        .debug_pc          (debug_pc),
        .debug_accumulator (debug_accumulator),
        .debug_instruction (debug_instruction),
        .debug_state       (debug_state),
        .debug_ram_data    (debug_ram_data),
        .debug_alu_result  (debug_alu_result)
    );

    initial clk = 1'b0;
    always #5 clk = ~clk;

    initial begin
        reset      = 1'b1;
        enable     = 1'b0;
        input_port = 8'hA5;

        repeat (3) @(posedge clk);
        reset  = 1'b0;
        enable = 1'b1;

        wait (halted == 1'b1);
        @(posedge clk);

        assert (output_port == 8'h37)
            else $fatal(1, "CPU8 FAIL: expected output 0x37 (55), got 0x%02h", output_port);

        assert (debug_accumulator == 8'h37)
            else $fatal(1, "CPU8 FAIL: expected accumulator 0x37, got 0x%02h", debug_accumulator);

        assert (dut.u_data_ram.memory[8'hF0] == 8'h37)
            else $fatal(1, "CPU8 FAIL: expected RAM[0xF0] = 0x37, got 0x%02h", dut.u_data_ram.memory[8'hF0]);

        assert (dut.u_data_ram.memory[8'hF1] == 8'h00)
            else $fatal(1, "CPU8 FAIL: expected RAM[0xF1] = 0x00, got 0x%02h", dut.u_data_ram.memory[8'hF1]);

        $display("CPU8 PASS: sum(1..10) = %0d (0x%02h)", output_port, output_port);
        $finish;
    end

    initial begin
        #20000;
        $fatal(1, "CPU8 TIMEOUT");
    end
endmodule