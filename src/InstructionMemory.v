// InstructionMemory.v
// Read-only memory storing the program instructions.
// Word-addressed internally: mem[i] holds the instruction at byte address i*4.
// Output is combinational.

module InstructionMemory (
    input  wire [31:0] pc,
    output wire [31:0] instruction
);

    reg [31:0] mem [0:63]; // 64 words = 256 bytes of instruction memory

    // Program is loaded here at elaboration time.
    // The testbench will use $readmemh or we initialize directly.
    initial begin
        $readmemh("program.hex", mem);
    end

    // Word-aligned fetch: divide byte address by 4
    assign instruction = mem[pc >> 2];

endmodule