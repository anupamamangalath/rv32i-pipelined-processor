
`timescale 1ns/1ps

module tb_load_store_dependency;

    reg clk;
    reg reset;

    wire [31:0] debug_pc;
    wire [31:0] debug_instruction;
    wire [31:0] debug_wb_data;
    wire [4:0]  debug_wb_rd;
    wire        debug_wb_we;

    integer test_count;
    integer errors;
    integer stall_count;
    integer store_count;
    integer forwarding_count;

    reg [4:0] expected_rd [0:2];
    reg [31:0] expected_data [0:2];

    // -----------------------------------------------------
    // PROCESSOR
    // -----------------------------------------------------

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
    // CLOCK
    // -----------------------------------------------------

    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end

    // -----------------------------------------------------
    // MAIN TEST
    // -----------------------------------------------------

    initial begin

        test_count = 0;
        errors = 0;
        stall_count = 0;
        store_count = 0;
        forwarding_count = 0;

        expected_rd[0] = 5'd1;
        expected_rd[1] = 5'd2;
        expected_rd[2] = 5'd3;

        expected_data[0] = 32'd100;
        expected_data[1] = 32'd42;
        expected_data[2] = 32'd42;

        reset = 1'b1;

        repeat (2) @(posedge clk);

        // Initialize memory location 100 with value 42.
        // Byte address 100 corresponds to word index 25.
        DUT.MEM_STAGE.DMEM.mem[25] = 32'd42;

        @(negedge clk);
        reset = 1'b0;

        $display("--------------------------------------");
        $display("LOAD-TO-STORE DEPENDENCY TEST");
        $display("--------------------------------------");

        // Wait for all three expected register writes.
        wait (test_count == 3);

        // Allow the remaining pipeline activity to complete.
        repeat (6) @(posedge clk);
        #1;

        // Check load-use stall.
        if (stall_count == 1) begin
            $display("PASS: Exactly one load-use stall");
        end
        else begin
            $display("FAIL: Expected 1 stall, got %0d",
                     stall_count);
            errors = errors + 1;
        end

        // Check MEM/WB forwarding to store data.
        if (forwarding_count == 1) begin
            $display("PASS: MEM/WB forwarding used for store data");
        end
        else begin
            $display("FAIL: Expected 1 MEM/WB forwarding event, got %0d",
                     forwarding_count);
            errors = errors + 1;
        end

        // Check exactly one store.
        if (store_count == 1) begin
            $display("PASS: Exactly one store detected");
        end
        else begin
            $display("FAIL: Expected 1 store, got %0d",
                     store_count);
            errors = errors + 1;
        end

        // Check memory location 26 (byte address 104).
        if (DUT.MEM_STAGE.DMEM.mem[26] !== 32'd42) begin
            $display("FAIL: Memory[26] should contain 42");
            $display("Actual value = %0d",
                     DUT.MEM_STAGE.DMEM.mem[26]);
            errors = errors + 1;
        end
        else begin
            $display("PASS: Memory[26] = 42");
        end

        // Check final register values.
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
            $display("PASS: x3 = 42 (loaded from stored data)");
        end

        $display("--------------------------------------");

        if (errors == 0) begin
            $display("ALL LOAD-TO-STORE TESTS PASSED!");
            $display("Register writes: %0d", test_count);
            $display("Stalls: %0d", stall_count);
            $display("Forwarding events: %0d", forwarding_count);
            $display("Stores: %0d", store_count);
        end
        else begin
            $display("TEST FAILED: %0d errors", errors);
        end

        $display("--------------------------------------");
        $finish;
    end

    // -----------------------------------------------------
    // REGISTER WRITE MONITOR
    // -----------------------------------------------------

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

    // -----------------------------------------------------
    // LOAD-USE STALL MONITOR
    // -----------------------------------------------------

    always @(posedge clk) begin

        if (!reset && DUT.stall) begin

            stall_count = stall_count + 1;

            $display("LOAD-USE STALL DETECTED");
            $display("EX rd = x%0d", DUT.ex_rd);
            $display("ID rs2 = x%0d", DUT.id_rs2);
        end
    end

    // -----------------------------------------------------
    // STORE-DATA FORWARDING MONITOR
    // -----------------------------------------------------

    always @(negedge clk) begin

        if (!reset && DUT.ex_mem_write &&
            DUT.forward_b == 2'b01) begin

            forwarding_count = forwarding_count + 1;

            $display("--------------------------------------");
            $display("MEM/WB TO STORE-DATA FORWARDING");
            $display("EX rs2       = x%0d", DUT.ex_rs2);
            $display("WB rd        = x%0d", DUT.wb_rd);
            $display("Forward B    = %b", DUT.forward_b);
            $display("Forwarded data = %0d", DUT.forwarded_rs2);
            $display("--------------------------------------");
        end
    end

    // -----------------------------------------------------
    // STORE MONITOR
    // -----------------------------------------------------

    always @(posedge clk) begin

        if (!reset && DUT.mem_mem_write) begin

            store_count = store_count + 1;

            $display("--------------------------------------");
            $display("STORE DETECTED");
            $display("Address    = %0d", DUT.mem_execute_result);
            $display("Write data = %0d", DUT.mem_read_data2);
            $display("--------------------------------------");

            if (DUT.mem_execute_result !== 32'd104) begin
                $display("FAIL: Incorrect store address");
                errors = errors + 1;
            end

            if (DUT.mem_read_data2 !== 32'd42) begin
                $display("FAIL: Incorrect store data");
                errors = errors + 1;
            end
        end
    end

    // -----------------------------------------------------
    // TIMEOUT
    // -----------------------------------------------------

    initial begin
        #500;
        $display("TIMEOUT: Test did not complete");
        $display("Register writes observed: %0d", test_count);
        $finish;
    end

endmodule
