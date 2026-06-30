# 32-bit 5-Stage Pipelined MIPS Processor

A Verilog implementation of a 32-bit MIPS processor with a classic 5-stage pipeline and basic RAW hazard detection. Built as a learning project to understand how pipelined processors actually work at the RTL level.

---

## Motivation

I started this project after finishing the computer architecture unit in my second year. The textbook diagrams make pipelining look clean and simple, but I wanted to actually build one and see where things get complicated. Turns out the tricky part isn't the ALU or the register file — it's getting the control signals to flow correctly through the pipeline registers and handling the cases where instructions step on each other's data.

This is not a production-grade processor. It supports 8 instructions, has no caches, no forwarding unit, and no exception handling. What it does have is a working pipeline with stall-based hazard detection that you can simulate and watch cycle by cycle in GTKWave.

---

## Processor Architecture

The processor implements the classic 5-stage MIPS pipeline:

```
IF → ID → EX → MEM → WB
```

Each stage is separated by a pipeline register that captures outputs at the rising clock edge and holds them stable for the next stage. Instructions move through one stage per cycle under normal conditions. When a data hazard is detected, the front of the pipeline stalls and a NOP bubble is inserted to give the conflicting instruction time to complete.

There is no forwarding unit. All data hazards are resolved by stalling. This costs performance but keeps the control logic simple and easy to follow.

Branch resolution happens in the MEM stage. When a BEQ is taken, the two instructions that entered the pipeline after the branch are flushed. This is the simplest possible branch handling strategy.

---

## Pipeline Stages

**IF — Instruction Fetch**
The program counter sends an address to instruction memory and fetches the 32-bit instruction word. The PC increments by 4 each cycle unless stalled by the hazard detection unit or redirected by a taken branch.

**ID — Instruction Decode**
The fetched instruction is decoded: the opcode goes to the control unit, register addresses go to the register file for reading, and the 16-bit immediate field gets sign-extended to 32 bits. The hazard detection unit also operates here, comparing the source registers of the current instruction against the destination register of whatever is in EX.

**EX — Execute**
The ALU performs the computation. A small combinational block decodes the `alu_op` signal from the control unit and the `funct` field from R-type instructions into the 3-bit `alu_control` signal the ALU expects. The branch target address is also computed here: `PC+4 + (sign_extended_immediate << 2)`.

**MEM — Memory Access**
Load and store instructions access data memory here. For LW, the ALU result from EX is used as the address and data is read out. For SW, the ALU result is the address and the rt register value is written in. The branch decision (`branch AND zero`) is also evaluated here, and if the branch is taken the PC gets redirected and the IF/ID register is flushed.

**WB — Write Back**
The result is written back to the register file. For arithmetic and immediate instructions, the ALU result is written. For loads, the data read from memory is written. The destination register address has been carried through the pipeline registers all the way from ID.

---

## Instruction Set

| Instruction | Type | Operation |
|-------------|------|-----------|
| `ADD rd, rs, rt` | R | `rd = rs + rt` |
| `SUB rd, rs, rt` | R | `rd = rs - rt` |
| `AND rd, rs, rt` | R | `rd = rs & rt` |
| `OR  rd, rs, rt` | R | `rd = rs \| rt` |
| `ADDI rt, rs, imm` | I | `rt = rs + sign_ext(imm)` |
| `LW  rt, offset(rs)` | I | `rt = Memory[rs + sign_ext(offset)]` |
| `SW  rt, offset(rs)` | I | `Memory[rs + sign_ext(offset)] = rt` |
| `BEQ rs, rt, offset` | I | `if (rs == rt) PC = PC+4 + offset<<2` |

MIPS opcodes follow the standard encoding. R-type instructions share opcode `000000` and are distinguished by the 6-bit funct field.

---

## Module Descriptions

**ProgramCounter.v** — Holds the current instruction address. Increments by 4 each cycle. Freezes when `stall` is asserted. Takes `pc_next` from the top module which selects between PC+4 and the branch target.

**InstructionMemory.v** — Read-only memory, 64 words deep. Output is combinational. Loads the program from `program.hex` using `$readmemh` at elaboration time.

**DataMemory.v** — Read-write memory, 64 words deep. Writes are synchronous (rising edge), reads are combinational. Handles LW and SW.

**RegisterFile.v** — 32 general-purpose 32-bit registers. Two combinational read ports, one synchronous write port. Register `$0` is hardwired to zero — writes to it are silently ignored.

**ALU.v** — Performs ADD, SUB, AND, OR based on a 3-bit `alu_control` signal. Outputs a `zero` flag used by BEQ.

**ControlUnit.v** — Purely combinational. Decodes the 6-bit opcode and generates all pipeline control signals. Uses safe defaults (all signals zero) before the case statement to prevent unknown signal propagation on unrecognised opcodes.

**SignExtender.v** — Extends the 16-bit immediate field to 32 bits by replicating bit 15. One line of Verilog.

**IF_ID_Register.v** — Pipeline register between IF and ID. Supports stall (hold) and flush (clear to NOP). Flush takes priority over stall.

**ID_EX_Register.v** — Pipeline register between ID and EX. Carries the most signals of any register — all control signals plus both register values, the sign-extended immediate, register addresses, and the funct field. Supports flush only.

**EX_MEM_Register.v** — Pipeline register between EX and MEM. Carries the ALU result, zero flag, branch target, write data for SW, and remaining control signals. Reset only.

**MEM_WB_Register.v** — Pipeline register between MEM and WB. Carries only what the WB stage needs: ALU result, memory read data, destination register address, and two control signals. Reset only.

**HazardDetectionUnit.v** — Detects RAW data hazards by comparing the destination register of the instruction in EX against the source registers of the instruction in ID. Asserts `stall` and `id_ex_flush` when a hazard is found. Ignores `$0` as a source since it never changes.

**PipelineCPU.v** — Top module. Instantiates all modules and wires them together. Also contains inline combinational logic for the ALU control decoder, the three pipeline muxes (ALU source, register destination, write-back data source), the branch target adder, and the PC+4 adder.

---

## Hazard Detection

The processor detects Read After Write (RAW) hazards — situations where an instruction in the ID stage needs to read a register that an instruction in the EX stage hasn't finished writing yet.

When a hazard is detected:
- The PC is held (same instruction fetched again next cycle)
- The IF/ID register is frozen (same instruction re-decoded next cycle)
- The ID/EX register is flushed (NOP bubble inserted into EX)

This creates a one-cycle pipeline bubble that gives the producing instruction enough time to complete and write back before the consuming instruction reads the register file.

**Example — load-use hazard:**
```
LW  $5, 0($0)       # EX stage: result won't be ready until end of MEM
ADD $6, $5, $1      # ID stage: needs $5 right now — STALL
```

The hazard unit sees `id_ex_mem_read=1` and `id_ex_rt == if_id_rs`, asserts stall for one cycle, and the ADD re-enters the pipeline the following cycle with $5 now available.

No forwarding paths are implemented. This means ALU-to-ALU hazards (where one arithmetic instruction immediately follows another that writes the same register) are also caught and stalled. A future improvement would add a forwarding unit to eliminate these stalls.

Branch hazards are handled separately: when BEQ resolves in the MEM stage and the branch is taken, the IF/ID register is flushed to discard the speculatively fetched instruction. This costs one cycle every time a branch is taken.

---

## Simulation

### Requirements

- [Icarus Verilog](http://iverilog.icarus.com/) — for compilation and simulation
- [GTKWave](http://gtkwave.sourceforge.net/) — for viewing waveforms (optional but useful)

Install on Ubuntu/Debian:
```bash
sudo apt install iverilog gtkwave
```

Install on macOS:
```bash
brew install icarus-verilog gtkwave
```

### Compiling

From the project root:

```bash
iverilog -o sim \
  src/ProgramCounter.v \
  src/InstructionMemory.v \
  src/DataMemory.v \
  src/RegisterFile.v \
  src/ALU.v \
  src/ControlUnit.v \
  src/SignExtender.v \
  src/IF_ID_Register.v \
  src/ID_EX_Register.v \
  src/EX_MEM_Register.v \
  src/MEM_WB_Register.v \
  src/HazardDetectionUnit.v \
  src/PipelineCPU.v \
  testbench/tb_Processor.v
```

### Running

```bash
vvp sim
```

### Viewing Waveforms

```bash
gtkwave waveform.vcd
```

Useful signals to add in GTKWave:
- `clk`, `reset`, `pc_current`
- `stall`, `take_branch`
- `if_id_instruction`
- `alu_result`
- `mem_wb_reg_write`, `mem_wb_write_reg`

### Expected Output

```
=================================================
  Register File Contents After Execution
=================================================
$1  = 10  (expect 10)
$2  = 20  (expect 20)
$3  = 30  (expect 30)
$4  = 20  (expect 20)
$5  = 30  (expect 30)
$6  = 40  (expect 40)
$7  = 0   (expect 0)
$8  = 30  (expect 30)
$9  = 0   (expect 0 — skipped by branch)
$10 = 0   (expect 0 — skipped by branch)
$11 = 55  (expect 55)

=================================================
  Data Memory Check
=================================================
mem[0] = 30  (expect 30 — written by SW $3,0($0))
```

---

## Challenges Faced

**Getting the stall logic right** was harder than expected. The first version stalled the PC and IF/ID but forgot to gate the control signals going into ID/EX, so the stalled instruction's control signals were still entering the pipeline even as the register was being flushed. Adding the stall gate on all control signals before ID/EX fixed it.

**Branch flushing timing** caused a subtle bug early on. The branch decision is made in MEM, which means the `take_branch` signal has to feed back to both the PC mux (to redirect fetch) and the IF/ID register flush (to discard the next instruction). Missing either one causes either a wrong PC or a ghost instruction executing after the branch.

**The `$readmemh` path** tripped me up during testing. Icarus Verilog resolves relative paths from the directory where you run `vvp`, not from where the Verilog source file lives. Running everything from the project root keeps it consistent.

**Register $0 in the hazard unit** was a non-obvious edge case. Without the `!= 5'b0` check, instructions that use $0 as a source register were generating false stalls because many NOPs and flushed pipeline slots have $0 as their destination. The check eliminates an entire class of spurious stalls.

---

## Future Improvements

A forwarding unit would be the most impactful addition. Right now every RAW hazard causes a stall, but most ALU-to-ALU hazards could be resolved by forwarding the EX or MEM result directly to the ALU input, eliminating the stall entirely.

Branch resolution currently happens in the MEM stage, which means a taken branch always costs at least one flush cycle. Moving branch resolution earlier — to the end of the ID stage — would reduce that penalty.

Other things worth adding if I return to this:
- More instructions: `SLT`, `J`, `JAL`, `JR` would round out a more useful subset
- A proper assembler so programs don't have to be hand-encoded into hex
- Exception handling for undefined opcodes and arithmetic overflow
- Separate instruction and data caches to make the memory model more realistic

---

## License

MIT — see LICENSE file.
