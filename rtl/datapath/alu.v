
module alu (
    input  wire [31:0] a,
    input  wire [31:0] b,
    input  wire [3:0]  alu_control,

    output reg  [31:0] result,
    output wire        zero
);

    // ALU operation codes
    // 0000 : ADD
    // 0001 : SUB
    // 0010 : AND
    // 0011 : OR
    // 0100 : XOR
    // 0101 : SLT (signed comparison)

    // Shared adder-subtractor signals
    wire sub;
    wire [31:0] b_modified;
    wire [32:0] arithmetic_result;

    // Enable subtraction only for SUB
    assign sub = (alu_control == 4'b0001);

    // Invert B during subtraction
    assign b_modified = b ^ {32{sub}};

    // Shared 32-bit addition/subtraction hardware
    // Extra bit captures carry-out
    assign arithmetic_result =
        {1'b0, a} + {1'b0, b_modified} + {32'b0, sub};

    // Select the required ALU operation
    always @(*) begin
        case (alu_control)

            4'b0000: result = arithmetic_result[31:0]; // ADD

            4'b0001: result = arithmetic_result[31:0]; // SUB

            4'b0010: result = a & b;                   // AND

            4'b0011: result = a | b;                   // OR

            4'b0100: result = a ^ b;                   // XOR

            4'b0101: result =
                ($signed(a) < $signed(b)) ? 32'd1 : 32'd0; // SLT

            default: result = 32'd0;

        endcase
    end

    // Assert zero when the final ALU result is zero
    assign zero = (result == 32'd0);

endmodule
