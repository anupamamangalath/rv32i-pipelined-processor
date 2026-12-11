
`timescale 1ns/1ps

module tb_store_load;

    // =====================================================
    // 1. CLOCK, RESET AND DEBUG SIGNALS
    // =====================================================

    reg clk;
    reg reset;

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
    integer store_count;

    // Expected register writes:
    // 1. ADDI x1, x0, 100
    // 2. ADDI x2, x0, 42
    // 3. LW   x3, 0(x1)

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
    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end


    // =====================================================
    // 5. MAIN TEST SEQUENCE
    // =====================================================

    initial begin

        test_count = 0;
        errors = 0;
        store_count = 0;

        // Expected register destinations.
        expected_rd[0] = 5'd1;
        expected_rd[1] = 5'd2;
        expected_rd[2] = 5'd3;

        // Expected register values.
        expected_data[0] = 32'd100;
        expected_data[1] = 32'd42;
        expected_data[2] = 32'd42;

        // Apply reset.
        reset = 1'b1;

        // Hold reset for two clock cycles.
        repeat (2) @(posedge clk);

        // Deassert reset at the negative edge.
        @(negedge clk);
        reset = 1'b0;

        $display("--------------------------------------");
        $display("SW/LW INTEGRATION TEST");
        $display("--------------------------------------");

        // Wait for all three expected register writes.
        wait (test_count == 3);

        // Allow remaining pipeline activity to complete.
        repeat (6) @(posedge clk);
        #1;

        // -------------------------------------------------
        // Check that exactly one store occurred.
        // -------------------------------------------------

        if (store_count != 1) begin
            $display("FAIL: Expected 1 store, observed %0d",
                     store_count);
            errors = errors + 1;
        end
        else begin
            $display("PASS: Exactly one store detected");
        end

        // -------------------------------------------------
        // Check final data memory contents.
        // Byte address 100 corresponds to word index 25.
        // -------------------------------------------------

        if (DUT.MEM_STAGE.DMEM.mem[25] !== 32'd42) begin
            $display("FAIL: Memory[25] should contain 42");
            $display("Actual memory value = %0d",
                     DUT.MEM_STAGE.DMEM.mem[25]);
            errors = errors + 1;
        end
        else begin
            $display("PASS: Memory[25] = 42");
        end

        // -------------------------------------------------
        // Check final register values.
        // -------------------------------------------------

        if (DUT.ID_STAGE.REGFILE.regs[1] !== 32'd100) begin
            $display("FAIL: x1 should contain 100");
            errors = errors + 1;
        end
        else begin
            $display("PASS: x1 = 100");
        end

        if (DUT.ID_STAGE.REGFILE.regs[2] !== 32'd42) begin
            $display("FAIL: x2 should contain 42");
            errors = errors + 1;
        end
        else begin
            $display("PASS: x2 = 42");
        end

        if (DUT.ID_STAGE.REGFILE.regs[3] !== 32'd42) begin
            $display("FAIL: x3 should contain 42");
            errors = errors + 1;
        end
        else begin
            $display("PASS: x3 = 42 (loaded from memory)");
        end

        // -------------------------------------------------
        // Final result.
        // -------------------------------------------------

        $display("--------------------------------------");

        if (errors == 0) begin
            $display("ALL SW/LW TESTS PASSED!");
            $display("Register writes checked: %0d", test_count);
            $display("Store operations checked: %0d", store_count);
        end
        else begin
            $display("TEST FAILED: %0d errors", errors);
        end

        $display("--------------------------------------");

        $finish;
    end


    // =====================================================
    // 6. REGISTER WRITE MONITOR
    // =====================================================

    // Observe register writes at the negative clock edge.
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
                $display("FAIL: Unexpected extra register write");
                errors = errors + 1;
            end

            test_count = test_count + 1;
        end
    end


    // =====================================================
    // 7. STORE OPERATION MONITOR
    // =====================================================

    // Observe the memory-stage write operation.
    always @(posedge clk) begin

        if (!reset && DUT.mem_mem_write) begin

            store_count = store_count + 1;

            $display("--------------------------------------");
            $display("STORE DETECTED");
            $display("Address    = %0d", DUT.mem_execute_result);
            $display("Write data = %0d", DUT.mem_read_data2);
            $display("--------------------------------------");

            // Check the effective memory address.
            if (DUT.mem_execute_result !== 32'd100) begin
                $display("FAIL: Incorrect store address");
                errors = errors + 1;
            end

            // Check the data entering data memory.
            if (DUT.mem_read_data2 !== 32'd42) begin
                $display("FAIL: Incorrect store data");
                errors = errors + 1;
            end
        end
    end


    // =====================================================
    // 8. TIMEOUT PROTECTION
    // =====================================================

    // Prevent simulation from running indefinitely.
    initial begin
        #500;

        $fatal(1,
            "TIMEOUT: SW/LW test did not complete. Register writes = %0d",
            test_count);
    end

endmodule
