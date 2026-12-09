`timescale 1ns/1ps

module tb_load_use_stall;

    // =====================================================
    // 1. CLOCK AND RESET
    // =====================================================

    reg clk;
    reg reset;

    // Debug signals exposed by the processor.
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
    integer stall_count;

    // Expected register writes:
    // ADDI x1,x0,100
    // ADDI x2,x0,7
    // LW   x5,0(x1)
    // ADD  x6,x5,x2

    reg [4:0] expected_rd [0:3];
    reg [31:0] expected_data [0:3];

    // Save the PC and IF/ID contents when a stall occurs.
    reg [31:0] held_pc;
    reg [31:0] held_if_id_pc;
    reg [31:0] held_instruction;

    reg stall_was_seen;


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

        // Initialize test variables.
        test_count = 0;
        errors = 0;
        stall_count = 0;
        stall_was_seen = 1'b0;

        // Expected destination registers.
        expected_rd[0] = 5'd1;
        expected_rd[1] = 5'd2;
        expected_rd[2] = 5'd5;
        expected_rd[3] = 5'd6;

        // Expected data written into those registers.
        expected_data[0] = 32'd100;
        expected_data[1] = 32'd7;
        expected_data[2] = 32'd42;
        expected_data[3] = 32'd49;

        // Apply reset.
        reset = 1'b1;

        // Hold reset for two clock cycles.
        repeat (2) @(posedge clk);

        // Initialize data memory:
        // Byte address 100 corresponds to word index 25.
        DUT.MEM_STAGE.DMEM.mem[25] = 32'd42;

        // Deassert reset on the negative edge.
        @(negedge clk);
        reset = 1'b0;

        $display("--------------------------------------");
        $display("LW -> ADD LOAD-USE HAZARD TEST");
        $display("--------------------------------------");

        // Wait until all four expected register writes occur.
        wait (test_count == 4);
        #10;

        // Exactly one stall should occur for this dependency.
        if (stall_count != 1) begin
            $display("FAIL: Expected exactly 1 stall, observed %0d",
                     stall_count);
            errors = errors + 1;
        end
        else begin
            $display("PASS: Exactly one load-use stall detected");
        end

        // Verify the final dependent ADD result.
        if (DUT.ID_STAGE.REGFILE.regs[6] !== 32'd49) begin
            $display("FAIL: x6 should contain 49");
            errors = errors + 1;
        end
        else begin
            $display("PASS: x6 = 49");
        end

        // Report the overall test result.
        $display("--------------------------------------");

        if (errors == 0) begin
            $display("ALL LOAD-USE TESTS PASSED!");
            $display("Register writes checked: %0d", test_count);
            $display("Stall cycles: %0d", stall_count);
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

    // Check each register write at the negative clock edge.
    always @(negedge clk) begin

        if (!reset && debug_wb_we) begin

            $display("WB: rd=x%0d, data=%0d",
                     debug_wb_rd, debug_wb_data);

            if (test_count < 4) begin

                if (debug_wb_rd === expected_rd[test_count] &&
                    debug_wb_data === expected_data[test_count]) begin

                    $display("PASS: Register write %0d",
                             test_count + 1);
                end
                else begin

                    $display("FAIL: Register write %0d",
                             test_count + 1);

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


    // =====================================================
    // 7. LOAD-USE STALL MONITOR
    // =====================================================

    // Detect the cycle in which the load-use hazard stalls the pipeline.
    always @(posedge clk) begin

        if (!reset && DUT.stall) begin

            stall_count = stall_count + 1;
            stall_was_seen = 1'b1;

            // Capture the PC and IF/ID contents before the
            // active clock edge updates pipeline registers.
            held_pc = DUT.if_pc;
            held_if_id_pc = DUT.if_id_pc;
            held_instruction = DUT.if_id_instruction;

            $display("--------------------------------------");
            $display("LOAD-USE STALL DETECTED");
            $display("EX rd = x%0d", DUT.ex_rd);
            $display("ID rs1 = x%0d", DUT.id_rs1);
            $display("ID rs2 = x%0d", DUT.id_rs2);
            $display("PC = 0x%08h", DUT.if_pc);
            $display("IF/ID instruction = 0x%08h",
                     DUT.if_id_instruction);
            $display("--------------------------------------");

            // Allow nonblocking assignments to complete.
            #1;

            // The ID/EX control signals must be cleared,
            // making the inserted pipeline bubble harmless.
            if (DUT.ex_reg_write !== 1'b0 ||
                DUT.ex_mem_read !== 1'b0 ||
                DUT.ex_mem_write !== 1'b0 ||
                DUT.ex_branch !== 1'b0 ||
                DUT.ex_jump !== 1'b0) begin

                $display("FAIL: ID/EX bubble was not inserted");
                errors = errors + 1;
            end
            else begin
                $display("PASS: ID/EX bubble inserted correctly");
            end
        end
    end


    // =====================================================
    // 8. PC AND IF/ID HOLD CHECK
    // =====================================================

    // At the negative edge, verify that the PC and IF/ID
    // registers retained their values across the stall edge.
    always @(negedge clk) begin

        if (!reset && stall_was_seen) begin

            // The fetch PC must not advance during the stall.
            if (DUT.if_pc !== held_pc) begin
                $display("FAIL: PC changed during load-use stall");
                $display("Expected PC = 0x%08h, got 0x%08h",
                         held_pc, DUT.if_pc);
                errors = errors + 1;
            end
            else begin
                $display("PASS: PC held its value during stall");
            end

            // IF/ID must retain the same instruction and PC.
            if (DUT.if_id_pc !== held_if_id_pc ||
                DUT.if_id_instruction !== held_instruction) begin

                $display("FAIL: IF/ID did not hold its instruction");
                errors = errors + 1;
            end
            else begin
                $display("PASS: IF/ID held its instruction");
            end

            stall_was_seen = 1'b0;
        end
    end


    // =====================================================
    // 9. TIMEOUT PROTECTION
    // =====================================================

    // Prevent the simulation from running indefinitely.
    initial begin
        #500;
        $display("TIMEOUT: Test did not complete.");
        $display("Register writes observed: %0d", test_count);
        $finish;
    end

endmodule
