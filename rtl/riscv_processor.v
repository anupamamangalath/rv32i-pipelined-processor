
`timescale 1ns/1ps

module riscv_processor (
    input wire clk,
    input wire reset,

    // Debug outputs for simulation
    output wire [31:0] debug_pc,
    output wire [31:0] debug_instruction,
    output wire [31:0] debug_wb_data,
    output wire [4:0]  debug_wb_rd,
    output wire        debug_wb_we
);

    // =========================================================
    // 1. INSTRUCTION FETCH (IF)
    // =========================================================

    wire [31:0] if_pc;
    wire [31:0] if_instruction;

    wire branch_taken;
    wire jump_taken;
    wire [31:0] branch_target;

    // A branch or jump redirects the PC.
    // Any younger instructions already fetched must be discarded.
    wire flush;

    assign flush = branch_taken || jump_taken;

    instruction_fetch IF_STAGE (
        .clk(clk),
        .reset(reset),
        .stall(stall),
        .branch_taken(branch_taken),
        .jump_taken(jump_taken),
        .branch_target(branch_target),
        .pc(if_pc),
        .instruction(if_instruction)
    );

    assign debug_pc = if_pc;
    assign debug_instruction = if_instruction;


    // =========================================================
    // 2. IF/ID PIPELINE REGISTER
    // =========================================================

    wire [31:0] if_id_pc;
    wire [31:0] if_id_instruction;

    if_id_register IF_ID (
    .clk(clk),
    .reset(reset),
    .stall(stall),
    .flush(flush),
    .pc_in(if_pc),
    .instruction_in(if_instruction),
    .pc_out(if_id_pc),
    .instruction_out(if_id_instruction)
    );


    // =========================================================
    // 3. INSTRUCTION DECODE (ID)
    // =========================================================

    wire [31:0] id_pc;
    wire [31:0] id_read_data1;
    wire [31:0] id_read_data2;
    wire [31:0] id_immediate;

    wire [4:0] id_rd;
    wire [4:0] id_rs1;
    wire [4:0] id_rs2;
    wire [2:0] id_funct3;

    wire id_reg_write;
    wire id_alu_src;
    wire [3:0] id_alu_control;
    wire id_mem_read;
    wire id_mem_write;
    wire id_mem_to_reg;
    wire id_branch;
    wire id_jump;
    wire id_lui;

    // WB feedback signals are connected below.
    wire [4:0] wb_rd;
    wire [31:0] wb_data;
    wire wb_we;

    decode_stage ID_STAGE (
        .clk(clk),
        .pc_in(if_id_pc),
        .instruction_in(if_id_instruction),

        .wb_rd(wb_rd),
        .wb_data(wb_data),
        .wb_we(wb_we),

        .pc_out(id_pc),
        .read_data1(id_read_data1),
        .read_data2(id_read_data2),
        .immediate(id_immediate),

        .rd(id_rd),
        .rs1(id_rs1),
        .rs2(id_rs2),
        .funct3(id_funct3),

        .reg_write(id_reg_write),
        .alu_src(id_alu_src),
        .alu_control(id_alu_control),
        .mem_read(id_mem_read),
        .mem_write(id_mem_write),
        .mem_to_reg(id_mem_to_reg),
        .branch(id_branch),
        .jump(id_jump),
        .lui(id_lui)
    );

    // =========================================================
    // SOURCE REGISTER USAGE DETECTION
    // =========================================================

    wire [6:0] id_opcode;

    assign id_opcode = if_id_instruction[6:0];

    wire id_uses_rs1;
    wire id_uses_rs2;

    assign id_uses_rs1 =
        (id_opcode == 7'b0110011) || // R-type
        (id_opcode == 7'b0010011) || // I-type arithmetic
        (id_opcode == 7'b0000011) || // LW
        (id_opcode == 7'b0100011) || // SW
        (id_opcode == 7'b1100011);   // BEQ/BNE

    assign id_uses_rs2 =
        (id_opcode == 7'b0110011) || // R-type
        (id_opcode == 7'b0100011) || // SW
        (id_opcode == 7'b1100011);   // BEQ/BNE

    // =========================================================
    // HAZARD DETECTION UNIT
    // =========================================================

    wire stall;

    hazard_detection_unit HAZARD_UNIT (
        .ex_mem_read(ex_mem_read),
        .ex_rd(ex_rd),

        .id_rs1(id_rs1),
        .id_rs2(id_rs2),

        .id_uses_rs1(id_uses_rs1),
        .id_uses_rs2(id_uses_rs2),

        .stall(stall)
    );

    // =========================================================
    // 4. ID/EX PIPELINE REGISTER
    // =========================================================

    wire [31:0] ex_pc;
    wire [31:0] ex_read_data1;
    wire [31:0] ex_read_data2;
    wire [31:0] ex_immediate;

    wire [4:0] ex_rd;
    wire [4:0] ex_rs1;
    wire [4:0] ex_rs2;
    wire [2:0] ex_funct3;

    wire ex_reg_write;
    wire ex_alu_src;
    wire [3:0] ex_alu_control;
    wire ex_mem_read;
    wire ex_mem_write;
    wire ex_mem_to_reg;
    wire ex_branch;
    wire ex_jump;
    wire ex_lui;

    id_ex_register ID_EX (
        .clk(clk),
        .reset(reset),
        .bubble(stall || flush),    // Insert a bubble for either a load-use stall or a branch/jump flush.

        .pc_in(id_pc),
        .read_data1_in(id_read_data1),
        .read_data2_in(id_read_data2),
        .immediate_in(id_immediate),

        .rd_in(id_rd),
        .rs1_in(id_rs1),
        .rs2_in(id_rs2),
        .funct3_in(id_funct3),

        .reg_write_in(id_reg_write),
        .alu_src_in(id_alu_src),
        .alu_control_in(id_alu_control),
        .mem_read_in(id_mem_read),
        .mem_write_in(id_mem_write),
        .mem_to_reg_in(id_mem_to_reg),
        .branch_in(id_branch),
        .jump_in(id_jump),
        .lui_in(id_lui),

        .pc_out(ex_pc),
        .read_data1_out(ex_read_data1),
        .read_data2_out(ex_read_data2),
        .immediate_out(ex_immediate),

        .rd_out(ex_rd),
        .rs1_out(ex_rs1),
        .rs2_out(ex_rs2),
        .funct3_out(ex_funct3),

        .reg_write_out(ex_reg_write),
        .alu_src_out(ex_alu_src),
        .alu_control_out(ex_alu_control),
        .mem_read_out(ex_mem_read),
        .mem_write_out(ex_mem_write),
        .mem_to_reg_out(ex_mem_to_reg),
        .branch_out(ex_branch),
        .jump_out(ex_jump),
        .lui_out(ex_lui)
    );


    // =========================================================
    // 5. EXECUTE (EX)
    // =========================================================

    wire [31:0] ex_execute_result;
    wire ex_zero;
    wire [31:0] ex_pc_plus4;

    wire [1:0] forward_a;
    wire [1:0] forward_b;

    // Forwarding data selection
    wire [31:0] mem_forward_data;
    wire [31:0] forwarded_rs1;
    wire [31:0] forwarded_rs2;

    // EX/MEM forwarding source
    // JAL must forward PC + 4, not the ALU result.
    assign mem_forward_data = mem_jump ? mem_pc_plus4 : mem_execute_result;

    // Forwarding mux for rs1
    assign forwarded_rs1 =
        (forward_a == 2'b10) ? mem_forward_data :
        (forward_a == 2'b01) ? wb_data :
                            ex_read_data1;

    // Forwarding mux for rs2
    assign forwarded_rs2 =
        (forward_b == 2'b10) ? mem_forward_data :
        (forward_b == 2'b01) ? wb_data :
                            ex_read_data2;

    execute_stage EX_STAGE (
        .pc(ex_pc),
        .read_data1(forwarded_rs1),
        .read_data2(forwarded_rs2),
        .immediate(ex_immediate),

        .funct3(ex_funct3),
        .alu_src(ex_alu_src),
        .alu_control(ex_alu_control),
        .branch(ex_branch),
        .jump(ex_jump),
        .lui(ex_lui),

        .execute_result(ex_execute_result),
        .zero(ex_zero),

        .branch_taken(branch_taken),
        .jump_taken(jump_taken),
        .branch_target(branch_target),
        .pc_plus4(ex_pc_plus4)
    );


    wire [31:0] mem_execute_result;
    wire [31:0] mem_pc_plus4;
    wire [31:0] mem_read_data2;
    wire [4:0] mem_rd;

    wire mem_reg_write;
    wire mem_mem_read;
    wire mem_mem_write;
    wire mem_mem_to_reg;
    wire mem_jump;

    // =========================================================
    // FORWARDING UNIT
    // =========================================================

    forwarding_unit FORWARD_UNIT (
        .ex_rs1(ex_rs1),
        .ex_rs2(ex_rs2),

        .mem_rd(mem_rd),
        .mem_reg_write(mem_reg_write),
        .mem_mem_read(mem_mem_read),

        .wb_rd(wb_rd),
        .wb_we(wb_we),

        .forward_a(forward_a),
        .forward_b(forward_b)
    );

    // =========================================================
    // 6. EX/MEM PIPELINE REGISTER
    // =========================================================

    ex_mem_register EX_MEM (
        .clk(clk),
        .reset(reset),

        .execute_result_in(ex_execute_result),
        .pc_plus4_in(ex_pc_plus4),
        .read_data2_in(forwarded_rs2),
        .rd_in(ex_rd),

        .reg_write_in(ex_reg_write),
        .mem_read_in(ex_mem_read),
        .mem_write_in(ex_mem_write),
        .mem_to_reg_in(ex_mem_to_reg),
        .jump_in(ex_jump),

        .execute_result_out(mem_execute_result),
        .pc_plus4_out(mem_pc_plus4),
        .read_data2_out(mem_read_data2),
        .rd_out(mem_rd),

        .reg_write_out(mem_reg_write),
        .mem_read_out(mem_mem_read),
        .mem_write_out(mem_mem_write),
        .mem_to_reg_out(mem_mem_to_reg),
        .jump_out(mem_jump)
    );


    // =========================================================
    // 7. MEMORY (MEM)
    // =========================================================

    wire [31:0] wb_execute_result_in;
    wire [31:0] wb_pc_plus4_in;
    wire [31:0] wb_memory_data_in;
    wire [4:0] wb_rd_in;

    wire wb_reg_write_in;
    wire wb_mem_to_reg_in;
    wire wb_jump_in;

    memory_stage MEM_STAGE (
        .clk(clk),

        .execute_result(mem_execute_result),
        .pc_plus4(mem_pc_plus4),
        .read_data2(mem_read_data2),
        .rd(mem_rd),

        .reg_write(mem_reg_write),
        .mem_read(mem_mem_read),
        .mem_write(mem_mem_write),
        .mem_to_reg(mem_mem_to_reg),
        .jump(mem_jump),

        .execute_result_out(wb_execute_result_in),
        .pc_plus4_out(wb_pc_plus4_in),
        .memory_data_out(wb_memory_data_in),
        .rd_out(wb_rd_in),

        .reg_write_out(wb_reg_write_in),
        .mem_to_reg_out(wb_mem_to_reg_in),
        .jump_out(wb_jump_in)
    );


    // =========================================================
    // 8. MEM/WB PIPELINE REGISTER
    // =========================================================

    wire [31:0] wb_execute_result;
    wire [31:0] wb_pc_plus4;
    wire [31:0] wb_memory_data;

    wire wb_mem_to_reg;
    wire wb_jump;

    mem_wb_register MEM_WB (
        .clk(clk),
        .reset(reset),

        .execute_result_in(wb_execute_result_in),
        .pc_plus4_in(wb_pc_plus4_in),
        .memory_data_in(wb_memory_data_in),
        .rd_in(wb_rd_in),

        .reg_write_in(wb_reg_write_in),
        .mem_to_reg_in(wb_mem_to_reg_in),
        .jump_in(wb_jump_in),

        .execute_result_out(wb_execute_result),
        .pc_plus4_out(wb_pc_plus4),
        .memory_data_out(wb_memory_data),
        .rd_out(wb_rd),

        .reg_write_out(wb_we),
        .mem_to_reg_out(wb_mem_to_reg),
        .jump_out(wb_jump)
    );


    // =========================================================
    // 9. WRITE BACK (WB)
    // =========================================================

    write_back_stage WB_STAGE (
        .execute_result(wb_execute_result),
        .memory_data(wb_memory_data),
        .pc_plus4(wb_pc_plus4),
        .mem_to_reg(wb_mem_to_reg),
        .jump(wb_jump),
        .write_back_data(wb_data)
    );

    assign debug_wb_data = wb_data;
    assign debug_wb_rd = wb_rd;
    assign debug_wb_we = wb_we;

endmodule
