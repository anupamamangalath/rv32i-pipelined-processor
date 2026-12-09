
module execute_stage (
    // Inputs from ID/EX register
    input wire [31:0] pc,
    input wire [31:0] read_data1,
    input wire [31:0] read_data2,
    input wire [31:0] immediate,

    input wire [2:0] funct3,
    input wire alu_src,
    input wire [3:0] alu_control,
    input wire branch,
    input wire jump,
    input wire lui,

    // ALU outputs
    output wire [31:0] execute_result,
    output wire zero,

    // Branch outputs
    output wire branch_taken,
    output wire jump_taken,
    output wire [31:0] branch_target,
    output wire [31:0] pc_plus4

);

    // ALU operand wires
    wire [31:0] alu_input_a;
    wire [31:0] alu_input_b;

    wire [31:0] raw_alu_result;

    assign alu_input_a = read_data1;
    assign alu_input_b = alu_src ? immediate : read_data2;

    // ALU instance
    alu ALU (
        .a(alu_input_a),
        .b(alu_input_b),
        .alu_control(alu_control),
        .result(raw_alu_result),
        .zero(zero)
    );

    //LUI
    assign execute_result = lui ? immediate : raw_alu_result;

    // Branch decision logic
    assign branch_taken =
        branch && (
            (funct3 == 3'b000 && zero) ||
            (funct3 == 3'b001 && !zero)
        );

    // A JAL instruction redirects the PC.
    assign jump_taken = jump;

    // Calculate the jump target.
    // For JAL: target = current PC + sign-extended immediate.
    assign branch_target = pc + immediate;

    // Calculate the return address.
    // This value is eventually written into rd.
    assign pc_plus4 = pc + 32'd4;

endmodule
