
`timescale 1ns/1ps

module tb_riscv_processor;

    // =====================================================
    // 1. CLOCK AND RESET
    // =====================================================

    reg clk;
    reg reset;

    // Debug outputs from the processor.
    wire [31:0] debug_pc;
    wire [31:0] debug_instruction;
    wire [31:0] debug_wb_data;
    wire [4:0]  debug_wb_rd;
    wire        debug_wb_we;


    // =====================================================
    // 2. TEST VARIABLES
    // =====================================================

    integer test_count;
    integer errors;
    integer flush_count;

    // Expected register writes:
    // 1. ADDI x1, x0, 5
    // 2. JAL  x5, TARGET  -> saves PC+4 = 8
    // 3. ADDI x4, x0, 30  -> target instruction

    reg [4:0] expected_rd [0:2];
    reg [31:0] expected_data [0:2];


    // =====================================================
    // 3. PROCESSOR INSTANTIATION
    // =====================================================

    riscv_processor DUT (
        .clk(clk),
        .reset(reset),
        .debug_pc(debug_pc),
        .debug_instruction(debug_instruction),
        .debug_wb_data(debug_wb_data),
        .debug_wb_rd(debug_wb_rd),
        .debug_wb_we(debug_wb_we)
    );


    // =====================================================
    // 4. CLOCK GENERATION
    // =====================================================

    // Clock period = 10 ns.
    // Positive edge occurs every 5 ns.
    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end


    // =====================================================
    // 5. MAIN TEST SEQUENCE
    // =====================================================

    initial begin

        // Initialize test variables.
        test_count = 0;
        errors = 0;
        flush_count = 0;

        // -------------------------------------------------
        // Expected register write destinations.
        // -------------------------------------------------

        expected_rd[0] = 5'd1;  // ADDI writes x1
        expected_rd[1] = 5'd5;  // JAL writes return address to x5
        expected_rd[2] = 5'd4;  // Target ADDI writes x4

        // -------------------------------------------------
        // Expected register write data.
        // -------------------------------------------------

        expected_data[0] = 32'd5;
        expected_data[1] = 32'd8;   // JAL PC + 4
        expected_data[2] = 32'd30;

        // -------------------------------------------------
        // Apply reset.
        // -------------------------------------------------

        reset = 1'b1;

        // Hold reset for two clock cycles.
        repeat (2) @(posedge clk);

        // Deassert reset on the negative edge.
        @(negedge clk);
        reset = 1'b0;

        $display("--------------------------------------");
        $display("JAL JUMP FLUSH INTEGRATION TEST");
        $display("--------------------------------------");

        // Wait until all three expected register writes occur.
        wait (test_count == 3);

        // Allow additional cycles to detect unexpected
        // register writes from wrong-path instructions.
        repeat (8) @(posedge clk);
        #1;

        // -------------------------------------------------
        // Check number of jump flushes.
        // -------------------------------------------------

        if (flush_count != 1) begin
            $display("FAIL: Expected exactly one flush, observed %0d",
                     flush_count);
            errors = errors + 1;
        end
        else begin
            $display("PASS: Exactly one jump flush detected");
        end


        // =================================================
        // 6. FINAL REGISTER VALUE CHECKS
        // =================================================

        // x1 should contain 5 from the initial ADDI.
        if (DUT.ID_STAGE.REGFILE.regs[1] !== 32'd5) begin
            $display("FAIL: x1 should contain 5");
            errors = errors + 1;
        end
        else begin
            $display("PASS: x1 = 5");
        end


        // x2 belongs to a wrong-path instruction.
        // It must remain unchanged.
        if (DUT.ID_STAGE.REGFILE.regs[2] !== 32'd0) begin
            $display("FAIL: Wrong-path instruction modified x2");
            errors = errors + 1;
        end
        else begin
            $display("PASS: x2 unchanged");
        end


        // x3 also belongs to a wrong-path instruction.
        // It must remain unchanged.
        if (DUT.ID_STAGE.REGFILE.regs[3] !== 32'd0) begin
            $display("FAIL: Wrong-path instruction modified x3");
            errors = errors + 1;
        end
        else begin
            $display("PASS: x3 unchanged");
        end


        // x4 should contain 30 from the jump target.
        if (DUT.ID_STAGE.REGFILE.regs[4] !== 32'd30) begin
            $display("FAIL: x4 should contain 30");
            errors = errors + 1;
        end
        else begin
            $display("PASS: x4 = 30");
        end


        // JAL at address 4 must save PC+4 = 8 in x5.
        if (DUT.ID_STAGE.REGFILE.regs[5] !== 32'd8) begin
            $display("FAIL: x5 should contain return address 8");
            errors = errors + 1;
        end
        else begin
            $display("PASS: x5 = 8 (JAL return address)");
        end


        // =================================================
        // 7. FINAL TEST RESULT
        // =================================================

        $display("--------------------------------------");

        if (errors == 0) begin
            $display("ALL JAL FLUSH TESTS PASSED!");
            $display("Register writes checked: %0d", test_count);
            $display("Jump flushes: %0d", flush_count);
        end
        else begin
            $display("TEST FAILED: %0d errors", errors);
        end

        $display("--------------------------------------");

        $finish;
    end


    // =====================================================
    // 8. REGISTER WRITE MONITOR
    // =====================================================

    // Observe register writes at the negative clock edge.
    // This checks the destination register and write data.
    always @(negedge clk) begin

        if (!reset && debug_wb_we) begin

            $display("WB: rd=x%0d, data=%0d",
                     debug_wb_rd, debug_wb_data);

            if (test_count < 3) begin

                if (debug_wb_rd === expected_rd[test_count] &&
                    debug_wb_data === expected_data[test_count]) begin

                    $display("PASS: Register write %0d",
                             test_count + 1);
                end
                else begin

                    $display("FAIL: Unexpected register write %0d",
                             test_count + 1);

                    $display("Expected x%0d = %0d",
                             expected_rd[test_count],
                             expected_data[test_count]);

                    $display("Got x%0d = %0d",
                             debug_wb_rd,
                             debug_wb_data);

                    errors = errors + 1;
                end
            end
            else begin

                // Any additional register write is unexpected.
                $display("FAIL: Unexpected extra register write");
                errors = errors + 1;
            end

            test_count = test_count + 1;
        end
    end


    // =====================================================
    // 9. JUMP FLUSH MONITOR
    // =====================================================

    // Detect a branch/jump redirect at the positive clock edge.
    always @(posedge clk) begin

        if (!reset && DUT.flush) begin

            flush_count = flush_count + 1;

            $display("--------------------------------------");
            $display("JUMP FLUSH DETECTED");

            $display("Jump instruction PC = 0x%08h",
                     DUT.ex_pc);

            $display("Jump target = 0x%08h",
                     DUT.branch_target);

            $display("--------------------------------------");

            // Wait for sequential logic to update after the edge.
            #1;

            // PC must redirect to address 16.
            if (DUT.if_pc !== 32'd16) begin

                $display("FAIL: PC did not redirect to address 16");
                errors = errors + 1;
            end
            else begin

                $display("PASS: PC redirected to address 16");
            end


            // IF/ID must discard the wrong-path instruction.
            if (DUT.if_id_instruction !== 32'd0) begin

                $display("FAIL: IF/ID was not flushed");
                errors = errors + 1;
            end
            else begin

                $display("PASS: IF/ID flushed correctly");
            end


            // ID/EX must receive a bubble.
            // All side-effecting control signals must be zero.
            if (DUT.ex_reg_write  !== 1'b0 ||
                DUT.ex_mem_read   !== 1'b0 ||
                DUT.ex_mem_write  !== 1'b0 ||
                DUT.ex_branch     !== 1'b0 ||
                DUT.ex_jump       !== 1'b0) begin

                $display("FAIL: ID/EX bubble was not inserted");
                errors = errors + 1;
            end
            else begin

                $display("PASS: ID/EX bubble inserted correctly");
            end

        end
    end


    // =====================================================
    // 10. TIMEOUT PROTECTION
    // =====================================================

    // Stop the simulation if the expected register writes
    // never occur. This prevents an infinite wait.
    initial begin

        #500;

        $display("TIMEOUT: JAL test did not complete.");

        $display("Register writes observed: %0d", test_count);
        $display("Jump flushes observed: %0d", flush_count);

        $finish;
    end

endmodule
