// IF_ID_Register.v
// Pipeline register between Instruction Fetch and Instruction Decode.
// Stall: holds current values. Flush: clears to NOP (all zeros).

module IF_ID_Register (
    input  wire        clk,
    input  wire        reset,
    input  wire        stall,
    input  wire        flush,
    input  wire [31:0] pc_in,
    input  wire [31:0] instruction_in,
    output reg  [31:0] pc_out,
    output reg  [31:0] instruction_out
);

    always @(posedge clk) begin
        if (reset || flush) begin
            pc_out          <= 32'b0;
            instruction_out <= 32'b0;  // NOP: opcode 0, funct 0 = SLL $0,$0,0
        end
        else if (!stall) begin
            pc_out          <= pc_in;
            instruction_out <= instruction_in;
        end
        // When stall is high and no flush/reset: outputs hold their values
    end

endmodule