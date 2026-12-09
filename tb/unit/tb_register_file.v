
`timescale 1ns/1ps

module tb_register_file;

    reg clk;
    reg we;

    reg [4:0] rs1;
    reg [4:0] rs2;
    reg [4:0] rd;

    reg [31:0] write_data;

    wire [31:0] read_data1;
    wire [31:0] read_data2;

    // Instantiate the register file
    register_file uut (
        .clk(clk),
        .we(we),
        .rs1(rs1),
        .rs2(rs2),
        .rd(rd),
        .write_data(write_data),
        .read_data1(read_data1),
        .read_data2(read_data2)
    );

    // Generate clock: 10 ns period
    always #5 clk = ~clk;

    initial begin

        // Enable waveform dumping
        $dumpfile("dump.vcd");
        $dumpvars(0, tb_register_file);

        // Initialize inputs
        clk = 0;
        we = 0;
        rs1 = 0;
        rs2 = 0;
        rd = 0;
        write_data = 0;

        // TEST 1: Write 25 into x1
        @(negedge clk);
        we = 1;
        rd = 1;
        write_data = 32'd25;

        @(posedge clk);
        #1;
        we = 0;

        rs1 = 1;
        #1;

        if (read_data1 == 32'd25)
            $display("TEST 1 PASSED: x1 = 25");
        else
            $fatal(1, "TEST 1 FAILED");

        // TEST 2: Write 40 into x2
        @(negedge clk);
        we = 1;
        rd = 2;
        write_data = 32'd40;

        @(posedge clk);
        #1;
        we = 0;

        // Read x1 and x2 simultaneously
        rs1 = 1;
        rs2 = 2;
        #1;

        if (read_data1 == 32'd25 &&
            read_data2 == 32'd40)
            $display("TEST 2 PASSED: Simultaneous reads");
        else
            $fatal(1, "TEST 2 FAILED");

        // TEST 3: Attempt to write into x0
        @(negedge clk);
        we = 1;
        rd = 0;
        write_data = 32'd100;

        @(posedge clk);
        #1;
        we = 0;

        rs1 = 0;
        #1;

        if (read_data1 == 32'd0)
            $display("TEST 3 PASSED: x0 remains zero");
        else
            $fatal(1, "TEST 3 FAILED");

        $display("--------------------------------");
        $display("ALL REGISTER FILE TESTS PASSED!");
        $display("--------------------------------");

        $finish;

    end

endmodule
