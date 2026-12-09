
`timescale 1ns/1ps

module tb_riscv_processor;

    reg clk;
    reg reset;

    // Debug signals from the processor.
    wire [31:0] debug_pc;
    wire [31:0] debug_instruction;
    wire [31:0] debug_wb_data;
    wire [4:0]  debug_wb_rd;
    wire        debug_wb_we;

    // Test counters.
    integer test_count;
    integer errors;
    integer flush_count;

    // Expected register writes:
    // ADDI x1, x0, 5
    // ADDI x4, x0, 30 (branch target)
    reg [4:0] expected_rd [0:1];
    reg [31:0] expected_data [0:1];

    // Instantiate the processor.
    riscv_processor DUT (
        .clk(clk),
        .reset(reset),
        .debug_pc(debug_pc),
        .debug_instruction(debug_instruction),
        .debug_wb_data(debug_wb_data),
        .debug_wb_rd(debug_wb_rd),
        .debug_wb_we(debug_wb_we)
    );

    // -----------------------------------------------------
    // Clock generation: 10 ns period
    // -----------------------------------------------------
    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end

    // -----------------------------------------------------
    // Main test sequence
    // -----------------------------------------------------
    initial begin
        test_count = 0;
        errors = 0;
        flush_count = 0;

        // Expected valid register writes.
        expected_rd[0] = 5'd1;
        expected_rd[1] = 5'd4;

        expected_data[0] = 32'd5;
        expected_data[1] = 32'd30;

        // Apply reset.
        reset = 1'b1;
        repeat (2) @(posedge clk);

        @(negedge clk);
        reset = 1'b0;

        $display("--------------------------------------");
        $display("BRANCH FLUSH INTEGRATION TEST");
        $display("--------------------------------------");

        // Wait until both expected writes are observed.
        wait (test_count == 2);

        // Allow additional cycles to detect any unexpected
        // wrong-path register writes.
        repeat (8) @(posedge clk);
        #1;

        // Exactly one taken branch is expected.
        if (flush_count != 1) begin
            $display("FAIL: Expected one flush, observed %0d",
                     flush_count);
            errors = errors + 1;
        end
        else begin
            $display("PASS: Exactly one branch flush detected");
        end

        // Final register values.
        if (DUT.ID_STAGE.REGFILE.regs[1] !== 32'd5) begin
            $display("FAIL: x1 has incorrect value");
            errors = errors + 1;
        end
        else begin
            $display("PASS: x1 = 5");
        end

        // Wrong-path instructions must never write these registers.
        if (DUT.ID_STAGE.REGFILE.regs[2] !== 32'd0) begin
            $display("FAIL: Wrong-path instruction modified x2");
            errors = errors + 1;
        end
        else begin
            $display("PASS: x2 unchanged");
        end

        if (DUT.ID_STAGE.REGFILE.regs[3] !== 32'd0) begin
            $display("FAIL: Wrong-path instruction modified x3");
            errors = errors + 1;
        end
        else begin
            $display("PASS: x3 unchanged");
        end

        if (DUT.ID_STAGE.REGFILE.regs[4] !== 32'd30) begin
            $display("FAIL: x4 has incorrect value");
            errors = errors + 1;
        end
        else begin
            $display("PASS: x4 = 30");
        end

        // Final result.
        $display("--------------------------------------");

        if (errors == 0) begin
            $display("ALL BRANCH FLUSH TESTS PASSED!");
            $display("Register writes checked: %0d", test_count);
            $display("Branch flushes: %0d", flush_count);
        end
        else begin
            $display("TEST FAILED: %0d errors", errors);
        end

        $display("--------------------------------------");
        $finish;
    end

    // -----------------------------------------------------
    // Monitor register writes at the negative clock edge.
    // This checks both the destination register and data.
    // -----------------------------------------------------
    always @(negedge clk) begin
        if (!reset && debug_wb_we) begin

            $display("WB: rd=x%0d, data=%0d",
                     debug_wb_rd, debug_wb_data);

            if (test_count < 2) begin

                if (debug_wb_rd === expected_rd[test_count] &&
                    debug_wb_data === expected_data[test_count]) begin

                    $display("PASS: Register write %0d",
                             test_count + 1);
                end
                else begin
                    $display("FAIL: Unexpected register write");
                    $display("Expected x%0d = %0d",
                             expected_rd[test_count],
                             expected_data[test_count]);
                    $display("Got x%0d = %0d",
                             debug_wb_rd, debug_wb_data);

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

    // -----------------------------------------------------
    // Monitor branch flush at the positive clock edge.
    // -----------------------------------------------------
    always @(posedge clk) begin

        if (!reset && DUT.flush) begin

            flush_count = flush_count + 1;

            $display("--------------------------------------");
            $display("BRANCH FLUSH DETECTED");
            $display("Branch instruction PC = 0x%08h",
                     DUT.ex_pc);
            $display("Branch target = 0x%08h",
                     DUT.branch_target);
            $display("Forward A = %b", DUT.forward_a);
            $display("Forward B = %b", DUT.forward_b);
            $display("--------------------------------------");

            // Wait for clocked registers to update.
            #1;

            // PC must redirect to the branch target.
            if (DUT.if_pc !== 32'd16) begin
                $display("FAIL: PC did not redirect to address 16");
                errors = errors + 1;
            end
            else begin
                $display("PASS: PC redirected to target address 16");
            end

            // IF/ID must be cleared by the flush.
            if (DUT.if_id_instruction !== 32'd0) begin
                $display("FAIL: IF/ID was not flushed");
                errors = errors + 1;
            end
            else begin
                $display("PASS: IF/ID flushed correctly");
            end

            // ID/EX side-effect controls must be cleared.
            if (DUT.ex_reg_write !== 1'b0 ||
                DUT.ex_mem_read  !== 1'b0 ||
                DUT.ex_mem_write !== 1'b0 ||
                DUT.ex_branch   !== 1'b0 ||
                DUT.ex_jump     !== 1'b0) begin

                $display("FAIL: ID/EX bubble not inserted");
                errors = errors + 1;
            end
            else begin
                $display("PASS: ID/EX bubble inserted");
            end
        end
    end

    // -----------------------------------------------------
    // Timeout protection.
    // Prevents the simulation from waiting forever.
    // -----------------------------------------------------
    initial begin
        #500;
        $display("TIMEOUT: Branch test did not complete.");
        $display("Register writes observed: %0d", test_count);
        $display("Flushes observed: %0d", flush_count);
        $finish;
    end

endmodule
