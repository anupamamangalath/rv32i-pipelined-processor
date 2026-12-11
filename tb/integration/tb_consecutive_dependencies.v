
`timescale 1ns/1ps

module tb_consecutive_dependencies;

    reg clk;
    reg reset;

    wire [31:0] debug_pc;
    wire [31:0] debug_instruction;
    wire [31:0] debug_wb_data;
    wire [4:0]  debug_wb_rd;
    wire        debug_wb_we;

    integer errors;
    integer write_count;
    integer forwarding_count;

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

    // Count register writebacks.
    always @(negedge clk) begin
        if (!reset && debug_wb_we) begin
            write_count = write_count + 1;
            $display("WB: x%0d = %0d",
                     debug_wb_rd, debug_wb_data);
        end
    end

    // Count forwarding events on both ALU operands.
    always @(posedge clk) begin
        if (!reset) begin
            if (DUT.forward_a != 2'b00)
                forwarding_count = forwarding_count + 1;

            if (DUT.forward_b != 2'b00)
                forwarding_count = forwarding_count + 1;
        end
    end

    initial begin
        errors = 0;
        write_count = 0;
        forwarding_count = 0;

        reset = 1;

        repeat (2) @(posedge clk);
        @(negedge clk);
        reset = 0;

        $display("======================================");
        $display("CONSECUTIVE DEPENDENCY TEST");
        $display("======================================");

        // Allow all five instructions to complete.
        repeat (25) @(posedge clk);
        #1;

        // Check final register values.
        if (DUT.ID_STAGE.REGFILE.regs[1] !== 32'd5) begin
            $display("FAIL: x1 expected 5");
            errors = errors + 1;
        end else
            $display("PASS: x1 = 5");

        if (DUT.ID_STAGE.REGFILE.regs[2] !== 32'd8) begin
            $display("FAIL: x2 expected 8, got %0d",
                     DUT.ID_STAGE.REGFILE.regs[2]);
            errors = errors + 1;
        end else
            $display("PASS: x2 = 8");

        if (DUT.ID_STAGE.REGFILE.regs[3] !== 32'd10) begin
            $display("FAIL: x3 expected 10, got %0d",
                     DUT.ID_STAGE.REGFILE.regs[3]);
            errors = errors + 1;
        end else
            $display("PASS: x3 = 10");

        if (DUT.ID_STAGE.REGFILE.regs[4] !== 32'd15) begin
            $display("FAIL: x4 expected 15, got %0d",
                     DUT.ID_STAGE.REGFILE.regs[4]);
            errors = errors + 1;
        end else
            $display("PASS: x4 = 15");

        if (DUT.ID_STAGE.REGFILE.regs[5] !== 32'd7) begin
            $display("FAIL: x5 expected 7, got %0d",
                     DUT.ID_STAGE.REGFILE.regs[5]);
            errors = errors + 1;
        end else
            $display("PASS: x5 = 7");

        // Five instructions should write five registers.
        if (write_count != 5) begin
            $display("FAIL: Expected 5 writebacks, got %0d",
                     write_count);
            errors = errors + 1;
        end else
            $display("PASS: All 5 writebacks observed");

        // At least one forwarding event must have occurred.
        if (forwarding_count == 0) begin
            $display("FAIL: No forwarding events observed");
            errors = errors + 1;
        end else begin
            $display("PASS: Forwarding events observed = %0d",
                     forwarding_count);
        end

        $display("--------------------------------------");

        if (errors == 0)
            $display("ALL CONSECUTIVE DEPENDENCY TESTS PASSED!");
        else begin
            $display("TEST FAILED: %0d errors", errors);
            $fatal(1, "Consecutive dependency test failed");
        end

        $display("======================================");
        $finish;
    end

endmodule
