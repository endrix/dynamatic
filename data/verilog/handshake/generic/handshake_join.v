`timescale 1ns/1ps
// handshake_join: the join of SIZE control channels, with a clock and a
// reset it does not use. The output is valid when every input is; an input
// is ready when every other input is valid and the output is ready. The VHDL
// generic entity's logic (data/vhdl/handshake/generic/handshake_join.vhd):
// the support join (join_type).
module handshake_join #(
  parameter SIZE = 2
)(
  input  clk,
  input  rst,
  input  [SIZE - 1 : 0] ins_valid,
  output [SIZE - 1 : 0] ins_ready,
  output outs_valid,
  input  outs_ready
);
  join_type #(.SIZE(SIZE)) join_inputs (
    .ins_valid  (ins_valid),
    .outs_ready (outs_ready),
    .outs_valid (outs_valid),
    .ins_ready  (ins_ready)
  );
endmodule
