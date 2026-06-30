// ProgramCounter.v
// Holds the address of the instruction being fetched.
// Stalls when the hazard detection unit asserts the stall signal.

module ProgramCounter (
    input  wire        clk,
    input  wire        reset,
    input  wire        stall,
    input  wire [31:0] pc_next,
    output reg  [31:0] pc
);

    always @(posedge clk) begin
        if (reset)
            pc <= 32'b0;
        else if (!stall)
            pc <= pc_next;
        // When stall is high, pc retains its value
    end

endmodule