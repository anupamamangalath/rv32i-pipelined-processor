`timescale 1ns/1ps

module memory_stage (
    input wire clk,

    // Inputs from EX/MEM register
    input wire [31:0] execute_result,
    input wire [31:0] pc_plus4,
    input wire [31:0] read_data2,
    input wire [4:0] rd,

    // Control inputs
    input wire reg_write,
    input wire mem_read,
    input wire mem_write,
    input wire mem_to_reg,
    input wire jump,

    // Outputs towards MEM/WB register
    output wire [31:0] execute_result_out,
    output wire [31:0] pc_plus4_out,
    output wire [31:0] memory_data_out,
    output wire [4:0] rd_out,

    output wire reg_write_out,
    output wire mem_to_reg_out,
    output wire jump_out
);

    // Data Memory
    data_memory DMEM (
        .clk(clk),
        .mem_read(mem_read),
        .mem_write(mem_write),
        .address(execute_result),
        .write_data(read_data2),
        .read_data(memory_data_out)
    );

    // Pass-through connections
    assign execute_result_out = execute_result;
    assign pc_plus4_out = pc_plus4;
    assign rd_out = rd;

    assign reg_write_out = reg_write;
    assign mem_to_reg_out = mem_to_reg;
    assign jump_out = jump;

endmodule
