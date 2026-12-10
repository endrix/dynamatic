`timescale 1ns/1ps
// The product of no latency: the low DATA_TYPE bits of lhs * rhs on the
// operands' wires, the two operands joined -- what an unbundle of each
// operand, a join of their controls, a raw multiplication and a bundle of
// the join and the product compute, as one unit. The low bits of a product
// do not depend on the operands' sign. The same unit the VHDL generator
// writes for IMPL = "comb" (tools/unit-generators/vhdl/generators/handshake/
// muli.py).
module muli_comb #(
  parameter DATA_TYPE = 32
)(
  // inputs
  input  clk,
  input  rst,
  input  [DATA_TYPE - 1 : 0] lhs,
  input  lhs_valid,
  input  [DATA_TYPE - 1 : 0] rhs,
  input  rhs_valid,
  input  result_ready,
  // outputs
  output [DATA_TYPE - 1 : 0] result,
  output result_valid,
  output lhs_ready,
  output rhs_ready
);

  join_type #(
    .SIZE(2)
  ) join_inputs (
    .ins_valid  ({rhs_valid, lhs_valid}),
    .outs_ready (result_ready             ),
    .ins_ready  ({rhs_ready, lhs_ready}  ),
    .outs_valid (result_valid             )
  );

  assign result = lhs * rhs;

endmodule
