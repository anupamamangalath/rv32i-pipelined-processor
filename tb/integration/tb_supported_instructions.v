
`timescale 1ns/1ps

module tb_supported_instructions;

    reg clk;
    reg reset;

    // Processor debug outputs.
    wire [31:0] debug_pc;
    wire [31:0] debug_instruction;
    wire [31:0] debug_wb_data;
    wire [4:0]  debug_wb_rd;
    wire        debug_wb_we;

    integer errors;
    integer write_count;

    // Forwarding event counters.
    integer exmem_forward_a_count;
    integer exmem_forward_b_count;
    integer memwb_forward_a_count;
    integer memwb_forward_b_count;

    // Expected register-write destinations and data.
    reg [4:0] expected_rd [0:16];
    reg [31:0] expected_data [0:16];

    integer i;

    // -------------------------------------------------
    // Processor instantiation.
    // -------------------------------------------------

    riscv_processor DUT (
        .clk(clk),
        .reset(reset),
        .debug_pc(debug_pc),
        .debug_instruction(debug_instruction),
        .debug_wb_data(debug_wb_data),
        .debug_wb_rd(debug_wb_rd),
        .debug_wb_we(debug_wb_we)
    );

    // -------------------------------------------------
    // Clock generation: 10 ns period.
    // -------------------------------------------------

    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end

    // -------------------------------------------------
    // Monitor register writes.
    // -------------------------------------------------

    always @(negedge clk) begin
        if (!reset && debug_wb_we) begin

            $display(
                "WB: x%0d = 0x%08h",
                debug_wb_rd,
                debug_wb_data
            );

            if (write_count < 17) begin

                if ((debug_wb_rd !== expected_rd[write_count]) ||
                    (debug_wb_data !== expected_data[write_count])) begin

                    $display("FAIL: Incorrect writeback at instruction %0d",
                             write_count + 1);

                    $display("Expected: x%0d = 0x%08h",
                             expected_rd[write_count],
                             expected_data[write_count]);

                    $display("Received: x%0d = 0x%08h",
                             debug_wb_rd,
                             debug_wb_data);

                    errors = errors + 1;

                end
                else begin
                    $display("PASS: Writeback %0d",
                             write_count + 1);
                end

            end
            else begin
                $display("FAIL: Unexpected additional register write");
                errors = errors + 1;
            end

            write_count = write_count + 1;
        end
    end

    // -------------------------------------------------
    // Monitor forwarding activity.
    // -------------------------------------------------

    always @(posedge clk) begin
        if (!reset) begin

            if (DUT.forward_a == 2'b10)
                exmem_forward_a_count = exmem_forward_a_count + 1;

            if (DUT.forward_b == 2'b10)
                exmem_forward_b_count = exmem_forward_b_count + 1;

            if (DUT.forward_a == 2'b01)
                memwb_forward_a_count = memwb_forward_a_count + 1;

            if (DUT.forward_b == 2'b01)
                memwb_forward_b_count = memwb_forward_b_count + 1;

        end
    end

    // -------------------------------------------------
    // Main test sequence.
    // -------------------------------------------------

    initial begin

        errors = 0;
        write_count = 0;

        exmem_forward_a_count = 0;
        exmem_forward_b_count = 0;
        memwb_forward_a_count = 0;
        memwb_forward_b_count = 0;

        // Expected writeback sequence.
        expected_rd[0]  = 5'd1;
        expected_rd[1]  = 5'd2;
        expected_rd[2]  = 5'd3;
        expected_rd[3]  = 5'd4;
        expected_rd[4]  = 5'd5;
        expected_rd[5]  = 5'd6;
        expected_rd[6]  = 5'd7;
        expected_rd[7]  = 5'd8;
        expected_rd[8]  = 5'd9;
        expected_rd[9]  = 5'd10;
        expected_rd[10] = 5'd11;
        expected_rd[11] = 5'd12;
        expected_rd[12] = 5'd13;
        expected_rd[13] = 5'd14;
        expected_rd[14] = 5'd14;
        expected_rd[15] = 5'd14;
        expected_rd[16] = 5'd15;

        expected_data[0]  = 32'd10;
        expected_data[1]  = 32'd3;
        expected_data[2]  = 32'd13;
        expected_data[3]  = 32'd10;
        expected_data[4]  = 32'd8;
        expected_data[5]  = 32'd10;
        expected_data[6]  = 32'd9;
        expected_data[7]  = 32'd1;
        expected_data[8]  = 32'd2;
        expected_data[9]  = 32'd16;
        expected_data[10] = 32'd5;
        expected_data[11] = 32'd1;
        expected_data[12] = 32'h12345000;
        expected_data[13] = 32'd1;
        expected_data[14] = 32'd3;
        expected_data[15] = 32'd6;
        expected_data[16] = 32'd6;

        // Apply reset.
        reset = 1'b1;

        repeat (2) @(posedge clk);

        @(negedge clk);
        reset = 1'b0;

        $display("\n======================================");
        $display("SUPPORTED INSTRUCTIONS INTEGRATION");
        $display("======================================");

        // Allow the 17 instructions to pass through
        // all five pipeline stages.
        repeat (40) @(posedge clk);
        #1;

        // =============================================
        // CHECK 1: Register write count.
        // =============================================

        if (write_count != 17) begin
            $display("FAIL: Expected 17 register writes, got %0d",
                     write_count);
            errors = errors + 1;
        end
        else begin
            $display("PASS: All 17 register writes observed");
        end

        // =============================================
        // CHECK 2: Final register values.
        // =============================================

        if (DUT.ID_STAGE.REGFILE.regs[1] !== 32'd10)
            errors = errors + 1;
        else
            $display("PASS: x1 = 10");

        if (DUT.ID_STAGE.REGFILE.regs[2] !== 32'd3)
            errors = errors + 1;
        else
            $display("PASS: x2 = 3");

        if (DUT.ID_STAGE.REGFILE.regs[3] !== 32'd13)
            errors = errors + 1;
        else
            $display("PASS: x3 = 13");

        if (DUT.ID_STAGE.REGFILE.regs[4] !== 32'd10)
            errors = errors + 1;
        else
            $display("PASS: x4 = 10");

        if (DUT.ID_STAGE.REGFILE.regs[5] !== 32'd8)
            errors = errors + 1;
        else
            $display("PASS: x5 = 8");

        if (DUT.ID_STAGE.REGFILE.regs[6] !== 32'd10)
            errors = errors + 1;
        else
            $display("PASS: x6 = 10");

        if (DUT.ID_STAGE.REGFILE.regs[7] !== 32'd9)
            errors = errors + 1;
        else
            $display("PASS: x7 = 9");

        if (DUT.ID_STAGE.REGFILE.regs[8] !== 32'd1)
            errors = errors + 1;
        else
            $display("PASS: x8 = 1");

        if (DUT.ID_STAGE.REGFILE.regs[9] !== 32'd2)
            errors = errors + 1;
        else
            $display("PASS: x9 = 2");

        if (DUT.ID_STAGE.REGFILE.regs[10] !== 32'd16)
            errors = errors + 1;
        else
            $display("PASS: x10 = 16");

        if (DUT.ID_STAGE.REGFILE.regs[11] !== 32'd5)
            errors = errors + 1;
        else
            $display("PASS: x11 = 5");

        if (DUT.ID_STAGE.REGFILE.regs[12] !== 32'd1)
            errors = errors + 1;
        else
            $display("PASS: x12 = 1");

        if (DUT.ID_STAGE.REGFILE.regs[13] !== 32'h12345000)
            errors = errors + 1;
        else
            $display("PASS: x13 = 0x12345000");

        if (DUT.ID_STAGE.REGFILE.regs[14] !== 32'd6)
            errors = errors + 1;
        else
            $display("PASS: x14 = 6");

        if (DUT.ID_STAGE.REGFILE.regs[15] !== 32'd6)
            errors = errors + 1;
        else
            $display("PASS: x15 = 6");

        // x0 must always read as zero.
        if (DUT.ID_STAGE.REGFILE.read_data1 !== 32'd0 &&
            DUT.ID_STAGE.REGFILE.rs1 == 5'd0) begin
            $display("FAIL: x0 read value is not zero");
            errors = errors + 1;
        end

        // =============================================
        // CHECK 3: Forwarding activity.
        // =============================================

        $display("\nForwarding event counts:");
        $display("EX/MEM -> A: %0d", exmem_forward_a_count);
        $display("EX/MEM -> B: %0d", exmem_forward_b_count);
        $display("MEM/WB -> A: %0d", memwb_forward_a_count);
        $display("MEM/WB -> B: %0d", memwb_forward_b_count);

        if (exmem_forward_a_count == 0) begin
            $display("FAIL: No EX/MEM forwarding to operand A");
            errors = errors + 1;
        end

        if (exmem_forward_b_count == 0) begin
            $display("FAIL: No EX/MEM forwarding to operand B");
            errors = errors + 1;
        end

        if (memwb_forward_a_count == 0) begin
            $display("FAIL: No MEM/WB forwarding to operand A");
            errors = errors + 1;
        end

        if (memwb_forward_b_count == 0) begin
            $display("FAIL: No MEM/WB forwarding to operand B");
            errors = errors + 1;
        end

        // =============================================
        // FINAL RESULT.
        // =============================================

        $display("\n======================================");

        if (errors == 0) begin
            $display("ALL SUPPORTED INSTRUCTION TESTS PASSED!");
            $display("Instructions checked: 17");
            $display("Forwarding checks passed.");
            $display("======================================");
            $finish;
        end
        else begin
            $display("TEST FAILED: %0d errors", errors);
            $fatal(1, "Integration test failed");
        end

    end

endmodule
