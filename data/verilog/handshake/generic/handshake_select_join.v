`timescale 1ns/1ps
// handshake_select_join: the select that takes its three inputs together
// (hw.parameters ANTITOKENS = 0): a join of the condition and both values,
// and the value the condition chooses. It keeps no antitoken and no
// register. The VHDL generic entity's logic
// (data/vhdl/handshake/generic/handshake_select_join.vhd).
module handshake_select_join #(
  parameter DATA_TYPE = 32
)(
  input  clk,
  input  rst,
  input  [0 : 0] condition,
  input  condition_valid,
  output condition_ready,
  input  [DATA_TYPE - 1 : 0] trueValue,
  input  trueValue_valid,
  output trueValue_ready,
  input  [DATA_TYPE - 1 : 0] falseValue,
  input  falseValue_valid,
  output falseValue_ready,
  output [DATA_TYPE - 1 : 0] result,
  output result_valid,
  input  result_ready
);
  assign result_valid     = condition_valid & trueValue_valid & falseValue_valid;
  assign condition_ready  = trueValue_valid & falseValue_valid & result_ready;
  assign trueValue_ready  = condition_valid & falseValue_valid & result_ready;
  assign falseValue_ready = condition_valid & trueValue_valid & result_ready;
  assign result = condition[0] ? trueValue : falseValue;
endmodule
