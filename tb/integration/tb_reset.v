
`timescale 1ns/1ps

module tb_reset;

    reg clk;
    reg reset;

    wire [31:0] debug_pc;
    wire [31:0] debug_instruction;
    wire [31:0] debug_wb_data;
    wire [4:0] debug_wb_rd;
    wire debug_wb_we;

    integer errors;
    integer write_count;
    integer writes_during_reset;

    reg [4:0] expected_rd [0:3];
    reg [31:0] expected_data [0:3];

    // Instantiate the complete processor.
    riscv_processor DUT (
        .clk(clk),
        .reset(reset),
        .debug_pc(debug_pc),
        .debug_instruction(debug_instruction),
        .debug_wb_data(debug_wb_data),
        .debug_wb_rd(debug_wb_rd),
        .debug_wb_we(debug_wb_we)
    );

    // Generate a 10 ns clock.
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    // Monitor register writebacks.
    always @(negedge clk) begin
        if (reset && debug_wb_we)
            writes_during_reset = writes_during_reset + 1;

        if (!reset && debug_wb_we) begin

            $display("WB: x%0d = %0d",
                     debug_wb_rd, debug_wb_data);

            if (write_count < 4) begin

                if (debug_wb_rd !== expected_rd[write_count] ||
                    debug_wb_data !== expected_data[write_count]) begin

                    $display("FAIL: Incorrect writeback %0d",
                             write_count + 1);

                    $display("Expected x%0d = %0d",
                             expected_rd[write_count],
                             expected_data[write_count]);

                    errors = errors + 1;
                end
                else begin
                    $display("PASS: Writeback %0d",
                             write_count + 1);
                end
            end
            else begin
                $display("FAIL: Unexpected extra writeback");
                errors = errors + 1;
            end

            write_count = write_count + 1;
        end
    end

    initial begin

        errors = 0;
        write_count = 0;
        writes_during_reset = 0;

        expected_rd[0] = 1;
        expected_rd[1] = 2;
        expected_rd[2] = 3;
        expected_rd[3] = 4;

        expected_data[0] = 11;
        expected_data[1] = 22;
        expected_data[2] = 33;
        expected_data[3] = 44;

        // -----------------------------------------
        // PHASE 1: Initial reset
        // -----------------------------------------

        reset = 1;

        repeat (2) @(posedge clk);
        #1;

        if (debug_pc !== 32'd0) begin
            $display("FAIL: Initial PC reset");
            errors = errors + 1;
        end
        else
            $display("PASS: Initial PC = 0");

        // Release reset.
        @(negedge clk);
        reset = 0;

        // -----------------------------------------
        // PHASE 2: Allow instructions into pipeline
        // -----------------------------------------

        // Two clock cycles after releasing reset:
        // The first instruction reaches ID/EX.
        repeat (2) @(posedge clk);

        @(negedge clk);
        reset = 1;

        $display("======================================");
        $display("RESET VERIFICATION TEST");
        $display("======================================");

        // -----------------------------------------
        // PHASE 3: Assert reset during execution
        // -----------------------------------------

        // Wait for the synchronous reset to take effect.
        @(posedge clk);
        #1;

        // Check PC.
        if (debug_pc !== 32'd0) begin
            $display("FAIL: PC not reset");
            errors = errors + 1;
        end
        else
            $display("PASS: PC reset to 0");

        // Check IF/ID pipeline register.
        if (DUT.IF_ID.pc_out !== 32'd0 ||
            DUT.IF_ID.instruction_out !== 32'd0) begin

            $display("FAIL: IF/ID not cleared");
            errors = errors + 1;
        end
        else
            $display("PASS: IF/ID cleared");

        // Check ID/EX control signals.
        if (DUT.ID_EX.reg_write_out !== 1'b0 ||
            DUT.ID_EX.mem_read_out !== 1'b0 ||
            DUT.ID_EX.mem_write_out !== 1'b0 ||
            DUT.ID_EX.branch_out !== 1'b0 ||
            DUT.ID_EX.jump_out !== 1'b0) begin

            $display("FAIL: ID/EX control signals not cleared");
            errors = errors + 1;
        end
        else
            $display("PASS: ID/EX control signals cleared");

        // Check EX/MEM control signals.
        if (DUT.EX_MEM.reg_write_out !== 1'b0 ||
            DUT.EX_MEM.mem_read_out !== 1'b0 ||
            DUT.EX_MEM.mem_write_out !== 1'b0 ||
            DUT.EX_MEM.mem_to_reg_out !== 1'b0 ||
            DUT.EX_MEM.jump_out !== 1'b0) begin

            $display("FAIL: EX/MEM control signals not cleared");
            errors = errors + 1;
        end
        else
            $display("PASS: EX/MEM control signals cleared");

        // Check MEM/WB control signals.
        if (DUT.MEM_WB.reg_write_out !== 1'b0 ||
            DUT.MEM_WB.mem_to_reg_out !== 1'b0 ||
            DUT.MEM_WB.jump_out !== 1'b0) begin

            $display("FAIL: MEM/WB control signals not cleared");
            errors = errors + 1;
        end
        else
            $display("PASS: MEM/WB control signals cleared");

        // Hold reset for another cycle.
        repeat (2) @(posedge clk);
        #1;

        // No register writes should occur during reset.
        if (writes_during_reset != 0) begin
            $display("FAIL: %0d writes during reset",
                     writes_during_reset);
            errors = errors + 1;
        end
        else
            $display("PASS: No register writes during reset");

        // -----------------------------------------
        // PHASE 4: Release reset and restart
        // -----------------------------------------

        @(negedge clk);
        reset = 0;

        $display("--------------------------------------");
        $display("RESET RELEASED: RESTARTING PROCESSOR");
        $display("--------------------------------------");

        // Allow all four instructions to complete.
        repeat (20) @(posedge clk);
        #1;

        // Check PC returned to normal execution.
        if (debug_pc == 32'd0) begin
            $display("FAIL: PC did not restart");
            errors = errors + 1;
        end
        else
            $display("PASS: PC resumed execution");

        // Check register values.
        if (DUT.ID_STAGE.REGFILE.regs[1] !== 32'd11) begin
            $display("FAIL: x1 expected 11");
            errors = errors + 1;
        end
        else
            $display("PASS: x1 = 11");

        if (DUT.ID_STAGE.REGFILE.regs[2] !== 32'd22) begin
            $display("FAIL: x2 expected 22");
            errors = errors + 1;
        end
        else
            $display("PASS: x2 = 22");

        if (DUT.ID_STAGE.REGFILE.regs[3] !== 32'd33) begin
            $display("FAIL: x3 expected 33");
            errors = errors + 1;
        end
        else
            $display("PASS: x3 = 33");

        if (DUT.ID_STAGE.REGFILE.regs[4] !== 32'd44) begin
            $display("FAIL: x4 expected 44");
            errors = errors + 1;
        end
        else
            $display("PASS: x4 = 44");

        // Exactly four instructions should write back.
        if (write_count != 4) begin
            $display("FAIL: Expected 4 writebacks, got %0d",
                     write_count);
            errors = errors + 1;
        end
        else
            $display("PASS: All 4 writebacks observed");

        $display("--------------------------------------");

        if (errors == 0)
            $display("ALL RESET TESTS PASSED!");
        else begin
            $display("TEST FAILED: %0d errors", errors);
            $fatal(1, "Reset test failed");
        end

        $display("======================================");
        $finish;
    end

endmodule
