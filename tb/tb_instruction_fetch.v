
`timescale 1ns/1ps

module tb_instruction_fetch;

    reg clk;
    reg reset;

    wire [31:0] pc;
    wire [31:0] instruction;

    integer pass_count;

    // DUT
    instruction_fetch DUT (
        .clk(clk),
        .reset(reset),
        .pc(pc),
        .instruction(instruction)
    );

    // Clock generation: 10 ns period
    initial clk = 0;
    always #5 clk = ~clk;

    // Self-checking task
    task automatic check_outputs(
        input [31:0] expected_pc,
        input [31:0] expected_instruction
    );
    begin
        if ((pc !== expected_pc) ||
            (instruction !== expected_instruction)) begin

            $display("FAIL!");
            $display("Expected PC          = %h", expected_pc);
            $display("Actual PC            = %h", pc);
            $display("Expected Instruction = %h",
                     expected_instruction);
            $display("Actual Instruction   = %h",
                     instruction);

            $fatal(1, "Instruction Fetch test failed");

        end
        else begin
            $display("PASS: PC = %h | Instruction = %h",
                     pc, instruction);
            pass_count = pass_count + 1;
        end
    end
    endtask

    initial begin

        $dumpfile("instruction_fetch.vcd");
        $dumpvars(0, tb_instruction_fetch);

        pass_count = 0;
        reset = 1;

        // Apply reset for two clock cycles
        repeat(2) @(posedge clk);
        #1;

        // Check reset state and first instruction
        check_outputs(32'h00000000, 32'h00500093);

        // Deassert reset at negative edge
        @(negedge clk);
        reset = 0;

        // Check subsequent instruction fetches
        @(posedge clk);
        #1;
        check_outputs(32'h00000004, 32'h00A00113);

        @(posedge clk);
        #1;
        check_outputs(32'h00000008, 32'h002081B3);

        @(posedge clk);
        #1;
        check_outputs(32'h0000000C, 32'h40110233);

        // Final result
        $display("--------------------------------");
        $display("Tests passed: %0d/4", pass_count);
        $display("ALL TESTS PASSED!");
        $display("--------------------------------");

        $finish;
    end

endmodule
