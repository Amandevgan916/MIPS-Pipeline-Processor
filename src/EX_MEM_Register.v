// EX_MEM_Register.v
// Pipeline register between Execute and Memory Access.
// Carries ALU result, branch decision, and remaining control signals.
// No stall or flush needed at this stage.

module EX_MEM_Register (
    input  wire        clk,
    input  wire        reset,

    // Control signals
    input  wire        mem_to_reg_in,
    input  wire        reg_write_in,
    input  wire        mem_read_in,
    input  wire        mem_write_in,
    input  wire        branch_in,

    // Data signals
    input  wire        alu_zero_in,
    input  wire [31:0] alu_result_in,
    input  wire [31:0] write_data_in,
    input  wire [4:0]  write_reg_in,
    input  wire [31:0] branch_target_in,

    // Control outputs
    output reg         mem_to_reg_out,
    output reg         reg_write_out,
    output reg         mem_read_out,
    output reg         mem_write_out,
    output reg         branch_out,

    // Data outputs
    output reg         alu_zero_out,
    output reg  [31:0] alu_result_out,
    output reg  [31:0] write_data_out,
    output reg  [4:0]  write_reg_out,
    output reg  [31:0] branch_target_out
);

    always @(posedge clk) begin
        if (reset) begin
            mem_to_reg_out  <= 0;
            reg_write_out   <= 0;
            mem_read_out    <= 0;
            mem_write_out   <= 0;
            branch_out      <= 0;
            alu_zero_out    <= 0;
            alu_result_out  <= 32'b0;
            write_data_out  <= 32'b0;
            write_reg_out   <= 5'b0;
            branch_target_out <= 32'b0;
        end
        else begin
            mem_to_reg_out  <= mem_to_reg_in;
            reg_write_out   <= reg_write_in;
            mem_read_out    <= mem_read_in;
            mem_write_out   <= mem_write_in;
            branch_out      <= branch_in;
            alu_zero_out    <= alu_zero_in;
            alu_result_out  <= alu_result_in;
            write_data_out  <= write_data_in;
            write_reg_out   <= write_reg_in;
            branch_target_out <= branch_target_in;
        end
    end

endmodule