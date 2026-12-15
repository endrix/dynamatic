`timescale 1ns/1ps
// bitcast on raw wires: the same bits read as another type of the same width
// (an integer as a float, a float as an integer); no valid, no ready, no
// logic: the wire itself. clk and rst are ports because every instance is
// handed them; nothing here reads them.
module arith_bitcast #(
  parameter DATA_WIDTH = 32
)(
  input  clk,
  input  rst,
  input  [DATA_WIDTH - 1 : 0] ins,
  output [DATA_WIDTH - 1 : 0] outs
);
  assign outs = ins;
endmodule
