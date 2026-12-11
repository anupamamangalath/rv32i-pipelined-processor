
`timescale 1ns/1ps

module tb_forwarding_unit;

    // =====================================================
    // 1. INPUT AND OUTPUT SIGNALS
    // =====================================================

    reg [4:0] ex_rs1, ex_rs2;
    reg [4:0] mem_rd, wb_rd;

    reg mem_reg_write;
    reg mem_mem_read;
    reg wb_we;

    wire [1:0] forward_a, forward_b;

    integer errors;

    // =====================================================
    // 2. DUT INSTANTIATION
    // =====================================================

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

    // =====================================================
    // 3. TEST SEQUENCE
    // =====================================================

    initial begin

        errors = 0;

        // Initialize all inputs.
        ex_rs1 = 0;
        ex_rs2 = 0;
        mem_rd = 0;
        wb_rd = 0;

        mem_reg_write = 0;
        mem_mem_read = 0;
        wb_we = 0;

        #10;

        // -------------------------------------------------
        // TEST 1: EX/MEM forwarding for operand A
        // -------------------------------------------------

        ex_rs1 = 5;
        mem_rd = 5;
        mem_reg_write = 1;
        mem_mem_read = 0;

        #10;

        if (forward_a === 2'b10)
            $display("TEST 1 PASSED: EX/MEM forwarding for A");
        else begin
            $display("TEST 1 FAILED: forward_a = %b", forward_a);
            errors = errors + 1;
        end

        // -------------------------------------------------
        // TEST 2: MEM/WB forwarding for operand A
        // -------------------------------------------------

        mem_rd = 3;
        ex_rs1 = 5;

        wb_rd = 5;
        wb_we = 1;

        #10;

        if (forward_a === 2'b01)
            $display("TEST 2 PASSED: MEM/WB forwarding for A");
        else begin
            $display("TEST 2 FAILED: forward_a = %b", forward_a);
            errors = errors + 1;
        end

        // -------------------------------------------------
        // TEST 3: Do not forward EX/MEM load address
        // -------------------------------------------------

        mem_rd = 5;
        mem_reg_write = 1;
        mem_mem_read = 1;

        wb_rd = 0;
        wb_we = 0;

        #10;

        if (forward_a === 2'b00)
            $display("TEST 3 PASSED: No forwarding from EX/MEM load");
        else begin
            $display("TEST 3 FAILED: forward_a = %b", forward_a);
            errors = errors + 1;
        end

        // -------------------------------------------------
        // TEST 4: EX/MEM priority over MEM/WB for A
        // -------------------------------------------------

        mem_rd = 5;
        mem_reg_write = 1;
        mem_mem_read = 0;

        wb_rd = 5;
        wb_we = 1;

        #10;

        if (forward_a === 2'b10)
            $display("TEST 4 PASSED: EX/MEM priority for A");
        else begin
            $display("TEST 4 FAILED: forward_a = %b", forward_a);
            errors = errors + 1;
        end

        // -------------------------------------------------
        // TEST 5: EX/MEM forwarding for operand B
        // -------------------------------------------------

        ex_rs2 = 7;
        mem_rd = 7;
        mem_reg_write = 1;
        mem_mem_read = 0;

        #10;

        if (forward_b === 2'b10)
            $display("TEST 5 PASSED: EX/MEM forwarding for B");
        else begin
            $display("TEST 5 FAILED: forward_b = %b", forward_b);
            errors = errors + 1;
        end

        // -------------------------------------------------
        // TEST 6: Never forward register x0
        // -------------------------------------------------

        ex_rs1 = 0;
        mem_rd = 0;
        wb_rd = 0;

        #10;

        if (forward_a === 2'b00)
            $display("TEST 6 PASSED: No forwarding for x0");
        else begin
            $display("TEST 6 FAILED: forward_a = %b", forward_a);
            errors = errors + 1;
        end

        // -------------------------------------------------
        // TEST 7: EX/MEM priority over MEM/WB for B
        // -------------------------------------------------

        ex_rs2 = 7;
        mem_rd = 7;
        mem_reg_write = 1;
        mem_mem_read = 0;

        wb_rd = 7;
        wb_we = 1;

        #10;

        if (forward_b === 2'b10)
            $display("TEST 7 PASSED: EX/MEM priority for B");
        else begin
            $display("TEST 7 FAILED: forward_b = %b", forward_b);
            errors = errors + 1;
        end

        // =================================================
        // 4. FINAL RESULT
        // =================================================

        $display("--------------------------------------");

        if (errors == 0) begin
            $display("ALL 7 FORWARDING TESTS PASSED!");
        end
        else begin
            $display("FORWARDING TESTS FAILED: %0d errors", errors);
            $fatal(1, "Forwarding unit verification failed");
        end

        $display("--------------------------------------");

        $finish;

    end

endmodule
