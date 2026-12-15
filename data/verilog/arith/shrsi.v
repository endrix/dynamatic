`timescale 1ns/1ps
// shrsi: the arithmetic right shift of lhs by the low DATA_TYPE - 1 bits of rhs, as the VHDL
// unit (data/vhdl/handshake/generic/handshake_shrsi.vhd) reads the amount:
// shift_right(signed(lhs), ...) by to_integer('0' & rhs(DATA_TYPE - 2 downto 0)), an integer, so
// of 31 bits at most (a VHDL natural; GHDL keeps its low 31 bits).
module shrsi #(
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
  // the bits of rhs that make the amount
  localparam AMOUNT_BITS = (DATA_TYPE - 1 > 31) ? 31 : DATA_TYPE - 1;

  join_type #(
    .SIZE(2)
  ) join_inputs (
    .ins_valid  ({rhs_valid, lhs_valid}),
    .outs_ready (result_ready),
    .ins_ready  ({rhs_ready, lhs_ready}),
    .outs_valid (result_valid)
  );

  wire signed [DATA_TYPE - 1 : 0] signed_lhs = lhs;

  generate
    if (AMOUNT_BITS == 0) begin : g_none
      assign result = lhs;
    end else begin : g_shift
      wire [AMOUNT_BITS - 1 : 0] amount = rhs[AMOUNT_BITS - 1 : 0];
      assign result = signed_lhs >>> amount;
    end
  endgenerate

endmodule
