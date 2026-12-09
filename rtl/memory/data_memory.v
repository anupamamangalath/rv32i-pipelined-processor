`timescale 1ns/1ps
module data_memory (
    input wire clk,

    input wire mem_read,
    input wire mem_write,

    input wire [31:0] address,
    input wire [31:0] write_data,

    output wire [31:0] read_data
);

    // 256 words, each 32 bits
    reg [31:0] mem [0:255];

    // Synchronous write
    always @(posedge clk) begin
        if (mem_write)
            mem[address[9:2]] <= write_data;
    end

    // Asynchronous read
    assign read_data = mem_read ? mem[address[9:2]] : 32'b0;

endmodule
