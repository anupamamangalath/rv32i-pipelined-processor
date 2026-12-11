
`timescale 1ns/1ps

module tb_branch_not_taken;

    reg clk;
    reg reset;

    wire [31:0] debug_pc;
    wire [31:0] debug_instruction;
    wire [31:0] debug_wb_data;
    wire [4:0] debug_wb_rd;
    wire debug_wb_we;

    integer errors;
    integer write_count;
    integer branch_count;
    integer taken_count;

    riscv_processor DUT (
        .clk(clk),
        .reset(reset),
        .debug_pc(debug_pc),
        .debug_instruction(debug_instruction),
        .debug_wb_data(debug_wb_data),
        .debug_wb_rd(debug_wb_rd),
        .debug_wb_we(debug_wb_we)
    );

    // Generate clock.
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    // Monitor writebacks.
    always @(negedge clk) begin
        if (!reset && debug_wb_we) begin
            write_count = write_count + 1;
            $display("WB: x%0d = %0d",
                     debug_wb_rd, debug_wb_data);
        end
    end

    // Monitor branch decisions.
    always @(posedge clk) begin
        if (!reset && DUT.ex_branch) begin

            branch_count = branch_count + 1;

            if (DUT.branch_taken) begin
                taken_count = taken_count + 1;
                $display("FAIL: Branch unexpectedly taken");
                errors = errors + 1;
            end
            else begin
                $display("PASS: Branch not taken");
            end
        end
    end

    initial begin
        errors = 0;
        write_count = 0;
        branch_count = 0;
        taken_count = 0;

        reset = 1;

        repeat (2) @(posedge clk);
        @(negedge clk);
        reset = 0;

        $display("======================================");
        $display("BRANCH NOT TAKEN TEST");
        $display("======================================");

        repeat (25) @(posedge clk);
        #1;

        // Both branches must execute.
        if (branch_count != 2) begin
            $display("FAIL: Expected 2 branches, got %0d",
                     branch_count);
            errors = errors + 1;
        end
        else
            $display("PASS: Both branches executed");
        
        // Neither branch should be taken.
        if (taken_count != 0) begin
            $display("FAIL: Unexpected taken branch count = %0d",
                     taken_count);
            errors = errors + 1;
        end
        else
            $display("PASS: Neither branch was taken");

        // All four register-writing instructions must execute.
        if (DUT.ID_STAGE.REGFILE.regs[1] !== 32'd5) begin
            $display("FAIL: x1 incorrect");
            errors = errors + 1;
        end
        else
            $display("PASS: x1 = 5");

        if (DUT.ID_STAGE.REGFILE.regs[2] !== 32'd8) begin
            $display("FAIL: x2 incorrect");
            errors = errors + 1;
        end
        else
            $display("PASS: x2 = 8");

        if (DUT.ID_STAGE.REGFILE.regs[3] !== 32'd10) begin
            $display("FAIL: x3 expected 10");
            errors = errors + 1;
        end
        else
            $display("PASS: x3 = 10");

        if (DUT.ID_STAGE.REGFILE.regs[4] !== 32'd20) begin
            $display("FAIL: x4 expected 20");
            errors = errors + 1;
        end
        else
            $display("PASS: x4 = 20");

        if (write_count != 4) begin
            $display("FAIL: Expected 4 writebacks, got %0d",
                     write_count);
            errors = errors + 1;
        end
        else
            $display("PASS: All 4 writebacks observed");

        $display("--------------------------------------");

        if (errors == 0)
            $display("ALL BRANCH NOT TAKEN TESTS PASSED!");
        else begin
            $display("TEST FAILED: %0d errors", errors);
            $fatal(1, "Branch not taken test failed");
        end

        $display("======================================");
        $finish;
    end

endmodule
