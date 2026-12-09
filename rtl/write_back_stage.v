
`timescale 1ns/1ps
module write_back_stage (
    input wire [31:0] execute_result,
    input wire [31:0] memory_data,
    input wire [31:0] pc_plus4,
    input wire mem_to_reg,
    input wire jump,

    output wire [31:0] write_back_data
);

    wire [31:0] normal_result;

    // Select ALU result or memory data
    assign normal_result = mem_to_reg ? memory_data : execute_result;

    // Give JAL return address highest priority
    assign write_back_data = jump ? pc_plus4 : normal_result;

endmodule
