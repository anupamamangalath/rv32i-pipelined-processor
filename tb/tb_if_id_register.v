
`timescale 1ns/1ps

module tb_if_id_register;

    reg clk;
    reg reset;

    reg [31:0] pc_in;
    reg [31:0] instruction_in;

    wire [31:0] pc_out;
    wire [31:0] instruction_out;

    integer pass_count;

    // Instantiate DUT
    if_id_register DUT (
        .clk(clk),
        .reset(reset),
        .pc_in(pc_in),
        .instruction_in(instruction_in),
        .pc_out(pc_out),
        .instruction_out(instruction_out)
    );

    // Clock generation: 10 ns period
    initial clk = 0;
    always #5 clk = ~clk;

    // Self-checking task
    task check_outputs(
        input [31:0] expected_pc,
        input [31:0] expected_instruction
    );
    begin
        if ((pc_out !== expected_pc) ||
            (instruction_out !== expected_instruction)) begin

            $display("FAIL!");
            $display("Expected PC          = %h", expected_pc);
            $display("Actual PC            = %h", pc_out);
            $display("Expected Instruction = %h", expected_instruction);
            $display("Actual Instruction   = %h", instruction_out);

            $fatal(1, "IF/ID register test failed");

        end
        else begin
            $display("PASS: PC = %h | Instruction = %h",
                     pc_out, instruction_out);
            pass_count = pass_count + 1;
        end
    end
    endtask

    initial begin

        $dumpfile("if_id_register.vcd");
        $dumpvars(0, tb_if_id_register);

        pass_count = 0;

        // Test 1: Reset
        reset = 1;
        pc_in = 0;
        instruction_in = 0;

        @(posedge clk);
        #1;
        check_outputs(32'h00000000, 32'h00000000);

        // Test 2: Capture first instruction
        @(negedge clk);
        reset = 0;
        pc_in = 32'h00000004;
        instruction_in = 32'h00A00113;

        @(posedge clk);
        #1;
        check_outputs(32'h00000004, 32'h00A00113);

        // Test 3: Change inputs without a clock edge
        // Outputs must retain their previous values
        #2;
        pc_in = 32'h00000008;
        instruction_in = 32'h002081B3;

        #1;
        check_outputs(32'h00000004, 32'h00A00113);

        // Test 4: Capture the new instruction at next clock edge
        @(posedge clk);
        #1;
        check_outputs(32'h00000008, 32'h002081B3);

        $display("--------------------------------");
        $display("Tests passed: %0d/4", pass_count);
        $display("ALL TESTS PASSED!");
        $display("--------------------------------");

        $finish;
    end

endmodule
