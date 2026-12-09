`timescale 1ns/1ps

module tb_ex_mem_register;

    reg clk;
    reg reset;

    reg [31:0] execute_result_in;
    reg [31:0] pc_plus4_in;
    reg [31:0] read_data2_in;
    reg [4:0] rd_in;

    reg reg_write_in;
    reg mem_read_in;
    reg mem_write_in;
    reg mem_to_reg_in;
    reg jump_in;

    wire [31:0] execute_result_out;
    wire [31:0] pc_plus4_out;
    wire [31:0] read_data2_out;
    wire [4:0] rd_out;

    wire reg_write_out;
    wire mem_read_out;
    wire mem_write_out;
    wire mem_to_reg_out;
    wire jump_out;

    ex_mem_register DUT (
        .clk(clk),
        .reset(reset),

        .execute_result_in(execute_result_in),
        .pc_plus4_in(pc_plus4_in),
        .read_data2_in(read_data2_in),
        .rd_in(rd_in),

        .reg_write_in(reg_write_in),
        .mem_read_in(mem_read_in),
        .mem_write_in(mem_write_in),
        .mem_to_reg_in(mem_to_reg_in),
        .jump_in(jump_in),

        .execute_result_out(execute_result_out),
        .pc_plus4_out(pc_plus4_out),
        .read_data2_out(read_data2_out),
        .rd_out(rd_out),

        .reg_write_out(reg_write_out),
        .mem_read_out(mem_read_out),
        .mem_write_out(mem_write_out),
        .mem_to_reg_out(mem_to_reg_out),
        .jump_out(jump_out)
    );

    // Clock generation: 10 ns period
    always #5 clk <= ~clk;

    initial begin

        clk = 0;
        reset = 1;

        execute_result_in = 0;
        pc_plus4_in = 0;
        read_data2_in = 0;
        rd_in = 0;

        reg_write_in = 0;
        mem_read_in = 0;
        mem_write_in = 0;
        mem_to_reg_in = 0;
        jump_in = 0;

        // TEST 1: Reset
        #10;

        if ({execute_result_out, pc_plus4_out, read_data2_out,
             rd_out, reg_write_out, mem_read_out, mem_write_out,
             mem_to_reg_out, jump_out} !== 106'b0)
            $fatal(1, "TEST 1 FAILED: Reset");

        $display("TEST 1 PASSED: Reset");

        reset = 0;

        // TEST 2: Capture inputs at rising edge
        execute_result_in = 32'h12345678;
        pc_plus4_in = 32'h00000104;
        read_data2_in = 32'hAABBCCDD;
        rd_in = 5'd10;

        reg_write_in = 1;
        mem_read_in = 1;
        mem_write_in = 0;
        mem_to_reg_in = 1;
        jump_in = 0;

        #10;

        if (execute_result_out !== 32'h12345678 ||
            pc_plus4_out !== 32'h00000104 ||
            read_data2_out !== 32'hAABBCCDD ||
            rd_out !== 5'd10 ||
            reg_write_out !== 1 ||
            mem_read_out !== 1 ||
            mem_write_out !== 0 ||
            mem_to_reg_out !== 1 ||
            jump_out !== 0)
            $fatal(1, "TEST 2 FAILED: Input capture");

        $display("TEST 2 PASSED: Input capture");

        // TEST 3: Change inputs between clock edges
        #1;

        execute_result_in = 32'hFFFFFFFF;
        pc_plus4_in = 32'hFFFFFFFF;
        read_data2_in = 32'hFFFFFFFF;
        rd_in = 5'd31;

        reg_write_in = 0;
        mem_read_in = 0;
        mem_write_in = 1;
        mem_to_reg_in = 0;
        jump_in = 1;

        #1;

        if (execute_result_out !== 32'h12345678 ||
            pc_plus4_out !== 32'h00000104 ||
            read_data2_out !== 32'hAABBCCDD ||
            rd_out !== 5'd10 ||
            reg_write_out !== 1 ||
            mem_read_out !== 1 ||
            mem_write_out !== 0 ||
            mem_to_reg_out !== 1 ||
            jump_out !== 0)
            $fatal(1, "TEST 3 FAILED: Outputs changed between clock edges");

        $display("TEST 3 PASSED: Outputs stable between clock edges");

        // TEST 4: Capture second set of inputs
        #8;

        if (execute_result_out !== 32'hFFFFFFFF ||
            pc_plus4_out !== 32'hFFFFFFFF ||
            read_data2_out !== 32'hFFFFFFFF ||
            rd_out !== 5'd31 ||
            reg_write_out !== 0 ||
            mem_read_out !== 0 ||
            mem_write_out !== 1 ||
            mem_to_reg_out !== 0 ||
            jump_out !== 1)
            $fatal(1, "TEST 4 FAILED: Second input capture");

        $display("TEST 4 PASSED: Second input capture");

        $display("ALL EX/MEM REGISTER TESTS PASSED");

        $finish;
    end

endmodule
