module tb_forwarding_unit;

    reg [4:0] ex_rs1, ex_rs2;
    reg [4:0] mem_rd, wb_rd;

    reg mem_reg_write;
    reg mem_mem_read;
    reg wb_we;

    wire [1:0] forward_a, forward_b;

    forwarding_unit DUT (
        .ex_rs1(ex_rs1),
        .ex_rs2(ex_rs2),

        .mem_rd(mem_rd),
        .mem_reg_write(mem_reg_write),
        .mem_mem_read(mem_mem_read),

        .wb_rd(wb_rd),
        .wb_we(wb_we),

        .forward_a(forward_a),
        .forward_b(forward_b)
    );

    initial begin

        // Initialize inputs
        ex_rs1 = 0;
        ex_rs2 = 0;
        mem_rd = 0;
        wb_rd = 0;

        mem_reg_write = 0;
        mem_mem_read = 0;
        wb_we = 0;

        #10;

        // TEST 1: Case 2
        // Immediate ALU dependency: EX/MEM forwarding

        ex_rs1 = 5;
        mem_rd = 5;
        mem_reg_write = 1;
        mem_mem_read = 0;

        #10;

        if (forward_a == 2'b10)
            $display("TEST 1 PASSED: EX/MEM forwarding");
        else
            $display("TEST 1 FAILED: forward_a = %b", forward_a);


        // TEST 2: Case 3
        // One instruction gap: MEM/WB forwarding

        mem_rd = 3;
        ex_rs1 = 5;

        wb_rd = 5;
        wb_we = 1;

        #10;

        if (forward_a == 2'b01)
            $display("TEST 2 PASSED: MEM/WB forwarding");
        else
            $display("TEST 2 FAILED: forward_a = %b", forward_a);


        // TEST 3: Case 5
        // EX/MEM contains a load. Do not forward its address.

        mem_rd = 5;
        mem_reg_write = 1;
        mem_mem_read = 1;

        wb_rd = 0;
        wb_we = 0;

        #10;

        if (forward_a == 2'b00)
            $display("TEST 3 PASSED: No forwarding from EX/MEM load");
        else
            $display("TEST 3 FAILED: forward_a = %b", forward_a);


        // TEST 4: Case 19
        // Both stages write x5. EX/MEM must get priority.

        mem_rd = 5;
        mem_reg_write = 1;
        mem_mem_read = 0;

        wb_rd = 5;
        wb_we = 1;

        #10;

        if (forward_a == 2'b10)
            $display("TEST 4 PASSED: EX/MEM has priority");
        else
            $display("TEST 4 FAILED: forward_a = %b", forward_a);


        // TEST 5: Check forwarding for operand B

        ex_rs2 = 7;
        mem_rd = 7;
        mem_reg_write = 1;
        mem_mem_read = 0;

        #10;

        if (forward_b == 2'b10)
            $display("TEST 5 PASSED: Operand B forwarding");
        else
            $display("TEST 5 FAILED: forward_b = %b", forward_b);


        // TEST 6: Case 20
        // Never forward a value written to x0.

        ex_rs1 = 0;
        mem_rd = 0;
        wb_rd = 0;

        #10;

        if (forward_a == 2'b00)
            $display("TEST 6 PASSED: No forwarding for x0");
        else
            $display("TEST 6 FAILED: forward_a = %b", forward_a);


        $finish;

    end

endmodule