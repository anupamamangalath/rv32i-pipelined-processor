
module instruction_fetch (
    input wire clk,
    input wire reset,

    input wire stall,

    input wire branch_taken,
    input wire jump_taken,
    input wire [31:0] branch_target,

    output wire [31:0] pc,
    output wire [31:0] instruction

);

    program_counter PC (
    .clk(clk),
    .reset(reset),
    .stall(stall),
    .branch_taken(branch_taken),
    .jump_taken(jump_taken),
    .branch_target(branch_target),
    .pc(pc)
    );

    instruction_memory IMEM (
        .addr(pc),
        .instruction(instruction)
    );

endmodule
