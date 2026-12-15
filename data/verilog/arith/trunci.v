`timescale 1ns/1ps
module trunci #(
  parameter INPUT_TYPE = 32,
  parameter OUTPUT_TYPE = 32
)(
  // inputs
  input  clk,
  input  rst,
  input  [INPUT_TYPE - 1 : 0] ins,
  input  ins_valid,
  input  outs_ready,
  // outputs
  output [OUTPUT_TYPE - 1 : 0] outs,
  output outs_valid,
  output ins_ready
);

  assign outs = ins[OUTPUT_TYPE - 1 : 0];
  assign outs_valid = ins_valid;
  // the handshake forwarded, as the VHDL unit's
  // (data/vhdl/handshake/generic/handshake_trunci.vhd): ready is the
  // output's ready, not also "ready while nothing is offered"
  assign ins_ready = outs_ready;

endmodule