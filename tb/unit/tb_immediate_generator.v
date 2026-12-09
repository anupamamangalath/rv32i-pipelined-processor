
module tb_immediate_generator;

    reg  [31:0] instruction;
    wire [31:0] immediate;

    immediate_generator uut (
        .instruction(instruction),
        .immediate(immediate)
    );

    // Check the generated immediate against the expected value
    task check_immediate;
        input [31:0] test_instruction;
        input [31:0] expected;
        input [200:0] test_name;
        begin
            instruction = test_instruction;
            #10;

            if (immediate === expected)
                $display("PASS: %0s | Immediate = %h",
                         test_name, immediate);
            else begin
                $display("FAIL: %0s | Expected = %h, Got = %h",
                         test_name, expected, immediate);
                $fatal;
            end
        end
    endtask

    // Encoded negative offsets
    localparam [12:0] B_NEG = 13'h1FFC; // -4
    localparam [20:0] J_NEG = 21'h1FFFFC; // -4

    initial begin

        $dumpfile("dump.vcd");
        $dumpvars(0, tb_immediate_generator);

        // I-type: ADDI x5, x1, 10
        check_immediate(
            {12'd10, 5'd1, 3'b000, 5'd5, 7'b0010011},
            32'd10,
            "I-type positive"
        );

        // I-type: ADDI x5, x1, -5
        check_immediate(
            {12'hFFB, 5'd1, 3'b000, 5'd5, 7'b0010011},
            32'hFFFFFFFB,
            "I-type negative"
        );

        // S-type: SW x3, 8(x1)
        check_immediate(
            {7'b0000000, 5'd3, 5'd1, 3'b010,
             5'b01000, 7'b0100011},
            32'd8,
            "S-type positive"
        );

        // S-type: SW x3, -4(x1)
        check_immediate(
            {7'b1111111, 5'd3, 5'd1, 3'b010,
             5'b11100, 7'b0100011},
            32'hFFFFFFFC,
            "S-type negative"
        );

        // B-type: BEQ x1, x2, 16
        check_immediate(
            {1'b0, 6'b000000, 5'd2, 5'd1, 3'b000,
             4'b1000, 1'b0, 7'b1100011},
            32'd16,
            "B-type positive"
        );

        // B-type: BEQ x1, x2, -4
        check_immediate(
            {B_NEG[12], B_NEG[10:5], 5'd2, 5'd1,
             3'b000, B_NEG[4:1], B_NEG[11], 7'b1100011},
            32'hFFFFFFFC,
            "B-type negative"
        );

        // U-type: LUI x5, 0x12345
        check_immediate(
            {20'h12345, 5'd5, 7'b0110111},
            32'h12345000,
            "U-type"
        );

        // J-type: JAL x5, 20
        check_immediate(
            {1'b0, 10'b0000001010, 1'b0, 8'b0,
             5'd5, 7'b1101111},
            32'd20,
            "J-type positive"
        );

        // J-type: JAL x5, -4
        check_immediate(
            {J_NEG[20], J_NEG[10:1], J_NEG[11],
             J_NEG[19:12], 5'd5, 7'b1101111},
            32'hFFFFFFFC,
            "J-type negative"
        );

        // Unsupported opcode
        check_immediate(
            32'h0000007F,
            32'd0,
            "Unsupported instruction"
        );

        $display("--------------------------------");
        $display("ALL IMMEDIATE GENERATOR TESTS PASSED");
        $display("--------------------------------");

        $finish;
    end

endmodule
