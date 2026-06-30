// MEM_WB_Register.v
// Pipeline register between Memory Access and Write Back.
// Carries only what the WB stage needs: data sources, destination, and write control.
// No stall or flush required at this stage.

module MEM_WB_Register (
    input  wire        clk,
    input  wire        reset,

    // Control signals
    input  wire        mem_to_reg_in,
    input  wire        reg_write_in,

    // Data signals
    input  wire [31:0] read_data_in,
    input  wire [31:0] alu_result_in,
    input  wire [4:0]  write_reg_in,

    // Outputs
    output reg         mem_to_reg_out,
    output reg         reg_write_out,
    output reg  [31:0] read_data_out,
    output reg  [31:0] alu_result_out,
    output reg  [4:0]  write_reg_out
);

    always @(posedge clk) begin
        if (reset) begin
            mem_to_reg_out <= 0;
            reg_write_out  <= 0;
            read_data_out  <= 32'b0;
            alu_result_out <= 32'b0;
            write_reg_out  <= 5'b0;
        end
        else begin
            mem_to_reg_out <= mem_to_reg_in;
            reg_write_out  <= reg_write_in;
            read_data_out  <= read_data_in;
            alu_result_out <= alu_result_in;
            write_reg_out  <= write_reg_in;
        end
    end

endmodule