
`timescale 1ns/1ps

module tb_branch_forwarding;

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
    integer branch_taken_count;

    integer memwb_a_count;
    integer exmem_b_count;

    reg [4:0] expected_rd [0:2];
    reg [31:0] expected_data [0:2];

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
        if (!reset && debug_wb_we) begin

            $display("WB: x%0d = %0d",
                     debug_wb_rd, debug_wb_data);

            if (write_count < 3) begin

                if (debug_wb_rd !== expected_rd[write_count] ||
                    debug_wb_data !== expected_data[write_count]) begin

                    $display("FAIL: Incorrect writeback %0d",
                             write_count + 1);

                    errors = errors + 1;
                end
                else begin
                    $display("PASS: Writeback %0d",
                             write_count + 1);
                end
            end
            else begin
                $display("FAIL: Unexpected writeback");
                errors = errors + 1;
            end

            write_count = write_count + 1;
        end
    end

    // Monitor forwarding while BEQ is in EX.
    always @(posedge clk) begin
        if (!reset && DUT.ex_branch &&
            DUT.ex_rs1 == 5'd1 &&
            DUT.ex_rs2 == 5'd2) begin

            branch_count = branch_count + 1;

            // Operand A must come from MEM/WB.
            if (DUT.forward_a == 2'b01) begin
                memwb_a_count = memwb_a_count + 1;
                $display("PASS: MEM/WB -> A for branch");
            end

            // Operand B must come from EX/MEM.
            if (DUT.forward_b == 2'b10) begin
                exmem_b_count = exmem_b_count + 1;
                $display("PASS: EX/MEM -> B for branch");
            end

            // Branch must be taken.
            if (DUT.branch_taken) begin
                branch_taken_count = branch_taken_count + 1;
                $display("PASS: BEQ branch taken");
            end
            else begin
                $display("FAIL: BEQ should have been taken");
                errors = errors + 1;
            end
        end
    end

    initial begin

        errors = 0;
        write_count = 0;

        branch_count = 0;
        branch_taken_count = 0;

        memwb_a_count = 0;
        exmem_b_count = 0;

        expected_rd[0] = 1;
        expected_rd[1] = 2;
        expected_rd[2] = 5;

        expected_data[0] = 5;
        expected_data[1] = 5;
        expected_data[2] = 7;

        reset = 1;

        repeat (2) @(posedge clk);
        @(negedge clk);
        reset = 0;

        $display("======================================");
        $display("BRANCH FORWARDING TEST");
        $display("======================================");

        // Allow the branch and target instruction to complete.
        repeat (25) @(posedge clk);
        #1;

        // Confirm that the branch was executed.
        if (branch_count == 0) begin
            $display("FAIL: Branch was not observed");
            errors = errors + 1;
        end
        else
            $display("PASS: Branch execution observed");

        // Check forwarding to branch operands.
        if (memwb_a_count == 0) begin
            $display("FAIL: MEM/WB -> A not observed");
            errors = errors + 1;
        end
        else
            $display("PASS: MEM/WB -> A verified");

        if (exmem_b_count == 0) begin
            $display("FAIL: EX/MEM -> B not observed");
            errors = errors + 1;
        end
        else
            $display("PASS: EX/MEM -> B verified");

        // Check branch redirection.
        if (branch_taken_count == 0) begin
            $display("FAIL: Branch was not taken");
            errors = errors + 1;
        end
        else
            $display("PASS: Branch taken");

        // Check that wrong-path instructions were flushed.
        if (DUT.ID_STAGE.REGFILE.regs[3] !== 32'd0) begin
            $display("FAIL: Wrong-path instruction modified x3");
            errors = errors + 1;
        end
        else
            $display("PASS: x3 unchanged (instruction flushed)");

        if (DUT.ID_STAGE.REGFILE.regs[4] !== 32'd0) begin
            $display("FAIL: Wrong-path instruction modified x4");
            errors = errors + 1;
        end
        else
            $display("PASS: x4 unchanged (instruction flushed)");

        // Check target instruction.
        if (DUT.ID_STAGE.REGFILE.regs[5] !== 32'd7) begin
            $display("FAIL: x5 expected 7, got %0d",
                     DUT.ID_STAGE.REGFILE.regs[5]);
            errors = errors + 1;
        end
        else
            $display("PASS: Branch target executed, x5 = 7");

        // Only x1, x2 and x5 should write back.
        if (write_count != 3) begin
            $display("FAIL: Expected 3 writebacks, got %0d",
                     write_count);
            errors = errors + 1;
        end
        else
            $display("PASS: Exactly 3 writebacks observed");

        $display("--------------------------------------");

        if (errors == 0)
            $display("ALL BRANCH FORWARDING TESTS PASSED!");
        else begin
            $display("TEST FAILED: %0d errors", errors);
            $fatal(1, "Branch forwarding test failed");
        end

        $display("======================================");
        $finish;
    end

endmodule
