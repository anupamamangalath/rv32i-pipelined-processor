
`timescale 1ns/1ps

module tb_load_use_forwarding;

    reg clk;
    reg reset;

    wire [31:0] debug_pc;
    wire [31:0] debug_instruction;
    wire [31:0] debug_wb_data;
    wire [4:0] debug_wb_rd;
    wire debug_wb_we;

    integer errors;
    integer write_count;
    integer stall_count;

    integer memwb_a_count;
    integer exmem_a_count;

    reg [4:0] expected_rd [0:3];
    reg [31:0] expected_data [0:3];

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

            if (write_count < 4) begin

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
            else begin
                $display("FAIL: Unexpected extra writeback");
                errors = errors + 1;
            end

            write_count = write_count + 1;
        end
    end

    // Monitor load-use stalls and forwarding selections.
    always @(posedge clk) begin
        if (!reset) begin

            // Count load-use stalls.
            if (DUT.stall) begin
                stall_count = stall_count + 1;
                $display("LOAD-USE STALL DETECTED");
            end

            // MEM/WB forwarding to operand A.
            if (DUT.ex_rs1 == 5'd5 &&
                DUT.forward_a == 2'b01) begin

                memwb_a_count = memwb_a_count + 1;
            end

            // EX/MEM forwarding to operand A.
            if (DUT.ex_rs1 == 5'd6 &&
                DUT.forward_a == 2'b10) begin

                exmem_a_count = exmem_a_count + 1;
            end
        end
    end

    initial begin

        errors = 0;
        write_count = 0;
        stall_count = 0;

        memwb_a_count = 0;
        exmem_a_count = 0;

        // Expected writeback sequence.
        expected_rd[0] = 1;
        expected_rd[1] = 5;
        expected_rd[2] = 6;
        expected_rd[3] = 7;

        expected_data[0] = 100;
        expected_data[1] = 42;
        expected_data[2] = 42;
        expected_data[3] = 84;

        reset = 1;

        repeat (2) @(posedge clk);

        // Initialize data memory.
        // Byte address 100 corresponds to word index 25.
        DUT.MEM_STAGE.DMEM.mem[25] = 32'd42;

        @(negedge clk);
        reset = 0;

        $display("======================================");
        $display("LOAD-USE FOLLOWED BY FORWARDING");
        $display("======================================");

        // Allow all instructions to complete.
        repeat (25) @(posedge clk);
        #1;

        // Check exact stall count.
        if (stall_count != 1) begin
            $display("FAIL: Expected 1 stall, got %0d",
                     stall_count);
            errors = errors + 1;
        end
        else begin
            $display("PASS: Exactly one load-use stall");
        end

        // Check MEM/WB forwarding to operand A.
        if (memwb_a_count == 0) begin
            $display("FAIL: MEM/WB -> A not observed");
            errors = errors + 1;
        end
        else begin
            $display("PASS: MEM/WB -> A");
        end

        // Check EX/MEM forwarding to operand A.
        if (exmem_a_count == 0) begin
            $display("FAIL: EX/MEM -> A not observed");
            errors = errors + 1;
        end
        else begin
            $display("PASS: EX/MEM -> A");
        end

        // Check final register values.
        if (DUT.ID_STAGE.REGFILE.regs[6] !== 32'd42) begin
            $display("FAIL: x6 expected 42, got %0d",
                     DUT.ID_STAGE.REGFILE.regs[6]);
            errors = errors + 1;
        end
        else begin
            $display("PASS: x6 = 42");
        end

        if (DUT.ID_STAGE.REGFILE.regs[7] !== 32'd84) begin
            $display("FAIL: x7 expected 84, got %0d",
                     DUT.ID_STAGE.REGFILE.regs[7]);
            errors = errors + 1;
        end
        else begin
            $display("PASS: x7 = 84");
        end

        // Check total writebacks.
        if (write_count != 4) begin
            $display("FAIL: Expected 4 writes, got %0d",
                     write_count);
            errors = errors + 1;
        end
        else begin
            $display("PASS: All 4 writebacks observed");
        end

        $display("--------------------------------------");

        if (errors == 0) begin
            $display("ALL LOAD-USE FORWARDING TESTS PASSED!");
        end
        else begin
            $display("TEST FAILED: %0d errors", errors);
            $fatal(1, "Load-use forwarding test failed");
        end

        $display("======================================");
        $finish;
    end

endmodule

