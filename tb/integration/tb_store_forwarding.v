
`timescale 1ns/1ps

module tb_store_forwarding;

    reg clk;
    reg reset;

    wire [31:0] debug_pc;
    wire [31:0] debug_instruction;
    wire [31:0] debug_wb_data;
    wire [4:0] debug_wb_rd;
    wire debug_wb_we;

    integer errors;
    integer write_count;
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

    // Generate 10 ns clock.
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    // Count register writebacks.
    always @(negedge clk) begin
        if (!reset && debug_wb_we) begin
            write_count = write_count + 1;

            $display("WB: x%0d = %0d",
                     debug_wb_rd, debug_wb_data);
        end
    end

    // Observe store-data forwarding.
    // The SW instruction uses x2 as its store-data source.
    always @(posedge clk) begin
        if (!reset) begin

            if (DUT.ex_rs2 == 5'd2 &&
                DUT.forward_b == 2'b10 &&
                DUT.mem_reg_write == 1'b1) begin

                store_forward_count = store_forward_count + 1;
                $display("STORE DATA FORWARDING DETECTED");
            end
        end
    end

    initial begin
        errors = 0;
        write_count = 0;
        store_forward_count = 0;

        reset = 1;

        repeat (2) @(posedge clk);
        @(negedge clk);
        reset = 0;

        $display("======================================");
        $display("STORE-DATA FORWARDING TEST");
        $display("======================================");

        repeat (20) @(posedge clk);
        #1;

        // Check memory location 100.
        if (DUT.MEM_STAGE.DMEM.mem[25] !== 32'd42) begin
            $display("FAIL: Memory[100] expected 42, got %0d",
                     DUT.MEM_STAGE.DMEM.mem[25]);
            errors = errors + 1;
        end
        else begin
            $display("PASS: Memory[100] = 42");
        end

        // Check loaded value in x3.
        if (DUT.ID_STAGE.REGFILE.regs[3] !== 32'd42) begin
            $display("FAIL: x3 expected 42, got %0d",
                     DUT.ID_STAGE.REGFILE.regs[3]);
            errors = errors + 1;
        end
        else begin
            $display("PASS: x3 = 42");
        end

        // Three instructions write registers.
        if (write_count != 3) begin
            $display("FAIL: Expected 3 writebacks, got %0d",
                     write_count);
            errors = errors + 1;
        end
        else begin
            $display("PASS: All 3 writebacks observed");
        end

        // Check that the store received forwarded data.
        if (store_forward_count == 0) begin
            $display("FAIL: Store-data forwarding not observed");
            errors = errors + 1;
        end
        else begin
            $display("PASS: Store-data forwarding observed");
        end

        $display("--------------------------------------");

        if (errors == 0)
            $display("ALL STORE FORWARDING TESTS PASSED!");
        else begin
            $display("TEST FAILED: %0d errors", errors);
            $fatal(1, "Store forwarding test failed");
        end

        $display("======================================");
        $finish;
    end

endmodule
