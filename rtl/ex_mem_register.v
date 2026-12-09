`timescale 1ns/1ps
module ex_mem_register (
    input wire clk,
    input wire reset,

    // Data inputs
    input wire [31:0] execute_result_in,
    input wire [31:0] pc_plus4_in,
    input wire [31:0] read_data2_in,
    input wire [4:0] rd_in,

    // Control inputs
    input wire reg_write_in,
    input wire mem_read_in,
    input wire mem_write_in,
    input wire mem_to_reg_in,
    input wire jump_in,

    // Data outputs
    output reg [31:0] execute_result_out,
    output reg [31:0] pc_plus4_out,
    output reg [31:0] read_data2_out,
    output reg [4:0] rd_out,

    // Control outputs
    output reg reg_write_out,
    output reg mem_read_out,
    output reg mem_write_out,
    output reg mem_to_reg_out,
    output reg jump_out
);

    always @(posedge clk) begin
        if (reset) begin
            execute_result_out <= 32'b0;
            pc_plus4_out       <= 32'b0;
            read_data2_out     <= 32'b0;
            rd_out             <= 5'b0;

            reg_write_out      <= 1'b0;
            mem_read_out       <= 1'b0;
            mem_write_out      <= 1'b0;
            mem_to_reg_out     <= 1'b0;
            jump_out           <= 1'b0;
        end
        else begin
            execute_result_out <= execute_result_in;
            pc_plus4_out       <= pc_plus4_in;
            read_data2_out     <= read_data2_in;
            rd_out             <= rd_in;

            reg_write_out      <= reg_write_in;
            mem_read_out       <= mem_read_in;
            mem_write_out      <= mem_write_in;
            mem_to_reg_out     <= mem_to_reg_in;
            jump_out           <= jump_in;
        end
    end

endmodule
