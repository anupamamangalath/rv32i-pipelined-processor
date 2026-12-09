
module forwarding_unit (

    // Source registers of instruction in EX stage
    input wire [4:0] ex_rs1,
    input wire [4:0] ex_rs2,

    // Destination register of instruction in EX/MEM
    input wire [4:0] mem_rd,
    input wire       mem_reg_write,
    input wire       mem_mem_read,

    // Destination register of instruction in MEM/WB
    input wire [4:0] wb_rd,
    input wire       wb_we,

    // Forwarding selection signals
    output reg [1:0] forward_a,
    output reg [1:0] forward_b
);

    always @(*) begin

        // Default: use register file values
        forward_a = 2'b00;
        forward_b = 2'b00;

        // Forwarding logic for operand A (rs1)

        if (mem_reg_write && (mem_rd != 5'b00000)
                           && (mem_rd == ex_rs1)) begin

            if (!mem_mem_read)
                forward_a = 2'b10;

        end

        else if (wb_we && (wb_rd != 5'b00000)
                      && (wb_rd == ex_rs1)) begin

            forward_a = 2'b01;

        end


        // Forwarding logic for operand B (rs2)

        if (mem_reg_write && (mem_rd != 5'b00000)
                           && (mem_rd == ex_rs2)) begin

            if (!mem_mem_read)
                forward_b = 2'b10;

        end

        else if (wb_we && (wb_rd != 5'b00000)
                      && (wb_rd == ex_rs2)) begin

            forward_b = 2'b01;

        end

    end

endmodule
