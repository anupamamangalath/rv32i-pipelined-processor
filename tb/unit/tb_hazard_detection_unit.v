`timescale 1ns/1ps

module tb_hazard_detection_unit;

    reg ex_mem_read;
    reg [4:0] ex_rd;

    reg [4:0] id_rs1;
    reg [4:0] id_rs2;

    reg id_uses_rs1;
    reg id_uses_rs2;

    wire stall;

    hazard_detection_unit DUT (
        .ex_mem_read(ex_mem_read),
        .ex_rd(ex_rd),
        .id_rs1(id_rs1),
        .id_rs2(id_rs2),
        .id_uses_rs1(id_uses_rs1),
        .id_uses_rs2(id_uses_rs2),
        .stall(stall)
    );

    task check_stall;
        input expected;
        input [8*50:1] test_name;
        begin
            #1;
            if (stall === expected)
                $display("PASS: %0s | stall = %b", test_name, stall);
            else begin
                $display("FAIL: %0s | expected = %b, got = %b",
                         test_name, expected, stall);
                $finish;
            end
        end
    endtask

    initial begin

        // Test 1: Immediate dependency through rs1
        ex_mem_read = 1;
        ex_rd = 5;
        id_rs1 = 5;
        id_rs2 = 2;
        id_uses_rs1 = 1;
        id_uses_rs2 = 1;
        check_stall(1, "Load-use through rs1");

        // Test 2: Immediate dependency through rs2
        ex_rd = 2;
        id_rs1 = 5;
        id_rs2 = 2;
        check_stall(1, "Load-use through rs2");

        // Test 3: No dependency
        ex_rd = 5;
        id_rs1 = 6;
        id_rs2 = 7;
        check_stall(0, "No dependency");

        // Test 4: Destination is x0
        ex_rd = 0;
        id_rs1 = 0;
        id_rs2 = 0;
        check_stall(0, "Ignore destination x0");

        // Test 5: Not a load instruction
        ex_mem_read = 0;
        ex_rd = 5;
        id_rs1 = 5;
        id_uses_rs1 = 1;
        check_stall(0, "No stall for non-load");

        // Test 6: rs2 field matches but instruction doesn't use rs2
        ex_mem_read = 1;
        ex_rd = 10;
        id_rs1 = 5;
        id_rs2 = 10;
        id_uses_rs1 = 1;
        id_uses_rs2 = 0;
        check_stall(0, "Ignore unused rs2 field");

        // Test 7: rs1 field matches but instruction doesn't use rs1
        ex_rd = 5;
        id_rs1 = 5;
        id_rs2 = 10;
        id_uses_rs1 = 0;
        id_uses_rs2 = 1;
        check_stall(0, "Ignore unused rs1 field");

        $display("--------------------------------");
        $display("ALL HAZARD DETECTION TESTS PASSED");
        $display("--------------------------------");

        $finish;
    end

endmodule