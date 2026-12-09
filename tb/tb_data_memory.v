`timescale 1ns/1ps

module tb_data_memory;

    reg clk;
    reg mem_read;
    reg mem_write;

    reg [31:0] address;
    reg [31:0] write_data;

    wire [31:0] read_data;

    data_memory DUT (
        .clk(clk),
        .mem_read(mem_read),
        .mem_write(mem_write),
        .address(address),
        .write_data(write_data),
        .read_data(read_data)
    );

    // 10 ns clock period
    always #5 clk <= ~clk;

    initial begin

        clk = 0;
        mem_read = 0;
        mem_write = 0;
        address = 0;
        write_data = 0;

        // TEST 1: Write data into memory location 2
        address = 32'h00000008;
        write_data = 32'hAABBCCDD;
        mem_write = 1;

        #10;

        mem_write = 0;
        mem_read = 1;

        #1;

        if (read_data !== 32'hAABBCCDD)
            $fatal(1, "TEST 1 FAILED: Write and read");

        $display("TEST 1 PASSED: Write and read");

        // TEST 2: Check that memory retains old data
        // when mem_write = 0
        mem_write = 0;
        write_data = 32'hFFFFFFFF;

        #10;

        if (read_data !== 32'hAABBCCDD)
            $fatal(1, "TEST 2 FAILED: Data retention");

        $display("TEST 2 PASSED: Data retention");

        // TEST 3: Write another memory location
        address = 32'h0000000C;
        write_data = 32'h12345678;
        mem_write = 1;
        mem_read = 0;

        #10;

        mem_write = 0;
        mem_read = 1;

        #1;

        if (read_data !== 32'h12345678)
            $fatal(1, "TEST 3 FAILED: Second location");

        $display("TEST 3 PASSED: Second memory location");

        // TEST 4: Read from first location again
        address = 32'h00000008;

        #1;

        if (read_data !== 32'hAABBCCDD)
            $fatal(1, "TEST 4 FAILED: Independent locations");

        $display("TEST 4 PASSED: Independent memory locations");

        // TEST 5: Disable memory read
        mem_read = 0;

        #1;

        if (read_data !== 32'b0)
            $fatal(1, "TEST 5 FAILED: Read disable");

        $display("TEST 5 PASSED: Read disable");

        $display("ALL DATA MEMORY TESTS PASSED");

        $finish;
    end

endmodule
