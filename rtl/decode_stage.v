module decode_stage (
    input wire clk,

    // Inputs from IF/ID pipeline register
    input wire [31:0] pc_in,
    input wire [31:0] instruction_in,

    // Writeback inputs to register file
    input wire [4:0]  wb_rd,
    input wire [31:0] wb_data,
    input wire        wb_we,

    // Data outputs
    output wire [31:0] pc_out,
    output wire [31:0] read_data1,
    output wire [31:0] read_data2,
    output wire [31:0] immediate,

    // Instruction fields
    output wire [4:0] rd,
    output wire [4:0] rs1,
    output wire [4:0] rs2,
    output wire [2:0] funct3,

    // Control outputs
    output wire       reg_write,
    output wire       alu_src,
    output wire [3:0] alu_control,
    output wire       mem_read,
    output wire       mem_write,
    output wire       mem_to_reg,
    output wire       branch,
    output wire       jump,
    output wire       lui
);

    // Keep the PC associated with this instruction
    assign pc_out = pc_in;

    // Internal instruction fields
    wire [6:0] opcode;
    wire [6:0] funct7;

    // 1. Instruction decoder
    instruction_decoder DECODER (
        .instruction(instruction_in),
        .opcode(opcode),
        .rd(rd),
        .funct3(funct3),
        .rs1(rs1),
        .rs2(rs2),
        .funct7(funct7)
    );

    // 2. Register file
    register_file REGFILE (
        .clk(clk),

        .rs1(rs1),
        .rs2(rs2),

        .rd(wb_rd),
        .write_data(wb_data),
        .we(wb_we),

        .read_data1(read_data1),
        .read_data2(read_data2)
    );

    // 3. Immediate generator
    immediate_generator IMM_GEN (
        .instruction(instruction_in),
        .immediate(immediate)
    );

    // 4. Control unit
    control_unit CONTROL (
        .opcode(opcode),
        .funct3(funct3),
        .funct7(funct7),

        .reg_write(reg_write),
        .alu_src(alu_src),
        .alu_control(alu_control),
        .mem_read(mem_read),
        .mem_write(mem_write),
        .mem_to_reg(mem_to_reg),
        .branch(branch),
        .jump(jump),
        .lui(lui)
    );

endmodule
