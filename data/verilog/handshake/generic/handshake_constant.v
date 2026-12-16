`timescale 1ns/1ps
// handshake_constant: VALUE on every token, as many as the control channel
// brings. VALUE is the constant as a sized binary literal of DATA_WIDTH bits
// (export-rtl writes the VHDL generic's bit string as <DATA_WIDTH>'b<bits>),
// driven as it is. The VHDL generic entity's logic
// (data/vhdl/handshake/generic/handshake_constant.vhd).
module handshake_constant #(
  parameter VALUE = 1'b0,
  parameter DATA_WIDTH = 1
)(
  input  clk,
  input  rst,
  input  ctrl_valid,
  output ctrl_ready,
  output [DATA_WIDTH - 1 : 0] outs,
  output outs_valid,
  input  outs_ready
);
  assign outs       = VALUE;
  assign outs_valid = ctrl_valid;
  assign ctrl_ready = outs_ready;
endmodule
