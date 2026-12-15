`timescale 1ns/1ps
// blocker: the first input's data, passed when every input is valid: a join
// of the SIZE inputs whose output carries input 0. The VHDL generic entity's
// logic (data/vhdl/handshake/generic/handshake_blocker.vhd).
module blocker #(
  parameter SIZE = 2,
  parameter DATA_TYPE = 32
)(
  input  clk,
  input  rst,
  // input channels
  input  [SIZE * DATA_TYPE - 1 : 0] ins,
  input  [SIZE - 1 : 0] ins_valid,
  output [SIZE - 1 : 0] ins_ready,
  // output channel
  output [DATA_TYPE - 1 : 0] outs,
  output outs_valid,
  input  outs_ready
);
  join_type #(.SIZE(SIZE)) join_inputs (
    .ins_valid  (ins_valid),
    .outs_ready (outs_ready),
    .ins_ready  (ins_ready),
    .outs_valid (outs_valid)
  );
  assign outs = ins[DATA_TYPE - 1 : 0];
endmodule
