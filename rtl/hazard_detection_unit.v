module hazard_detection_unit (
    input wire       ex_mem_read,
    input wire [4:0] ex_rd,

    input wire [4:0] id_rs1,
    input wire [4:0] id_rs2,

    input wire       id_uses_rs1,
    input wire       id_uses_rs2,

    output reg       stall
);

    always @(*) begin

        stall = 1'b0;

        // Load-use hazard detection
        if (ex_mem_read &&
            (ex_rd != 5'd0) &&
            (
                (id_uses_rs1 && (ex_rd == id_rs1)) ||
                (id_uses_rs2 && (ex_rd == id_rs2))
            )
        ) begin
            stall = 1'b1;
        end

    end

endmodule