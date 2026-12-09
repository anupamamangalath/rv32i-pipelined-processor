
module program_counter (
    input wire clk,
    input wire reset,
    input wire stall,

    input wire branch_taken,
    input wire jump_taken,
    input wire [31:0] branch_target,

    output reg [31:0] pc
);

    wire [31:0] pc_plus4;
    wire [31:0] pc_next;
    wire redirect;

    assign pc_plus4 = pc + 32'd4;

    assign redirect = branch_taken | jump_taken;

    assign pc_next = redirect ? branch_target : pc_plus4;

    always @(posedge clk) begin
    if (reset)
        pc <= 32'b0;
    else if (branch_taken || jump_taken)
        pc <= branch_target;
    else if (stall)
        pc <= pc;
    else
        pc <= pc_plus4;
    end

endmodule
