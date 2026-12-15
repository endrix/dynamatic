`timescale 1ns/1ps
// control_merge: a merge of SIZE data channels that also says which input it
// took: the arbiter (handshake_merge without its slot, TEHB = 0), a slot
// (tehb) that cuts ready and holds the data above the index, and a fork of
// the token to the output and the index channels. The VHDL generic entity's
// structure (data/vhdl/handshake/generic/handshake_control_merge.vhd), unit
// for unit. Channels with extra signals take the generator.
module control_merge #(
  parameter SIZE = 2,
  parameter DATA_TYPE = 32,
  parameter INDEX_TYPE = 1
)(
  input  clk,
  input  rst,
  // Input Channels
  input  [SIZE * (DATA_TYPE) - 1 : 0] ins,
  input  [SIZE - 1 : 0] ins_valid,
  output [SIZE - 1 : 0] ins_ready,
  // Data Output Channel
  output [DATA_TYPE - 1 : 0] outs,
  output outs_valid,
  input  outs_ready,
  // Index Output Channel
  output [INDEX_TYPE - 1 : 0] index,
  output index_valid,
  input  index_ready
);
  wire [DATA_TYPE - 1 : 0] merge_outs;
  wire merge_outs_valid;
  wire buf_ins_ready, buf_outs_valid;
  wire fork_ins_ready;
  // the slot holds the data above the index
  wire [DATA_TYPE + INDEX_TYPE - 1 : 0] buf_ins, buf_outs;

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

  handshake_merge #(
    .SIZE(SIZE),
    .DATA_TYPE(DATA_TYPE),
    .TEHB(0)
  ) merge_ins (
    .clk        (clk             ),
    .rst        (rst             ),
    .ins        (ins             ),
    .ins_valid  (ins_valid       ),
    .ins_ready  (ins_ready       ),
    .outs       (merge_outs      ),
    .outs_valid (merge_outs_valid),
    .outs_ready (buf_ins_ready   )
  );

  assign buf_ins = {merge_outs, index_internal};
  tehb #(
    .DATA_TYPE(DATA_TYPE + INDEX_TYPE)
  ) slot (
    .clk        (clk             ),
    .rst        (rst             ),
    .ins        (buf_ins         ),
    .ins_valid  (merge_outs_valid),
    .ins_ready  (buf_ins_ready   ),
    .outs       (buf_outs        ),
    .outs_valid (buf_outs_valid  ),
    .outs_ready (fork_ins_ready  )
  );
  assign index = buf_outs[INDEX_TYPE - 1 : 0];
  assign outs  = buf_outs[DATA_TYPE + INDEX_TYPE - 1 : INDEX_TYPE];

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
