
module if_id_register (
    input wire clk,
    input wire reset,

    input wire stall,
    input wire flush,
    // Inputs from Instruction Fetch stage
    input wire [31:0] pc_in,
    input wire [31:0] instruction_in,

    // Outputs to Instruction Decode stage
    output reg [31:0] pc_out,
    output reg [31:0] instruction_out
);

    always @(posedge clk) begin
        if (reset) begin
            pc_out          <= 32'b0;
            instruction_out <= 32'b0;
        end
        else if (flush) begin
            // Flush the IF/ID register when a branch or jump is taken.
            // This discards the wrong-path instruction currently in ID.
            pc_out          <= 32'b0;
            instruction_out <= 32'b0;
        end
        else if (stall) begin
            // Hold previous values
        end
        else begin
            pc_out          <= pc_in;
            instruction_out <= instruction_in;
        end
    end

endmodule
