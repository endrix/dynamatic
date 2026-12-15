`timescale 1ns/1ps
// handshake_constant: VALUE on every token, as many as the control channel
// brings. VALUE is the bits as a string of DATA_WIDTH characters '0' and '1',
// the most significant first (the VHDL generic's bit string, which export-rtl
// writes as a string literal): character i from the end is bit i. The VHDL
// generic entity's logic (data/vhdl/handshake/generic/handshake_constant.vhd).
module handshake_constant #(
  parameter VALUE = "0",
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
  genvar i;
  generate
    for (i = 0; i < DATA_WIDTH; i = i + 1) begin : g_bits
      assign outs[i] = (VALUE[8 * i +: 8] == "1");
    end
  endgenerate
  assign outs_valid = ctrl_valid;
  assign ctrl_ready = outs_ready;
endmodule
