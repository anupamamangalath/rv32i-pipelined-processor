
`timescale 1ns/1ps

module tb_alu;

    reg  [31:0] a;
    reg  [31:0] b;
    reg  [3:0]  alu_control;

    wire [31:0] result;
    wire        zero;

    integer errors;
    integer test_count;

    // Instantiate the ALU.
    alu dut (
        .a(a),
        .b(b),
        .alu_control(alu_control),
        .result(result),
        .zero(zero)
    );

    // -------------------------------------------------
    // Task: Check ALU result and zero flag.
    // -------------------------------------------------
    task check_result;
        input [31:0] expected;
        input [8*40-1:0] test_name;

        begin
            #10;
            test_count = test_count + 1;

            // Check the ALU result.
            if (result !== expected) begin
                $display("FAIL: %0s | Expected=%h, Got=%h",
                         test_name, expected, result);
                errors = errors + 1;
            end
            else begin
                $display("PASS: %0s | Result=%h",
                         test_name, result);
            end

            // Check the zero flag for every test.
            if (zero !== (expected == 32'b0)) begin
                $display("FAIL: %0s | Incorrect zero flag. Got=%b",
                         test_name, zero);
                errors = errors + 1;
            end
        end
    endtask

    initial begin

        $dumpfile("alu.vcd");
        $dumpvars(0, tb_alu);

        errors = 0;
        test_count = 0;

        a = 32'b0;
        b = 32'b0;
        alu_control = 4'b0000;

        // =============================================
        // ADD TESTS
        // =============================================

        a = 32'd7;
        b = 32'd3;
        alu_control = 4'b0000;
        check_result(32'd10, "ADD: Normal addition");

        // Maximum unsigned value + 1 wraps to zero.
        a = 32'hFFFFFFFF;
        b = 32'h00000001;
        alu_control = 4'b0000;
        check_result(32'h00000000, "ADD: Unsigned wraparound");

        // Signed overflow: 2147483647 + 1.
        a = 32'h7FFFFFFF;
        b = 32'h00000001;
        alu_control = 4'b0000;
        check_result(32'h80000000, "ADD: Signed overflow");

        a = 32'd0;
        b = 32'd0;
        alu_control = 4'b0000;
        check_result(32'd0, "ADD: Zero operands");

        // =============================================
        // SUB TESTS
        // =============================================

        a = 32'd7;
        b = 32'd3;
        alu_control = 4'b0001;
        check_result(32'd4, "SUB: Positive result");

        a = 32'd3;
        b = 32'd7;
        alu_control = 4'b0001;
        check_result(32'hFFFFFFFC, "SUB: Negative result");

        a = 32'd5;
        b = 32'd5;
        alu_control = 4'b0001;
        check_result(32'd0, "SUB: Equal operands");

        a = 32'd0;
        b = 32'd1;
        alu_control = 4'b0001;
        check_result(32'hFFFFFFFF, "SUB: Zero minus one");

        // =============================================
        // AND TESTS
        // =============================================

        a = 32'h00000007;
        b = 32'h00000003;
        alu_control = 4'b0010;
        check_result(32'h00000003, "AND: Basic operation");

        a = 32'hFFFFFFFF;
        b = 32'h00000000;
        alu_control = 4'b0010;
        check_result(32'h00000000, "AND: Zero operand");

        a = 32'hFFFFFFFF;
        b = 32'hFFFFFFFF;
        alu_control = 4'b0010;
        check_result(32'hFFFFFFFF, "AND: All ones");

        // =============================================
        // OR TESTS
        // =============================================

        a = 32'h00000007;
        b = 32'h00000003;
        alu_control = 4'b0011;
        check_result(32'h00000007, "OR: Basic operation");

        a = 32'h00000000;
        b = 32'h12345678;
        alu_control = 4'b0011;
        check_result(32'h12345678, "OR: Zero operand");

        a = 32'hAAAAAAAA;
        b = 32'h55555555;
        alu_control = 4'b0011;
        check_result(32'hFFFFFFFF, "OR: Complementary bits");

        // =============================================
        // XOR TESTS
        // =============================================

        a = 32'h00000007;
        b = 32'h00000003;
        alu_control = 4'b0100;
        check_result(32'h00000004, "XOR: Basic operation");

        a = 32'hAAAAAAAA;
        b = 32'hAAAAAAAA;
        alu_control = 4'b0100;
        check_result(32'h00000000, "XOR: Identical operands");

        a = 32'hAAAAAAAA;
        b = 32'h55555555;
        alu_control = 4'b0100;
        check_result(32'hFFFFFFFF, "XOR: Complementary bits");

        // =============================================
        // SLT TESTS (SIGNED COMPARISON)
        // =============================================

        // Positive number comparison: 3 < 7.
        a = 32'd3;
        b = 32'd7;
        alu_control = 4'b0101;
        check_result(32'd1, "SLT: Positive true");

        // Negative number comparison: -2 < 1.
        a = 32'hFFFFFFFE;
        b = 32'd1;
        alu_control = 4'b0101;
        check_result(32'd1, "SLT: Negative vs positive");

        // Negative number comparison: -1 < -2 is false.
        a = 32'hFFFFFFFF;
        b = 32'hFFFFFFFE;
        alu_control = 4'b0101;
        check_result(32'd0, "SLT: Negative comparison");

        // Maximum positive < minimum negative is false.
        a = 32'h7FFFFFFF;
        b = 32'h80000000;
        alu_control = 4'b0101;
        check_result(32'd0, "SLT: Positive vs minimum negative");

        // Equal operands.
        a = 32'd10;
        b = 32'd10;
        alu_control = 4'b0101;
        check_result(32'd0, "SLT: Equal operands");

        // =============================================
        // INVALID ALU CONTROL
        // =============================================

        a = 32'd10;
        b = 32'd5;
        alu_control = 4'b1111;
        check_result(32'd0, "Invalid ALU control");

        // =============================================
        // FINAL REPORT
        // =============================================

        $display("\n======================================");
        $display("ALU TEST SUMMARY");
        $display("Total tests : %0d", test_count);
        $display("Total errors: %0d", errors);
        $display("======================================");

        if (errors == 0) begin
            $display("ALL ALU TESTS PASSED!");
            $finish;
        end
        else begin
            $fatal(1, "ALU TESTS FAILED!");
        end

    end

endmodule
