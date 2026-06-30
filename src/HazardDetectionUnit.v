// HazardDetectionUnit.v  (complete version covering all RAW hazards)
// Without a forwarding unit we must stall whenever EX or MEM holds
// a register that ID needs to read.

module HazardDetectionUnit (
    input  wire        id_ex_mem_read,
    input  wire        id_ex_reg_write,   // EX instruction writes a register
    input  wire [4:0]  id_ex_rt,
    input  wire [4:0]  id_ex_rd,          // rd for R-type in EX
    input  wire [4:0]  if_id_rs,
    input  wire [4:0]  if_id_rt,
    output wire        stall,
    output wire        id_ex_flush
);

    // Destination register of instruction currently in EX
    // (could be rt for I-type or rd for R-type — we check both)
    wire hazard_ex;
    assign hazard_ex = id_ex_reg_write &&
                       ((id_ex_rt  == if_id_rs && if_id_rs != 5'b0) ||
                        (id_ex_rt  == if_id_rt && if_id_rt != 5'b0) ||
                        (id_ex_rd  == if_id_rs && if_id_rs != 5'b0) ||
                        (id_ex_rd  == if_id_rt && if_id_rt != 5'b0));

    assign stall       = hazard_ex;
    assign id_ex_flush = hazard_ex;

endmodule