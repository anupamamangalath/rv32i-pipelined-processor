
`timescale 1ns/1ps

module tb_alu;

    reg  [31:0] a;
    reg  [31:0] b;
    reg  [3:0]  alu_control;

    wire [31:0] result;
    wire        zero;

    integer errors;

    alu dut (
        .a(a),
        .b(b),
        .alu_control(alu_control),
        .result(result),
        .zero(zero)
    );

    task check_result;
        input [31:0] expected;
        input [8*30:1] test_name;
        begin
            #10;
            if (result !== expected) begin
                $display("FAIL: %0s | Expected=%h, Got=%h",
                         test_name, expected, result);
                errors = errors + 1;
            end
            else begin
                $display("PASS: %0s | Result=%h",
                         test_name, result);
            end
        end
    endtask

    initial begin
        $dumpfile("alu.vcd");
        $dumpvars(0, tb_alu);

        errors = 0;
        a = 0;
        b = 0;
        alu_control = 0;

        // ADD: 7 + 3 = 10
        a = 7; b = 3; alu_control = 4'b0000;
        check_result(10, "ADD");

        // SUB: 7 - 3 = 4
        a = 7; b = 3; alu_control = 4'b0001;
        check_result(4, "SUB");

        // AND: 7 & 3 = 3
        a = 7; b = 3; alu_control = 4'b0010;
        check_result(3, "AND");

        // OR: 7 | 3 = 7
        a = 7; b = 3; alu_control = 4'b0011;
        check_result(7, "OR");

        // XOR: 7 ^ 3 = 4
        a = 7; b = 3; alu_control = 4'b0100;
        check_result(4, "XOR");

        // SLT: 3 < 7 = 1
        a = 3; b = 7; alu_control = 4'b0101;
        check_result(1, "SLT positive");

        // SLT: -2 < 1 = 1
        a = -2; b = 1; alu_control = 4'b0101;
        check_result(1, "SLT negative");

        // SLT: 5 < 3 = 0
        a = 5; b = 3; alu_control = 4'b0101;
        check_result(0, "SLT false");

        // Zero flag: 5 - 5 = 0
        a = 5; b = 5; alu_control = 4'b0001;
        check_result(0, "SUB zero");
        if (zero !== 1'b1) begin
            $display("FAIL: Zero flag should be 1");
            errors = errors + 1;
        end

        // Zero flag: 7 + 3 = 10
        a = 7; b = 3; alu_control = 4'b0000;
        check_result(10, "ADD nonzero");
        if (zero !== 1'b0) begin
            $display("FAIL: Zero flag should be 0");
            errors = errors + 1;
        end

        if (errors == 0)
            $display("\nALL ALU TESTS PASSED!");
        else
            $display("\nALU TESTS FAILED: %0d errors", errors);

        $finish;
    end

endmodule
