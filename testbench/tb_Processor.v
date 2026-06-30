// tb_Processor.v
// Testbench for the 32-bit 5-stage pipelined MIPS processor.
// Runs a small program that exercises all implemented instructions
// and demonstrates hazard detection with pipeline stalls.

`timescale 1ns/1ps

module tb_Processor;

    reg clk, reset;

    // Instantiate the processor
    PipelineCPU uut (
        .clk   (clk),
        .reset (reset)
    );

    // 10ns clock period
    initial clk = 0;
    always #5 clk = ~clk;

    // Waveform dump
    initial begin
        $dumpfile("waveform.vcd");
        $dumpvars(0, tb_Processor);
    end

    // Reset for 2 cycles then release
    initial begin
        reset = 1;
        @(negedge clk);
        @(negedge clk);
        reset = 0;
    end

    // Monitor pipeline activity each cycle
    initial begin
        $display("=================================================");
        $display("  32-bit 5-Stage Pipelined MIPS Processor");
        $display("=================================================");
        $display("Time | PC   | IF_instr | Stall | Branch");
        $display("-------------------------------------------------");
        forever begin
            @(posedge clk);
            #1; // Let signals settle after clock edge
            $display("%4t | %4d | %h  | %b     | %b",
                $time,
                uut.pc_current,
                uut.if_id_instruction,
                uut.stall,
                uut.take_branch);
        end
    end

    // Run simulation, then check register file contents
    initial begin
        // Wait for reset + enough cycles to drain the pipeline
        // 13 instructions + 5 pipeline stages + stall cycles = ~25 cycles
        repeat(40) @(negedge clk);

        $display("");
        $display("=================================================");
        $display("  Register File Contents After Execution");
        $display("=================================================");
        $display("$0  = %0d  (expect 0)",  uut.regfile.registers[0]);
        $display("$1  = %0d  (expect 10)", uut.regfile.registers[1]);
        $display("$2  = %0d  (expect 20)", uut.regfile.registers[2]);
        $display("$3  = %0d  (expect 30)", uut.regfile.registers[3]);
        $display("$4  = %0d  (expect 20)", uut.regfile.registers[4]);
        $display("$5  = %0d  (expect 30)", uut.regfile.registers[5]);
        $display("$6  = %0d  (expect 40)", uut.regfile.registers[6]);
        $display("$7  = %0d  (expect 0)",  uut.regfile.registers[7]);
        $display("$8  = %0d  (expect 30)", uut.regfile.registers[8]);
        $display("$9  = %0d  (expect 0 — skipped by branch)",
                                           uut.regfile.registers[9]);
        $display("$10 = %0d  (expect 0 — skipped by branch)",
                                           uut.regfile.registers[10]);
        $display("$11 = %0d  (expect 55)", uut.regfile.registers[11]);

        $display("");
        $display("=================================================");
        $display("  Data Memory Check");
        $display("=================================================");
        $display("mem[0] = %0d  (expect 30 — written by SW $3,0($0))",
                  uut.dmem.mem[0]);

        $display("");
        $display("=================================================");
        $display("  Hazard Detection Summary");
        $display("=================================================");
        $display("Check waveform.vcd for stall signal activity.");
        $display("Stalls should appear after ADDI->ADD and LW->ADD sequences.");

        $finish;
    end

endmodule