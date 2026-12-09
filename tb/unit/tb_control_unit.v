
`timescale 1ns/1ps

module tb_control_unit;

    reg [6:0] opcode;
    reg [2:0] funct3;
    reg [6:0] funct7;

    wire reg_write;
    wire alu_src;
    wire [3:0] alu_control;
    wire mem_read;
    wire mem_write;
    wire mem_to_reg;
    wire branch;
    wire jump;

    reg [10:0] actual;
    integer passed;
    integer failed;

    control_unit dut (
        .opcode(opcode),
        .funct3(funct3),
        .funct7(funct7),
        .reg_write(reg_write),
        .alu_src(alu_src),
        .alu_control(alu_control),
        .mem_read(mem_read),
        .mem_write(mem_write),
        .mem_to_reg(mem_to_reg),
        .branch(branch),
        .jump(jump)
    );

    task check;
        input [6:0] op;
        input [2:0] f3;
        input [6:0] f7;
        input [10:0] expected;
        input [8*24-1:0] test_name;

        begin
            opcode = op;
            funct3 = f3;
            funct7 = f7;

            #5;

            actual = {
                reg_write,
                alu_src,
                alu_control,
                mem_read,
                mem_write,
                mem_to_reg,
                branch,
                jump
            };

            if (actual === expected) begin
                $display("PASS: %0s", test_name);
                passed = passed + 1;
            end
            else begin
                $display("FAIL: %0s", test_name);
                $display("Expected: %011b", expected);
                $display("Actual:   %011b", actual);
                failed = failed + 1;
            end
        end
    endtask

    initial begin

        passed = 0;
        failed = 0;

        // R-type instructions

        check(7'b0110011, 3'b000, 7'b0000000,
              11'b10000000000, "ADD");

        check(7'b0110011, 3'b000, 7'b0100000,
              11'b10000100000, "SUB");

        check(7'b0110011, 3'b111, 7'b0000000,
              11'b10001000000, "AND");

        check(7'b0110011, 3'b110, 7'b0000000,
              11'b10001100000, "OR");

        check(7'b0110011, 3'b100, 7'b0000000,
              11'b10010000000, "XOR");

        check(7'b0110011, 3'b010, 7'b0000000,
              11'b10010100000, "SLT");

        // I-type arithmetic instructions

        check(7'b0010011, 3'b000, 7'b0000000,
              11'b11000000000, "ADDI");

        check(7'b0010011, 3'b111, 7'b0000000,
              11'b11001000000, "ANDI");

        check(7'b0010011, 3'b110, 7'b0000000,
              11'b11001100000, "ORI");

        check(7'b0010011, 3'b100, 7'b0000000,
              11'b11010000000, "XORI");

        check(7'b0010011, 3'b010, 7'b0000000,
              11'b11010100000, "SLTI");

        // Load and store

        check(7'b0000011, 3'b010, 7'b0000000,
              11'b11000010100, "LW");

        check(7'b0100011, 3'b010, 7'b0000000,
              11'b01000001000, "SW");

        // Branch instructions

        check(7'b1100011, 3'b000, 7'b0000000,
              11'b00000100010, "BEQ");

        check(7'b1100011, 3'b001, 7'b0000000,
              11'b00000100010, "BNE");

        // Jump and upper immediate

        check(7'b1101111, 3'b000, 7'b0000000,
              11'b10000000001, "JAL");

        check(7'b0110111, 3'b000, 7'b0000000,
              11'b10000000000, "LUI");

        // Invalid encodings

        check(7'b0110011, 3'b000, 7'b1111111,
              11'b00000000000, "Invalid R-type");

        check(7'b0010011, 3'b011, 7'b0000000,
              11'b00000000000, "Invalid I-type");

        check(7'b0000000, 3'b000, 7'b0000000,
              11'b00000000000, "Invalid opcode");

        $display("--------------------------------");
        $display("Total passed: %0d", passed);
        $display("Total failed: %0d", failed);
        $display("--------------------------------");

        if (failed == 0)
            $display("ALL TESTS PASSED!");
        else
            $display("SOME TESTS FAILED!");

        $finish;
    end

endmodule
