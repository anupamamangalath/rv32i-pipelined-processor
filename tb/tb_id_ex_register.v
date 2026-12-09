
`timescale 1ns/1ps

module tb_id_ex_register;

    reg clk;
    reg reset;

    reg [31:0] pc_in, read_data1_in, read_data2_in, immediate_in;
    reg [4:0] rd_in, rs1_in, rs2_in;
    reg [2:0] funct3_in;

    reg reg_write_in, alu_src_in;
    reg [3:0] alu_control_in;
    reg mem_read_in, mem_write_in, mem_to_reg_in;
    reg branch_in, jump_in;

    wire [31:0] pc_out, read_data1_out, read_data2_out, immediate_out;
    wire [4:0] rd_out, rs1_out, rs2_out;
    wire [2:0] funct3_out;

    wire reg_write_out, alu_src_out;
    wire [3:0] alu_control_out;
    wire mem_read_out, mem_write_out, mem_to_reg_out;
    wire branch_out, jump_out;

    wire [156:0] actual;
    assign actual = {
        pc_out, read_data1_out, read_data2_out, immediate_out,
        rd_out, rs1_out, rs2_out, funct3_out,
        reg_write_out, alu_src_out, alu_control_out,
        mem_read_out, mem_write_out, mem_to_reg_out,
        branch_out, jump_out
    };

    id_ex_register DUT (
        .clk(clk),
        .reset(reset),

        .pc_in(pc_in),
        .read_data1_in(read_data1_in),
        .read_data2_in(read_data2_in),
        .immediate_in(immediate_in),

        .rd_in(rd_in),
        .rs1_in(rs1_in),
        .rs2_in(rs2_in),
        .funct3_in(funct3_in),

        .reg_write_in(reg_write_in),
        .alu_src_in(alu_src_in),
        .alu_control_in(alu_control_in),
        .mem_read_in(mem_read_in),
        .mem_write_in(mem_write_in),
        .mem_to_reg_in(mem_to_reg_in),
        .branch_in(branch_in),
        .jump_in(jump_in),

        .pc_out(pc_out),
        .read_data1_out(read_data1_out),
        .read_data2_out(read_data2_out),
        .immediate_out(immediate_out),

        .rd_out(rd_out),
        .rs1_out(rs1_out),
        .rs2_out(rs2_out),
        .funct3_out(funct3_out),

        .reg_write_out(reg_write_out),
        .alu_src_out(alu_src_out),
        .alu_control_out(alu_control_out),
        .mem_read_out(mem_read_out),
        .mem_write_out(mem_write_out),
        .mem_to_reg_out(mem_to_reg_out),
        .branch_out(branch_out),
        .jump_out(jump_out)
    );

    // Clock: 10 ns period
    always #5 clk = ~clk;

    initial begin
        clk = 0;
        reset = 1;

        pc_in = 0;
        read_data1_in = 0;
        read_data2_in = 0;
        immediate_in = 0;
        rd_in = 0;
        rs1_in = 0;
        rs2_in = 0;
        funct3_in = 0;

        reg_write_in = 0;
        alu_src_in = 0;
        alu_control_in = 0;
        mem_read_in = 0;
        mem_write_in = 0;
        mem_to_reg_in = 0;
        branch_in = 0;
        jump_in = 0;

        // TEST 1: Reset
        @(posedge clk);
        #1;

        if (actual !== 157'b0)
            $fatal(1, "FAIL: Reset did not clear all outputs");

        $display("PASS: Reset test");

        // TEST 2: Capture input data at rising edge
        reset = 0;

        pc_in = 32'h00000004;
        read_data1_in = 32'h0000000A;
        read_data2_in = 32'h00000014;
        immediate_in = 32'h00000020;

        rd_in = 5'd5;
        rs1_in = 5'd2;
        rs2_in = 5'd3;
        funct3_in = 3'b000;

        reg_write_in = 1;
        alu_src_in = 0;
        alu_control_in = 4'b0010;
        mem_read_in = 0;
        mem_write_in = 0;
        mem_to_reg_in = 0;
        branch_in = 0;
        jump_in = 0;

        @(posedge clk);
        #1;

        if (actual !== {
            32'h00000004, 32'h0000000A,
            32'h00000014, 32'h00000020,
            5'd5, 5'd2, 5'd3, 3'b000,
            1'b1, 1'b0, 4'b0010,
            1'b0, 1'b0, 1'b0, 1'b0, 1'b0
        })
            $fatal(1, "FAIL: Input capture test");

        $display("PASS: Input capture test");

        // TEST 3: Change inputs between clock edges
        // Outputs must retain their previously captured values.
        #1;

        pc_in = 32'hAAAAAAAA;
        read_data1_in = 32'hBBBBBBBB;
        read_data2_in = 32'hCCCCCCCC;
        immediate_in = 32'hDDDDDDDD;
        rd_in = 5'd10;
        rs1_in = 5'd11;
        rs2_in = 5'd12;
        funct3_in = 3'b111;

        reg_write_in = 0;
        alu_src_in = 1;
        alu_control_in = 4'b1111;
        mem_read_in = 1;
        mem_write_in = 1;
        mem_to_reg_in = 1;
        branch_in = 1;
        jump_in = 1;

        #1;

        if (actual !== {
            32'h00000004, 32'h0000000A,
            32'h00000014, 32'h00000020,
            5'd5, 5'd2, 5'd3, 3'b000,
            1'b1, 1'b0, 4'b0010,
            1'b0, 1'b0, 1'b0, 1'b0, 1'b0
        })
            $fatal(1, "FAIL: Data retention test");

        $display("PASS: Data retention test");

        // TEST 4: Capture the new values at the next rising edge
        @(posedge clk);
        #1;

        if (actual !== {
            32'hAAAAAAAA, 32'hBBBBBBBB,
            32'hCCCCCCCC, 32'hDDDDDDDD,
            5'd10, 5'd11, 5'd12, 3'b111,
            1'b0, 1'b1, 4'b1111,
            1'b1, 1'b1, 1'b1, 1'b1, 1'b1
        })
            $fatal(1, "FAIL: Second capture test");

        $display("PASS: Second capture test");

        $display("ALL ID/EX REGISTER TESTS PASSED!");
        $finish;
    end

endmodule
