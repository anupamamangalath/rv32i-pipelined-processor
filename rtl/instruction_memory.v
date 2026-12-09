module instruction_memory (
    input wire [31:0] addr,
    output wire [31:0] instruction
);

    reg [31:0] mem [0:255];

    // Load instructions from hex file
    initial begin
        $readmemh("program.hex", mem);
    end

    // Fetch instruction using word-aligned address
    assign instruction = mem[addr[9:2]];

endmodule
