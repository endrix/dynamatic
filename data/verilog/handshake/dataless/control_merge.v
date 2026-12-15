`timescale 1ns/1ps
// control_merge_dataless: a merge of SIZE control channels that also says
// which input it took: the arbiter (handshake_merge_dataless without its
// slot, TEHB = 0), a slot (tehb) that cuts ready and holds the index, and a
// fork of the token to the output and the index channels. The VHDL generic
// entity's structure (data/vhdl/handshake/generic/
// handshake_control_merge_dataless.vhd), unit for unit.
module control_merge_dataless #(
  parameter SIZE = 2,
  parameter INDEX_TYPE = 1
)(
  input  clk,
  input  rst,
  // Input Channels
  input  [SIZE - 1 : 0] ins_valid,
  output [SIZE - 1 : 0] ins_ready,
  // Data Output Channel
  output outs_valid,
  input  outs_ready,
  // Index output Channel
  output [INDEX_TYPE - 1 : 0] index,
  output index_valid,
  input  index_ready
);
  wire merge_outs_valid;
  wire buf_ins_ready, buf_outs_valid;
  wire fork_ins_ready;

  // the index of the first valid input
  reg [INDEX_TYPE - 1 : 0] index_internal;
  integer i;
  reg found;
  always @(*) begin
    index_internal = {INDEX_TYPE{1'b0}};
    found = 1'b0;
    for (i = 0; i < SIZE; i = i + 1) begin
      if (!found && ins_valid[i]) begin
        index_internal = i[INDEX_TYPE - 1 : 0];
        found = 1'b1;
      end
    end
  end

  handshake_merge_dataless #(
    .SIZE(SIZE),
    .TEHB(0)
  ) merge_ins (
    .clk        (clk             ),
    .rst        (rst             ),
    .ins_valid  (ins_valid       ),
    .ins_ready  (ins_ready       ),
    .outs_valid (merge_outs_valid),
    .outs_ready (buf_ins_ready   )
  );

  tehb #(
    .DATA_TYPE(INDEX_TYPE)
  ) slot (
    .clk        (clk             ),
    .rst        (rst             ),
    .ins        (index_internal  ),
    .ins_valid  (merge_outs_valid),
    .ins_ready  (buf_ins_ready   ),
    .outs       (index           ),
    .outs_valid (buf_outs_valid  ),
    .outs_ready (fork_ins_ready  )
  );

  fork_dataless #(
    .SIZE(2)
  ) fork_valid (
    .clk        (clk                      ),
    .rst        (rst                      ),
    .ins_valid  (buf_outs_valid           ),
    .ins_ready  (fork_ins_ready           ),
    .outs_valid ({index_valid, outs_valid}),
    .outs_ready ({index_ready, outs_ready})
  );

endmodule
