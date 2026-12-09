
`timescale 1ns/1ps

module tb_execute_stage;

    reg [31:0] pc;
    reg [31:0] read_data1;
    reg [31:0] read_data2;
    reg [31:0] immediate;

    reg [2:0] funct3;
    reg alu_src;
    reg [3:0] alu_control;
    reg branch;
    reg jump;
    reg lui;

    wire [31:0] execute_result;
    wire zero;
    wire branch_taken;
    wire jump_taken;
    wire [31:0] branch_target;
    wire [31:0] pc_plus4;

    integer passed = 0;
    integer failed = 0;

    // DUT instantiation
    execute_stage DUT (
        .pc(pc),
        .read_data1(read_data1),
        .read_data2(read_data2),
        .immediate(immediate),
        .funct3(funct3),
        .alu_src(alu_src),
        .alu_control(alu_control),
        .branch(branch),
        .jump(jump),
        .lui(lui),
        .execute_result(execute_result),
        .zero(zero),
        .branch_taken(branch_taken),
        .jump_taken(jump_taken),
        .branch_target(branch_target),
        .pc_plus4(pc_plus4)
    );

    // Check execution result
    task check_result;
        input [31:0] expected;
        begin
            #1;
            if (execute_result === expected) begin
                $display("PASS: Execute result = %h", execute_result);
                passed = passed + 1;
            end
            else begin
                $display("FAIL: Expected = %h, Got = %h",
                         expected, execute_result);
                failed = failed + 1;
            end
        end
    endtask

    // Check branch decision and target
    task check_branch;
        input expected_taken;
        input [31:0] expected_target;
        begin
            #1;
            if (branch_taken === expected_taken &&
                branch_target === expected_target) begin
                $display("PASS: Branch taken=%b target=%h",
                         branch_taken, branch_target);
                passed = passed + 1;
            end
            else begin
                $display("FAIL: Expected taken=%b target=%h, Got taken=%b target=%h",
                         expected_taken, expected_target,
                         branch_taken, branch_target);
                failed = failed + 1;
            end
        end
    endtask

    initial begin

        pc = 32'h00000100;
        branch = 1'b0;
        jump = 1'b0;
        lui = 1'b0;
        funct3 = 3'b000;

        // TEST 1: ADD
        read_data1 = 10;
        read_data2 = 3;
        immediate = 7;
        alu_src = 0;
        alu_control = 4'b0000;
        check_result(32'd13);

        // TEST 2: ADDI
        read_data1 = 10;
        read_data2 = 3;
        immediate = 7;
        alu_src = 1;
        alu_control = 4'b0000;
        check_result(32'd17);

        // TEST 3: SUB
        read_data1 = 10;
        read_data2 = 3;
        alu_src = 0;
        alu_control = 4'b0001;
        check_result(32'd7);

        // TEST 4: LW effective address calculation
        read_data1 = 32'h00001000;
        read_data2 = 3;
        immediate = 12;
        alu_src = 1;
        alu_control = 4'b0000;
        check_result(32'h0000100C);

        // Common branch configuration
        pc = 32'h00000100;
        immediate = 32'h00000020;
        alu_src = 0;
        alu_control = 4'b0001; // SUB
        branch = 1;

        // TEST 5: BEQ, equal operands
        read_data1 = 10;
        read_data2 = 10;
        funct3 = 3'b000;
        check_branch(1'b1, 32'h00000120);

        // TEST 6: BEQ, unequal operands
        read_data1 = 10;
        read_data2 = 5;
        funct3 = 3'b000;
        check_branch(1'b0, 32'h00000120);

        // TEST 7: BNE, unequal operands
        read_data1 = 10;
        read_data2 = 5;
        funct3 = 3'b001;
        check_branch(1'b1, 32'h00000120);

        // TEST 8: BNE, equal operands
        read_data1 = 10;
        read_data2 = 10;
        funct3 = 3'b001;
        check_branch(1'b0, 32'h00000120);

        // Disable branch for LUI tests
        branch = 0;
        funct3 = 3'b000;

        // TEST 9: LUI - select immediate instead of ALU result
        read_data1 = 32'h00000005;
        read_data2 = 32'h00000003;
        immediate = 32'h12345000;
        alu_src = 0;
        alu_control = 4'b0000;
        lui = 1;

        check_result(32'h12345000);

        // TEST 10: LUI with another immediate value
        read_data1 = 32'h0000000A;
        read_data2 = 32'h00000005;
        immediate = 32'h800AB000;
        lui = 1;

        check_result(32'h800AB000);


        // TEST 11: JAL - jump asserted
        pc = 32'h00000100;
        immediate = 32'h00000040;
        branch = 0;
        jump = 1;
        lui = 0;

        #1;
        if (jump_taken && branch_target == 32'h00000140) begin
            $display("PASS: JAL jump taken, target = %h", branch_target);
            passed = passed + 1;
        end
        else begin
            $display("FAIL: JAL jump decision or target incorrect");
            failed = failed + 1;
        end

        // TEST 12: Non-JAL - jump not asserted
        jump = 0;

        #1;
        if (!jump_taken) begin
            $display("PASS: No jump when jump control is zero");
            passed = passed + 1;
        end
        else begin
            $display("FAIL: Unexpected jump");
            failed = failed + 1;
        end

        // TEST 13: JAL return address
        pc = 32'h00000100;
        #1;

        if (pc_plus4 == 32'h00000104) begin
            $display("PASS: PC + 4 = %h", pc_plus4);
            passed = passed + 1;
        end
        else begin
            $display("FAIL: Expected PC + 4 = 00000104, Got = %h", pc_plus4);
            failed = failed + 1;
        end

        // Final summary
        $display("\n================================");
        $display("TOTAL PASSED: %0d", passed);
        $display("TOTAL FAILED: %0d", failed);
        $display("================================");

        if (failed == 0)
            $display("ALL TESTS PASSED");
        else
            $display("TEST FAILURES DETECTED");

        $finish;
    end

endmodule
