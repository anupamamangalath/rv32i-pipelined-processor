
`timescale 1ns/1ps

module tb_data_memory;

    reg clk;
    reg mem_read;
    reg mem_write;

    reg [31:0] address;
    reg [31:0] write_data;

    wire [31:0] read_data;

    // Instantiate the data memory under test.
    data_memory DUT (
        .clk(clk),
        .mem_read(mem_read),
        .mem_write(mem_write),
        .address(address),
        .write_data(write_data),
        .read_data(read_data)
    );

    // Generate a 10 ns clock period.
    always #5 clk <= ~clk;

    initial begin

        // Initialize testbench inputs.
        clk = 0;
        mem_read = 0;
        mem_write = 0;
        address = 0;
        write_data = 0;

        // ------------------------------------------------
        // TEST 1: Basic write and read.
        // ------------------------------------------------

        address = 32'h00000008;
        write_data = 32'hAABBCCDD;
        mem_write = 1;

        @(posedge clk);
        #1;

        mem_write = 0;
        mem_read = 1;
        #1;

        if (read_data !== 32'hAABBCCDD)
            $fatal(1, "TEST 1 FAILED: Basic write/read");

        $display("TEST 1 PASSED: Basic write/read");

        // ------------------------------------------------
        // TEST 2: Data retention when write is disabled.
        // ------------------------------------------------

        write_data = 32'hFFFFFFFF;
        mem_write = 0;

        #1;

        if (read_data !== 32'hAABBCCDD)
            $fatal(1, "TEST 2 FAILED: Data retention");

        $display("TEST 2 PASSED: Data retention");

        // ------------------------------------------------
        // TEST 3: Write to a second memory location.
        // ------------------------------------------------

        @(negedge clk);

        address = 32'h0000000C;
        write_data = 32'h12345678;
        mem_write = 1;
        mem_read = 0;

        @(posedge clk);
        #1;

        mem_write = 0;
        mem_read = 1;
        #1;

        if (read_data !== 32'h12345678)
            $fatal(1, "TEST 3 FAILED: Second location");

        $display("TEST 3 PASSED: Second location");

        // ------------------------------------------------
        // TEST 4: Verify independent memory locations.
        // ------------------------------------------------

        address = 32'h00000008;
        #1;

        if (read_data !== 32'hAABBCCDD)
            $fatal(1, "TEST 4 FAILED: Independent locations");

        $display("TEST 4 PASSED: Independent locations");

        // ------------------------------------------------
        // TEST 5: Disable memory read.
        // ------------------------------------------------

        mem_read = 0;
        #1;

        if (read_data !== 32'b0)
            $fatal(1, "TEST 5 FAILED: Read disable");

        $display("TEST 5 PASSED: Read disable");

        // ------------------------------------------------
        // TEST 6: Verify synchronous write timing.
        // First initialize address 16.
        // ------------------------------------------------

        @(negedge clk);

        address = 32'h00000010;
        write_data = 32'h00000000;
        mem_write = 1;

        @(posedge clk);
        #1;

        // Disable writing, then prepare the new value.
        mem_write = 0;
        write_data = 32'hDEADBEEF;

        // Enable writing between clock edges.
        #1;
        mem_write = 1;

        // Read should still return the old value.
        mem_read = 1;
        #1;

        if (read_data !== 32'h00000000)
            $fatal(1, "TEST 6 FAILED: Write occurred before clock edge");

        // Wait for the next rising edge.
        @(posedge clk);
        #1;

        mem_write = 0;

        if (read_data !== 32'hDEADBEEF)
            $fatal(1, "TEST 6 FAILED: Write not captured at clock edge");

        $display("TEST 6 PASSED: Synchronous write timing");

        // ------------------------------------------------
        // TEST 7: Verify byte-offset behavior.
        // Addresses 8, 9, 10 and 11 select word index 2.
        // ------------------------------------------------

        address = 32'h00000009;
        #1;

        if (read_data !== 32'hAABBCCDD)
            $fatal(1, "TEST 7 FAILED: Byte offset 1");

        address = 32'h0000000A;
        #1;

        if (read_data !== 32'hAABBCCDD)
            $fatal(1, "TEST 7 FAILED: Byte offset 2");

        address = 32'h0000000B;
        #1;

        if (read_data !== 32'hAABBCCDD)
            $fatal(1, "TEST 7 FAILED: Byte offset 3");

        $display("TEST 7 PASSED: Word indexing");

        // ------------------------------------------------
        // TEST 8: First memory location.
        // ------------------------------------------------

        @(negedge clk);

        address = 32'h00000000;
        write_data = 32'h11111111;
        mem_write = 1;

        @(posedge clk);
        #1;

        mem_write = 0;
        address = 32'h00000000;
        mem_read = 1;
        #1;

        if (read_data !== 32'h11111111)
            $fatal(1, "TEST 8 FAILED: First location");

        $display("TEST 8 PASSED: First location");

        // ------------------------------------------------
        // TEST 9: Last memory location.
        // 1020 / 4 = word index 255.
        // ------------------------------------------------

        @(negedge clk);

        address = 32'h000003FC;
        write_data = 32'h22222222;
        mem_write = 1;

        @(posedge clk);
        #1;

        mem_write = 0;
        #1;

        if (read_data !== 32'h22222222)
            $fatal(1, "TEST 9 FAILED: Last location");

        $display("TEST 9 PASSED: Last location");

        // ------------------------------------------------
        // TEST 10: Repeated writes to the same location.
        // ------------------------------------------------

        @(negedge clk);

        address = 32'h00000014;
        write_data = 32'hAAAAAAAA;
        mem_write = 1;

        @(posedge clk);
        #1;

        @(negedge clk);

        write_data = 32'hBBBBBBBB;

        @(posedge clk);
        #1;

        mem_write = 0;
        mem_read = 1;
        #1;

        if (read_data !== 32'hBBBBBBBB)
            $fatal(1, "TEST 10 FAILED: Repeated writes");

        $display("TEST 10 PASSED: Repeated writes");

        // ------------------------------------------------
        // TEST 11: Verify no write when mem_write is low.
        // ------------------------------------------------

        @(negedge clk);

        address = 32'h00000014;
        write_data = 32'hCCCCCCCC;
        mem_write = 0;

        @(posedge clk);
        #1;

        if (read_data !== 32'hBBBBBBBB)
            $fatal(1, "TEST 11 FAILED: Unexpected write");

        $display("TEST 11 PASSED: Write disabled");

        // ------------------------------------------------
        // Final result.
        // ------------------------------------------------

        $display("----------------------------------");
        $display("ALL 11 DATA MEMORY TESTS PASSED");
        $display("----------------------------------");

        $finish;

    end

endmodule
