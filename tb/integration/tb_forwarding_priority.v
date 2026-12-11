
`timescale 1ns/1ps

module tb_forwarding_priority;

    reg clk;
    reg reset;

    wire [31:0] debug_pc;
    wire [31:0] debug_instruction;
    wire [31:0] debug_wb_data;
    wire [4:0]  debug_wb_rd;
    wire        debug_wb_we;

    integer write_count;
    integer errors;

    integer priority_a_count;
    integer priority_b_count;

    reg [4:0] expected_rd [0:5];
    reg [31:0] expected_data [0:5];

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

    initial begin
        errors = 0;
        write_count = 0;
        priority_a_count = 0;
        priority_b_count = 0;

        // Expected writeback sequence.
        expected_rd[0] = 1; expected_data[0] = 5;
        expected_rd[1] = 1; expected_data[1] = 9;
        expected_rd[2] = 2; expected_data[2] = 9;
        expected_rd[3] = 3; expected_data[3] = 4;
        expected_rd[4] = 3; expected_data[4] = 7;
        expected_rd[5] = 4; expected_data[5] = 7;

        reset = 1;

        repeat (2) @(posedge clk);
        @(negedge clk);
        reset = 0;

        $display("======================================");
        $display("FORWARDING PRIORITY INTEGRATION TEST");
        $display("======================================");

        // Allow the six instructions to complete.
        repeat (30) @(posedge clk);
        #1;

        // Check that both priority cases were observed.
        if (priority_a_count == 0) begin
            $display("FAIL: Operand A priority case not observed");
            errors = errors + 1;
        end
        else begin
            $display("PASS: EX/MEM priority verified for operand A");
        end

        if (priority_b_count == 0) begin
            $display("FAIL: Operand B priority case not observed");
            errors = errors + 1;
        end
        else begin
            $display("PASS: EX/MEM priority verified for operand B");
        end

        // Check final register values.
        if (DUT.ID_STAGE.REGFILE.regs[1] !== 9) begin
            $display("FAIL: x1 expected 9");
            errors = errors + 1;
        end
        else
            $display("PASS: x1 = 9");

        if (DUT.ID_STAGE.REGFILE.regs[2] !== 9) begin
            $display("FAIL: x2 expected 9");
            errors = errors + 1;
        end
        else
            $display("PASS: x2 = 9");

        if (DUT.ID_STAGE.REGFILE.regs[3] !== 7) begin
            $display("FAIL: x3 expected 7");
            errors = errors + 1;
        end
        else
            $display("PASS: x3 = 7");

        if (DUT.ID_STAGE.REGFILE.regs[4] !== 7) begin
            $display("FAIL: x4 expected 7");
            errors = errors + 1;
        end
        else
            $display("PASS: x4 = 7");

        $display("--------------------------------------");

        if (write_count != 6) begin
            $display("FAIL: Expected 6 writes, observed %0d",
                     write_count);
            errors = errors + 1;
        end
        else
            $display("PASS: All 6 writebacks observed");

        if (errors == 0) begin
            $display("ALL FORWARDING PRIORITY TESTS PASSED!");
        end
        else begin
            $display("TEST FAILED: %0d errors", errors);
            $fatal(1, "Forwarding priority test failed");
        end

        $display("======================================");
        $finish;
    end

    // Monitor register writebacks.
    always @(negedge clk) begin
        if (!reset && debug_wb_we) begin

            $display("WB: x%0d = %0d",
                     debug_wb_rd, debug_wb_data);

            if (write_count < 6) begin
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

            write_count = write_count + 1;
        end
    end

    // Observe the forwarding priority cases.
    // Both pipeline stages must be writing the same source register.
    always @(negedge clk) begin
        if (!reset) begin

            // Operand A: both EX/MEM and MEM/WB match x1.
            if (DUT.ex_rs1 == 5'd1 &&
                DUT.mem_rd == 5'd1 &&
                DUT.mem_reg_write &&
                !DUT.mem_mem_read &&
                DUT.wb_rd == 5'd1 &&
                DUT.wb_we) begin

                if (DUT.forward_a === 2'b10) begin
                    priority_a_count = priority_a_count + 1;
                    $display("PASS: A selects EX/MEM over MEM/WB");
                end
                else begin
                    $display("FAIL: A selected %b instead of EX/MEM",
                             DUT.forward_a);
                    errors = errors + 1;
                end
            end

            // Operand B: both EX/MEM and MEM/WB match x3.
            if (DUT.ex_rs2 == 5'd3 &&
                DUT.mem_rd == 5'd3 &&
                DUT.mem_reg_write &&
                !DUT.mem_mem_read &&
                DUT.wb_rd == 5'd3 &&
                DUT.wb_we) begin

                if (DUT.forward_b === 2'b10) begin
                    priority_b_count = priority_b_count + 1;
                    $display("PASS: B selects EX/MEM over MEM/WB");
                end
                else begin
                    $display("FAIL: B selected %b instead of EX/MEM",
                             DUT.forward_b);
                    errors = errors + 1;
                end
            end
        end
    end

endmodule
