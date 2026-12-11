
`timescale 1ns/1ps

module tb_load_to_store;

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
    integer store_forward_count;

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
            write_count = write_count + 1;

            $display("WB: x%0d = %0d",
                     debug_wb_rd, debug_wb_data);
        end
    end

    // Monitor stalls and store-data forwarding.
    always @(posedge clk) begin
        if (!reset) begin

            if (DUT.stall) begin
                stall_count = stall_count + 1;
                $display("STALL DETECTED");
            end

            // Check MEM/WB forwarding of the loaded value
            // to the store's rs2 operand.
            if (DUT.ex_rs2 == 5'd5 &&
                DUT.forward_b == 2'b01) begin

                store_forward_count = store_forward_count + 1;
                $display("MEM/WB -> B STORE-DATA FORWARDING");
            end
        end
    end

    initial begin
        errors = 0;
        write_count = 0;
        stall_count = 0;
        store_forward_count = 0;

        reset = 1;

        repeat (2) @(posedge clk);

        // Initialize Memory[100] = 42.
        // Byte address 100 corresponds to word index 25.
        DUT.MEM_STAGE.DMEM.mem[25] = 32'd42;

        @(negedge clk);
        reset = 0;

        $display("======================================");
        $display("LOAD-TO-STORE DEPENDENCY TEST");
        $display("======================================");

        repeat (25) @(posedge clk);
        #1;

        // Check the stored value at byte address 104.
        if (DUT.MEM_STAGE.DMEM.mem[26] !== 32'd42) begin
            $display("FAIL: Memory[104] expected 42, got %0d",
                     DUT.MEM_STAGE.DMEM.mem[26]);
            errors = errors + 1;
        end
        else begin
            $display("PASS: Memory[104] = 42");
        end

        // Check the value loaded back from address 104.
        if (DUT.ID_STAGE.REGFILE.regs[6] !== 32'd42) begin
            $display("FAIL: x6 expected 42, got %0d",
                     DUT.ID_STAGE.REGFILE.regs[6]);
            errors = errors + 1;
        end
        else begin
            $display("PASS: x6 = 42");
        end

        // Three instructions should write registers:
        // ADDI x1, LW x5, LW x6.
        if (write_count != 3) begin
            $display("FAIL: Expected 3 writebacks, got %0d",
                     write_count);
            errors = errors + 1;
        end
        else begin
            $display("PASS: All 3 writebacks observed");
        end

        $display("Observed stalls: %0d", stall_count);
        $display("Store-data forwarding events: %0d",
                 store_forward_count);

        $display("--------------------------------------");

        if (errors == 0)
            $display("ALL LOAD-TO-STORE TESTS PASSED!");
        else begin
            $display("TEST FAILED: %0d errors", errors);
            $fatal(1, "Load-to-store test failed");
        end

        $display("======================================");
        $finish;
    end

endmodule
