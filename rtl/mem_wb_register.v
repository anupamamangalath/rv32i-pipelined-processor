`timescale 1ns/1ps

module mem_wb_register (
    input wire clk,
    input wire reset,

    // Data inputs from MEM stage
    input wire [31:0] execute_result_in,
    input wire [31:0] pc_plus4_in,
    input wire [31:0] memory_data_in,
    input wire [4:0] rd_in,

    // Control inputs from MEM stage
    input wire reg_write_in,
    input wire mem_to_reg_in,
    input wire jump_in,

    // Data outputs to WB stage
    output reg [31:0] execute_result_out,
    output reg [31:0] pc_plus4_out,
    output reg [31:0] memory_data_out,
    output reg [4:0] rd_out,

    // Control outputs to WB stage
    output reg reg_write_out,
    output reg mem_to_reg_out,
    output reg jump_out
);

    always @(posedge clk) begin
        if (reset) begin
            execute_result_out <= 32'b0;
            pc_plus4_out       <= 32'b0;
            memory_data_out    <= 32'b0;
            rd_out             <= 5'b0;

            reg_write_out      <= 1'b0;
            mem_to_reg_out     <= 1'b0;
            jump_out           <= 1'b0;
        end
        else begin
            execute_result_out <= execute_result_in;
            pc_plus4_out       <= pc_plus4_in;
            memory_data_out    <= memory_data_in;
            rd_out             <= rd_in;

            reg_write_out      <= reg_write_in;
            mem_to_reg_out     <= mem_to_reg_in;
            jump_out           <= jump_in;
        end
    end

endmodule
