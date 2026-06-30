// ID_EX_Register.v
// Pipeline register between Instruction Decode and Execute.
// Carries control signals and data for the EX, MEM, and WB stages.
// Flush converts the register to a NOP bubble (all control signals zero).

module ID_EX_Register (
    input  wire        clk,
    input  wire        reset,
    input  wire        flush,

    // Control signals
    input  wire        reg_dst_in,
    input  wire        alu_src_in,
    input  wire        mem_to_reg_in,
    input  wire        reg_write_in,
    input  wire        mem_read_in,
    input  wire        mem_write_in,
    input  wire        branch_in,
    input  wire [1:0]  alu_op_in,

    // Data signals
    input  wire [31:0] pc_in,
    input  wire [31:0] read_data1_in,
    input  wire [31:0] read_data2_in,
    input  wire [31:0] imm32_in,
    input  wire [4:0]  rs_in,
    input  wire [4:0]  rt_in,
    input  wire [4:0]  rd_in,
    input  wire [5:0]  funct_in,

    // Control outputs
    output reg         reg_dst_out,
    output reg         alu_src_out,
    output reg         mem_to_reg_out,
    output reg         reg_write_out,
    output reg         mem_read_out,
    output reg         mem_write_out,
    output reg         branch_out,
    output reg  [1:0]  alu_op_out,

    // Data outputs
    output reg  [31:0] pc_out,
    output reg  [31:0] read_data1_out,
    output reg  [31:0] read_data2_out,
    output reg  [31:0] imm32_out,
    output reg  [4:0]  rs_out,
    output reg  [4:0]  rt_out,
    output reg  [4:0]  rd_out,
    output reg  [5:0]  funct_out
);

    always @(posedge clk) begin
        if (reset || flush) begin
            // Clear all control signals — this creates a NOP bubble
            reg_dst_out    <= 0;
            alu_src_out    <= 0;
            mem_to_reg_out <= 0;
            reg_write_out  <= 0;
            mem_read_out   <= 0;
            mem_write_out  <= 0;
            branch_out     <= 0;
            alu_op_out     <= 2'b00;

            // Data signals cleared too
            pc_out          <= 32'b0;
            read_data1_out  <= 32'b0;
            read_data2_out  <= 32'b0;
            imm32_out       <= 32'b0;
            rs_out          <= 5'b0;
            rt_out          <= 5'b0;
            rd_out          <= 5'b0;
            funct_out       <= 6'b0;
        end
        else begin
            reg_dst_out    <= reg_dst_in;
            alu_src_out    <= alu_src_in;
            mem_to_reg_out <= mem_to_reg_in;
            reg_write_out  <= reg_write_in;
            mem_read_out   <= mem_read_in;
            mem_write_out  <= mem_write_in;
            branch_out     <= branch_in;
            alu_op_out     <= alu_op_in;

            pc_out         <= pc_in;
            read_data1_out <= read_data1_in;
            read_data2_out <= read_data2_in;
            imm32_out      <= imm32_in;
            rs_out         <= rs_in;
            rt_out         <= rt_in;
            rd_out         <= rd_in;
            funct_out      <= funct_in;
        end
    end

endmodule