// SignExtender.v
// Extends a 16-bit immediate to 32 bits preserving the sign.
// Used by ADDI, LW, SW, and BEQ.

module SignExtender (
    input  wire [15:0] imm16,
    output wire [31:0] imm32
);

    assign imm32 = {{16{imm16[15]}}, imm16};

endmodule