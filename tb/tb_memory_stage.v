`timescale 1ns/1ps

module tb_memory_stage;

    reg clk;

    reg [31:0] execute_result;
    reg [31:0] pc_plus4;
    reg [31:0] read_data2;
    reg [4:0] rd;

    reg reg_write;
    reg mem_read;
    reg mem_write;
    reg mem_to_reg;
    reg jump;

    wire [31:0] execute_result_out;
    wire [31:0] pc_plus4_out;
    wire [31:0] memory_data_out;
    wire [4:0] rd_out;

    wire reg_write_out;
    wire mem_to_reg_out;
    wire jump_out;

    memory_stage DUT (
        .clk(clk),
        .execute_result(execute_result),
        .pc_plus4(pc_plus4),
        .read_data2(read_data2),
        .rd(rd),
        .reg_write(reg_write),
        .mem_read(mem_read),
        .mem_write(mem_write),
        .mem_to_reg(mem_to_reg),
        .jump(jump),

        .execute_result_out(execute_result_out),
        .pc_plus4_out(pc_plus4_out),
        .memory_data_out(memory_data_out),
        .rd_out(rd_out),
        .reg_write_out(reg_write_out),
        .mem_to_reg_out(mem_to_reg_out),
        .jump_out(jump_out)
    );

    always #5 clk <= ~clk;

    initial begin

        clk = 0;

        execute_result = 0;
        pc_plus4 = 0;
        read_data2 = 0;
        rd = 0;

        reg_write = 0;
        mem_read = 0;
        mem_write = 0;
        mem_to_reg = 0;
        jump = 0;

        // TEST 1: SW - write data into memory location 2
        execute_result = 32'h00000008;
        read_data2 = 32'hAABBCCDD;
        mem_write = 1;

        #10;

        mem_write = 0;

        // TEST 2: LW - read the same location
        mem_read = 1;
        execute_result = 32'h00000008;
        rd = 5'd3;
        reg_write = 1;
        mem_to_reg = 1;

        #1;

        if (memory_data_out !== 32'hAABBCCDD)
            $fatal(1, "TEST 2 FAILED: LW");

        $display("TEST 2 PASSED: LW");

        // TEST 3: Pass-through ALU result
        execute_result = 32'h12345678;
        pc_plus4 = 32'h00000104;
        rd = 5'd10;
        mem_read = 0;
        mem_to_reg = 0;
        jump = 0;

        #1;

        if (execute_result_out !== 32'h12345678 ||
            pc_plus4_out !== 32'h00000104 ||
            rd_out !== 5'd10 ||
            reg_write_out !== 1)
            $fatal(1, "TEST 3 FAILED: Pass-through");

        $display("TEST 3 PASSED: Pass-through");

        // TEST 4: JAL return address
        pc_plus4 = 32'h00000204;
        rd = 5'd5;
        jump = 1;

        #1;

        if (pc_plus4_out !== 32'h00000204 ||
            rd_out !== 5'd5 ||
            jump_out !== 1)
            $fatal(1, "TEST 4 FAILED: JAL");

        $display("TEST 4 PASSED: JAL");

        $display("ALL MEMORY STAGE TESTS PASSED");

        $finish;
    end

endmodule
