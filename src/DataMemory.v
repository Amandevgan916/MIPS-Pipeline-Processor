module DataMemory (
    input  wire        clk,
    input  wire        mem_read,
    input  wire        mem_write,
    input  wire [31:0] address,
    input  wire [31:0] write_data,
    output wire [31:0] read_data
);

    reg [31:0] mem [0:63];
    integer i;    // <-- Move declaration here

    initial begin
        for (i = 0; i < 64; i = i + 1)
            mem[i] = 32'b0;
    end

    always @(posedge clk) begin
        if (mem_write)
            mem[address >> 2] <= write_data;
    end

    assign read_data = mem_read ? mem[address >> 2] : 32'b0;

endmodule