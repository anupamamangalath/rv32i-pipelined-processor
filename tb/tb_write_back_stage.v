
`timescale 1ns/1ps

module tb_write_back_stage;

    reg [31:0] execute_result;
    reg [31:0] memory_data;
    reg [31:0] pc_plus4;
    reg mem_to_reg;
    reg jump;

    wire [31:0] write_back_data;

    write_back_stage DUT (.*);

    initial begin
        // TEST 1: ALU result
        execute_result = 32'h12345678;
        memory_data = 32'hAABBCCDD;
        pc_plus4 = 32'h00000104;
        mem_to_reg = 0;
        jump = 0;
        #1;

        if (write_back_data !== 32'h12345678)
            $fatal(1, "TEST 1 FAILED: ALU selection");

        $display("TEST 1 PASSED: ALU selection");

        // TEST 2: Memory data
        mem_to_reg = 1;
        #1;

        if (write_back_data !== 32'hAABBCCDD)
            $fatal(1, "TEST 2 FAILED: Memory selection");

        $display("TEST 2 PASSED: Memory selection");

        // TEST 3: JAL return address
        jump = 1;
        #1;

        if (write_back_data !== 32'h00000104)
            $fatal(1, "TEST 3 FAILED: JAL selection");

        $display("TEST 3 PASSED: JAL selection");

        // TEST 4: JAL priority over mem_to_reg
        mem_to_reg = 0;
        jump = 1;
        #1;

        if (write_back_data !== 32'h00000104)
            $fatal(1, "TEST 4 FAILED: JAL priority");

        $display("TEST 4 PASSED: JAL priority");

        $display("ALL WB STAGE TESTS PASSED");
        $finish;
    end

endmodule
