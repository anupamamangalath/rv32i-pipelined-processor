
module register_file (
    input wire clk,

    // Read addresses
    input wire [4:0] rs1,
    input wire [4:0] rs2,

    // Write address and data
    input wire [4:0] rd,
    input wire [31:0] write_data,
    input wire we,

    // Read outputs
    output wire [31:0] read_data1,
    output wire [31:0] read_data2
);

    // 32 registers, each 32 bits wide
    reg [31:0] regs [0:31];

    // Synchronous write
    always @(posedge clk) begin
        if (we && rd != 5'd0) begin
            regs[rd] <= write_data;
        end
    end


    // Asynchronous read with WB-to-ID bypass.
    // If the current WB instruction writes to the same register
    // that the ID stage is reading, forward write_data directly.
    // This avoids reading stale register data when WB write and
    // ID read occur at the same clock edge.

    // Read port 1 (rs1)
    assign read_data1 =
        (rs1 == 5'd0) ? 32'd0 :
        (we && rd != 5'd0 && rd == rs1) ? write_data :
        regs[rs1];

    assign read_data2 =
        (rs2 == 5'd0) ? 32'd0 :
        (we && rd != 5'd0 && rd == rs2) ? write_data :
        regs[rs2];

endmodule
