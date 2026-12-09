
module control_unit (
    input  wire [6:0] opcode,
    input  wire [2:0] funct3,
    input  wire [6:0] funct7,

    output reg        reg_write,
    output reg        alu_src,
    output reg [3:0]  alu_control,
    output reg        mem_read,
    output reg        mem_write,
    output reg        mem_to_reg,
    output reg        branch,
    output reg        jump,
    output reg        lui
);

    always @(*) begin

        // Default control signals
        reg_write   = 1'b0;
        alu_src     = 1'b0;
        alu_control = 4'b0000;
        mem_read    = 1'b0;
        mem_write   = 1'b0;
        mem_to_reg  = 1'b0;
        branch      = 1'b0;
        jump        = 1'b0;
        lui         = 1'b0;

        // R-type instructions
        if (opcode == 7'b0110011) begin

            case (funct3)

                3'b000: begin
                    if (funct7 == 7'b0000000) begin
                        reg_write   = 1'b1;
                        alu_control = 4'b0000; // ADD
                    end
                    else if (funct7 == 7'b0100000) begin
                        reg_write   = 1'b1;
                        alu_control = 4'b0001; // SUB
                    end
                end

                3'b111: begin
                    if (funct7 == 7'b0000000) begin
                        reg_write   = 1'b1;
                        alu_control = 4'b0010; // AND
                    end
                end

                3'b110: begin
                    if (funct7 == 7'b0000000) begin
                        reg_write   = 1'b1;
                        alu_control = 4'b0011; // OR
                    end
                end

                3'b100: begin
                    if (funct7 == 7'b0000000) begin
                        reg_write   = 1'b1;
                        alu_control = 4'b0100; // XOR
                    end
                end

                3'b010: begin
                    if (funct7 == 7'b0000000) begin
                        reg_write   = 1'b1;
                        alu_control = 4'b0101; // SLT
                    end
                end
                default: begin
                    // Unsupported funct3: retain safe default control signals
                end

            endcase
        end

        // I-type arithmetic and logical instructions
        else if (opcode == 7'b0010011) begin

            case (funct3)

                3'b000: begin
                    reg_write   = 1'b1;
                    alu_src     = 1'b1;
                    alu_control = 4'b0000; // ADDI
                end

                3'b111: begin
                    reg_write   = 1'b1;
                    alu_src     = 1'b1;
                    alu_control = 4'b0010; // ANDI
                end

                3'b110: begin
                    reg_write   = 1'b1;
                    alu_src     = 1'b1;
                    alu_control = 4'b0011; // ORI
                end

                3'b100: begin
                    reg_write   = 1'b1;
                    alu_src     = 1'b1;
                    alu_control = 4'b0100; // XORI
                end

                3'b010: begin
                    reg_write   = 1'b1;
                    alu_src     = 1'b1;
                    alu_control = 4'b0101; // SLTI
                end
                default: begin
                    // Unsupported funct3: retain safe default control signals
                end

            endcase
        end

        // Load Word (LW)
        else if (opcode == 7'b0000011) begin

            if (funct3 == 3'b010) begin
                reg_write   = 1'b1;
                alu_src     = 1'b1;
                alu_control = 4'b0000;
                mem_read    = 1'b1;
                mem_to_reg  = 1'b1;
            end

        end

        // Store Word (SW)
        else if (opcode == 7'b0100011) begin

            if (funct3 == 3'b010) begin
                alu_src     = 1'b1;
                alu_control = 4'b0000;
                mem_write   = 1'b1;
            end

        end

        // Conditional branches: BEQ and BNE
        else if (opcode == 7'b1100011) begin

            if (funct3 == 3'b000 || funct3 == 3'b001) begin
                alu_control = 4'b0001; // SUB
                branch      = 1'b1;
            end

        end

        // JAL
        else if (opcode == 7'b1101111) begin

            reg_write = 1'b1;
            jump      = 1'b1;

        end

        // LUI
        else if (opcode == 7'b0110111) begin
            reg_write = 1'b1;
            lui       = 1'b1;
        end

    end

endmodule
