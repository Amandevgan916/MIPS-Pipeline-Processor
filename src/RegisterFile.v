// RegisterFile.v
// 32 general-purpose 32-bit registers.
// Two combinational read ports, one synchronous write port.
// Register $0 is hardwired to zero.

module RegisterFile (
    input  wire        clk,
    input  wire        reg_write,
    input  wire [4:0]  read_reg1,
    input  wire [4:0]  read_reg2,
    input  wire [4:0]  write_reg,
    input  wire [31:0] write_data,
    output wire [31:0] read_data1,
    output wire [31:0] read_data2
);

    reg [31:0] registers [0:31];

    integer i;
    initial begin
        for (i = 0; i < 32; i = i + 1)
            registers[i] = 32'b0;
    end

    // Synchronous write, $0 stays zero always
    always @(posedge clk) begin
        if (reg_write && write_reg != 5'b0)
            registers[write_reg] <= write_data;
    end

    // Combinational reads
    assign read_data1 = (read_reg1 == 5'b0) ? 32'b0 : registers[read_reg1];
    assign read_data2 = (read_reg2 == 5'b0) ? 32'b0 : registers[read_reg2];

endmodule