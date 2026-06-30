// PipelineCPU.v
// Top module: instantiates and connects all pipeline stages.
// Contains small combinational logic blocks inline.

module PipelineCPU (
    input wire clk,
    input wire reset
);

    //----------------------------------------------------------------
    // IF Stage wires
    //----------------------------------------------------------------
    wire [31:0] pc_current, pc_next, pc_plus4;
    wire [31:0] instruction_if;
    wire        stall, id_ex_flush;

    //----------------------------------------------------------------
    // IF/ID Register wires
    //----------------------------------------------------------------
    wire [31:0] if_id_pc, if_id_instruction;

    //----------------------------------------------------------------
    // ID Stage wires
    //----------------------------------------------------------------
    wire [5:0]  opcode, funct;
    wire [4:0]  rs, rt_id, rd_id;
    wire [15:0] imm16;
    wire [31:0] imm32;
    wire [31:0] reg_read_data1, reg_read_data2;

    // Control signals from control unit
    wire        cu_reg_dst, cu_alu_src, cu_mem_to_reg;
    wire        cu_reg_write, cu_mem_read, cu_mem_write;
    wire        cu_branch;
    wire [1:0]  cu_alu_op;

    //----------------------------------------------------------------
    // ID/EX Register wires
    //----------------------------------------------------------------
    wire        id_ex_reg_dst, id_ex_alu_src, id_ex_mem_to_reg;
    wire        id_ex_reg_write, id_ex_mem_read, id_ex_mem_write;
    wire        id_ex_branch;
    wire [1:0]  id_ex_alu_op;
    wire [31:0] id_ex_pc, id_ex_read_data1, id_ex_read_data2, id_ex_imm32;
    wire [4:0]  id_ex_rs, id_ex_rt, id_ex_rd;
    wire [5:0]  id_ex_funct;

    //----------------------------------------------------------------
    // EX Stage wires
    //----------------------------------------------------------------
    wire [2:0]  alu_control;
    wire [31:0] alu_operand_b;
    wire [31:0] alu_result;
    wire        alu_zero;
    wire [4:0]  ex_write_reg;        // Output of reg_dst mux
    wire [31:0] branch_target;

    //----------------------------------------------------------------
    // EX/MEM Register wires
    //----------------------------------------------------------------
    wire        ex_mem_mem_to_reg, ex_mem_reg_write;
    wire        ex_mem_mem_read, ex_mem_mem_write;
    wire        ex_mem_branch, ex_mem_alu_zero;
    wire [31:0] ex_mem_alu_result, ex_mem_write_data;
    wire [4:0]  ex_mem_write_reg;
    wire [31:0] ex_mem_branch_target;

    //----------------------------------------------------------------
    // MEM Stage wires
    //----------------------------------------------------------------
    wire [31:0] mem_read_data;
    wire        take_branch;

    //----------------------------------------------------------------
    // MEM/WB Register wires
    //----------------------------------------------------------------
    wire        mem_wb_mem_to_reg, mem_wb_reg_write;
    wire [31:0] mem_wb_read_data, mem_wb_alu_result;
    wire [4:0]  mem_wb_write_reg;

    //----------------------------------------------------------------
    // WB Stage wires
    //----------------------------------------------------------------
    wire [31:0] wb_write_data;

    //================================================================
    // IF STAGE
    //================================================================

    // Branch taken: redirect PC to branch target, else PC+4
    assign take_branch = ex_mem_branch & ex_mem_alu_zero;
    assign pc_plus4    = pc_current + 32'd4;
    assign pc_next     = take_branch ? ex_mem_branch_target : pc_plus4;

    ProgramCounter pc_reg (
        .clk     (clk),
        .reset   (reset),
        .stall   (stall),
        .pc_next (pc_next),
        .pc      (pc_current)
    );

    InstructionMemory imem (
        .pc          (pc_current),
        .instruction (instruction_if)
    );

    IF_ID_Register if_id_reg (
        .clk             (clk),
        .reset           (reset),
        .stall           (stall),
        .flush           (take_branch),
        .pc_in           (pc_plus4),
        .instruction_in  (instruction_if),
        .pc_out          (if_id_pc),
        .instruction_out (if_id_instruction)
    );

    //================================================================
    // ID STAGE
    //================================================================

    // Decode instruction fields
    assign opcode = if_id_instruction[31:26];
    assign rs     = if_id_instruction[25:21];
    assign rt_id  = if_id_instruction[20:16];
    assign rd_id  = if_id_instruction[15:11];
    assign imm16  = if_id_instruction[15:0];
    assign funct  = if_id_instruction[5:0];

    ControlUnit cu (
        .opcode    (opcode),
        .reg_dst   (cu_reg_dst),
        .alu_src   (cu_alu_src),
        .mem_to_reg(cu_mem_to_reg),
        .reg_write (cu_reg_write),
        .mem_read  (cu_mem_read),
        .mem_write (cu_mem_write),
        .branch    (cu_branch),
        .alu_op    (cu_alu_op)
    );

    // Gate control signals when stalling — don't let a stalled
    // instruction propagate active control signals into ID/EX
    wire ctrl_reg_dst   = stall ? 1'b0 : cu_reg_dst;
    wire ctrl_alu_src   = stall ? 1'b0 : cu_alu_src;
    wire ctrl_mem_to_reg= stall ? 1'b0 : cu_mem_to_reg;
    wire ctrl_reg_write = stall ? 1'b0 : cu_reg_write;
    wire ctrl_mem_read  = stall ? 1'b0 : cu_mem_read;
    wire ctrl_mem_write = stall ? 1'b0 : cu_mem_write;
    wire ctrl_branch    = stall ? 1'b0 : cu_branch;
    wire [1:0] ctrl_alu_op = stall ? 2'b00 : cu_alu_op;

    RegisterFile regfile (
        .clk        (clk),
        .reg_write  (mem_wb_reg_write),
        .read_reg1  (rs),
        .read_reg2  (rt_id),
        .write_reg  (mem_wb_write_reg),
        .write_data (wb_write_data),
        .read_data1 (reg_read_data1),
        .read_data2 (reg_read_data2)
    );

    SignExtender sext (
        .imm16 (imm16),
        .imm32 (imm32)
    );

    HazardDetectionUnit hdu (
        .id_ex_mem_read  (id_ex_mem_read),
        .id_ex_reg_write (id_ex_reg_write),
        .id_ex_rt        (id_ex_rt),
        .id_ex_rd        (id_ex_rd),
        .if_id_rs        (rs),
        .if_id_rt        (rt_id),
        .stall           (stall),
        .id_ex_flush     (id_ex_flush)
    );

    ID_EX_Register id_ex_reg (
        .clk            (clk),
        .reset          (reset),
        .flush          (id_ex_flush),
        .reg_dst_in     (ctrl_reg_dst),
        .alu_src_in     (ctrl_alu_src),
        .mem_to_reg_in  (ctrl_mem_to_reg),
        .reg_write_in   (ctrl_reg_write),
        .mem_read_in    (ctrl_mem_read),
        .mem_write_in   (ctrl_mem_write),
        .branch_in      (ctrl_branch),
        .alu_op_in      (ctrl_alu_op),
        .pc_in          (if_id_pc),
        .read_data1_in  (reg_read_data1),
        .read_data2_in  (reg_read_data2),
        .imm32_in       (imm32),
        .rs_in          (rs),
        .rt_in          (rt_id),
        .rd_in          (rd_id),
        .funct_in       (funct),
        .reg_dst_out    (id_ex_reg_dst),
        .alu_src_out    (id_ex_alu_src),
        .mem_to_reg_out (id_ex_mem_to_reg),
        .reg_write_out  (id_ex_reg_write),
        .mem_read_out   (id_ex_mem_read),
        .mem_write_out  (id_ex_mem_write),
        .branch_out     (id_ex_branch),
        .alu_op_out     (id_ex_alu_op),
        .pc_out         (id_ex_pc),
        .read_data1_out (id_ex_read_data1),
        .read_data2_out (id_ex_read_data2),
        .imm32_out      (id_ex_imm32),
        .rs_out         (id_ex_rs),
        .rt_out         (id_ex_rt),
        .rd_out         (id_ex_rd),
        .funct_out      (id_ex_funct)
    );

    //================================================================
    // EX STAGE
    //================================================================

    // ALU control: decode alu_op + funct into 3-bit alu_control
    reg [2:0] alu_ctrl_reg;
    always @(*) begin
        case (id_ex_alu_op)
            2'b00: alu_ctrl_reg = 3'b010;  // ADD (LW, SW, ADDI)
            2'b01: alu_ctrl_reg = 3'b110;  // SUB (BEQ)
            2'b10: begin                   // R-type: use funct field
                case (id_ex_funct)
                    6'b100000: alu_ctrl_reg = 3'b010; // ADD
                    6'b100010: alu_ctrl_reg = 3'b110; // SUB
                    6'b100100: alu_ctrl_reg = 3'b000; // AND
                    6'b100101: alu_ctrl_reg = 3'b001; // OR
                    default:   alu_ctrl_reg = 3'b010;
                endcase
            end
            default: alu_ctrl_reg = 3'b010;
        endcase
    end
    assign alu_control = alu_ctrl_reg;

    // Mux: ALU second operand — register value or sign-extended immediate
    assign alu_operand_b = id_ex_alu_src ? id_ex_imm32 : id_ex_read_data2;

    // Mux: destination register — rd (R-type) or rt (I-type)
    assign ex_write_reg = id_ex_reg_dst ? id_ex_rd : id_ex_rt;

    // Branch target: PC+4 + (imm32 << 2)
    assign branch_target = id_ex_pc + {id_ex_imm32[29:0], 2'b00};

    ALU alu (
        .a           (id_ex_read_data1),
        .b           (alu_operand_b),
        .alu_control (alu_control),
        .result      (alu_result),
        .zero        (alu_zero)
    );

    EX_MEM_Register ex_mem_reg (
        .clk              (clk),
        .reset            (reset),
        .mem_to_reg_in    (id_ex_mem_to_reg),
        .reg_write_in     (id_ex_reg_write),
        .mem_read_in      (id_ex_mem_read),
        .mem_write_in     (id_ex_mem_write),
        .branch_in        (id_ex_branch),
        .alu_zero_in      (alu_zero),
        .alu_result_in    (alu_result),
        .write_data_in    (id_ex_read_data2),
        .write_reg_in     (ex_write_reg),
        .branch_target_in (branch_target),
        .mem_to_reg_out   (ex_mem_mem_to_reg),
        .reg_write_out    (ex_mem_reg_write),
        .mem_read_out     (ex_mem_mem_read),
        .mem_write_out    (ex_mem_mem_write),
        .branch_out       (ex_mem_branch),
        .alu_zero_out     (ex_mem_alu_zero),
        .alu_result_out   (ex_mem_alu_result),
        .write_data_out   (ex_mem_write_data),
        .write_reg_out    (ex_mem_write_reg),
        .branch_target_out(ex_mem_branch_target)
    );

    //================================================================
    // MEM STAGE
    //================================================================

    DataMemory dmem (
        .clk        (clk),
        .mem_read   (ex_mem_mem_read),
        .mem_write  (ex_mem_mem_write),
        .address    (ex_mem_alu_result),
        .write_data (ex_mem_write_data),
        .read_data  (mem_read_data)
    );

    MEM_WB_Register mem_wb_reg (
        .clk            (clk),
        .reset          (reset),
        .mem_to_reg_in  (ex_mem_mem_to_reg),
        .reg_write_in   (ex_mem_reg_write),
        .read_data_in   (mem_read_data),
        .alu_result_in  (ex_mem_alu_result),
        .write_reg_in   (ex_mem_write_reg),
        .mem_to_reg_out (mem_wb_mem_to_reg),
        .reg_write_out  (mem_wb_reg_write),
        .read_data_out  (mem_wb_read_data),
        .alu_result_out (mem_wb_alu_result),
        .write_reg_out  (mem_wb_write_reg)
    );

    //================================================================
    // WB STAGE
    //================================================================

    // Mux: write back ALU result or memory data
    assign wb_write_data = mem_wb_mem_to_reg ? mem_wb_read_data
                                              : mem_wb_alu_result;

endmodule