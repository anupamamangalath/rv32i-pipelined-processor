
`timescale 1ns/1ps

module tb_mem_wb_register;

    reg clk, reset;

    reg [31:0] execute_result_in;
    reg [31:0] pc_plus4_in;
    reg [31:0] memory_data_in;
    reg [4:0] rd_in;

    reg reg_write_in, mem_to_reg_in, jump_in;

    wire [31:0] execute_result_out;
    wire [31:0] pc_plus4_out;
    wire [31:0] memory_data_out;
    wire [4:0] rd_out;

    wire reg_write_out, mem_to_reg_out, jump_out;

    mem_wb_register DUT (.*);

    always #5 clk <= ~clk;

    initial begin
        clk = 0;
        reset = 1;

        execute_result_in = 0;
        pc_plus4_in = 0;
        memory_data_in = 0;
        rd_in = 0;
        reg_write_in = 0;
        mem_to_reg_in = 0;
        jump_in = 0;

        // TEST 1: Reset
        #10;
        if (execute_result_out !== 0 ||
            pc_plus4_out !== 0 ||
            memory_data_out !== 0 ||
            rd_out !== 0 ||
            reg_write_out !== 0 ||
            mem_to_reg_out !== 0 ||
            jump_out !== 0)
            $fatal(1, "TEST 1 FAILED: Reset");

        $display("TEST 1 PASSED: Reset");

        // TEST 2: Capture all inputs
        reset = 0;
        execute_result_in = 32'h12345678;
        pc_plus4_in = 32'h00000104;
        memory_data_in = 32'hAABBCCDD;
        rd_in = 5'd10;
        reg_write_in = 1;
        mem_to_reg_in = 1;
        jump_in = 0;

        @(posedge clk);
        #1;

        if (execute_result_out !== 32'h12345678 ||
            pc_plus4_out !== 32'h00000104 ||
            memory_data_out !== 32'hAABBCCDD ||
            rd_out !== 5'd10 ||
            reg_write_out !== 1 ||
            mem_to_reg_out !== 1 ||
            jump_out !== 0)
            $fatal(1, "TEST 2 FAILED: Input capture");

        $display("TEST 2 PASSED: Input capture");

        // TEST 3: Outputs must remain stable between clock edges
        execute_result_in = 32'hFFFFFFFF;
        memory_data_in = 32'hFFFFFFFF;
        rd_in = 5'd20;

        #2;

        if (execute_result_out !== 32'h12345678 ||
            memory_data_out !== 32'hAABBCCDD ||
            rd_out !== 5'd10)
            $fatal(1, "TEST 3 FAILED: Stability");

        $display("TEST 3 PASSED: Stability");

        // TEST 4: Capture JAL-related data
        @(negedge clk);
        pc_plus4_in = 32'h00000204;
        rd_in = 5'd5;
        reg_write_in = 1;
        mem_to_reg_in = 0;
        jump_in = 1;

        @(posedge clk);
        #1;

        if (pc_plus4_out !== 32'h00000204 ||
            rd_out !== 5'd5 ||
            reg_write_out !== 1 ||
            jump_out !== 1)
            $fatal(1, "TEST 4 FAILED: JAL capture");

        $display("TEST 4 PASSED: JAL capture");

        $display("ALL MEM/WB REGISTER TESTS PASSED");
        $finish;
    end

endmodule
