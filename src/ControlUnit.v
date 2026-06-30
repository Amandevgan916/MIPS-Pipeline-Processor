// ControlUnit.v
// Decodes the 6-bit opcode and generates pipeline control signals.
// Purely combinational — no clock.

module ControlUnit (
    input  wire [5:0] opcode,
    output reg        reg_dst,
    output reg        alu_src,
    output reg        mem_to_reg,
    output reg        reg_write,
    output reg        mem_read,
    output reg        mem_write,
    output reg        branch,
    output reg  [1:0] alu_op
);

    // MIPS opcodes
    localparam R_TYPE = 6'b000000;
    localparam ADDI   = 6'b001000;
    localparam LW     = 6'b100011;
    localparam SW     = 6'b101011;
    localparam BEQ    = 6'b000100;

    always @(*) begin
        // Safe defaults — all signals off
        reg_dst   = 0;
        alu_src   = 0;
        mem_to_reg = 0;
        reg_write = 0;
        mem_read  = 0;
        mem_write = 0;
        branch    = 0;
        alu_op    = 2'b00;

        case (opcode)
            R_TYPE: begin
                reg_dst   = 1;
                reg_write = 1;
                alu_op    = 2'b10;
            end

            ADDI: begin
                alu_src   = 1;
                reg_write = 1;
                alu_op    = 2'b00;  // ADD
            end

            LW: begin
                alu_src   = 1;
                mem_to_reg = 1;
                reg_write = 1;
                mem_read  = 1;
                alu_op    = 2'b00;  // ADD for address calc
            end

            SW: begin
                alu_src   = 1;
                mem_write = 1;
                alu_op    = 2'b00;  // ADD for address calc
            end

            BEQ: begin
                branch    = 1;
                alu_op    = 2'b01;  // SUB to compare
            end

            default: begin
                // NOP or unknown — all signals already 0
            end
        endcase
    end

endmodule