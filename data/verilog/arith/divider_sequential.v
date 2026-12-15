`timescale 1ns/1ps
// The four integer division units (divui, divsi, remui, remsi) as one
// division at a time on one register set: the restoring long division of the
// Vitis IP, a shifted remainder minus the divisor, stepped DATA_TYPE times.
// After the last step the dividend register holds the quotient and the
// remainder register the remainder, so the four units are this one iteration
// and differ only in which register leaves and in what the signs do. The
// operands are joined and taken when the unit is idle and no result is
// waiting; the result is held until it is taken, DATA_TYPE + 1 cycles after
// the operands.
//
// A signed unit divides the magnitudes: each operand is negated on the way
// in when it is negative and the result on the way out when it should be,
// the quotient when the operands' signs differ and the remainder when the
// dividend is negative (the quotient truncates toward zero, the remainder
// takes the dividend's sign). A zero divisor never borrows: the unsigned
// quotient is all ones and the unsigned remainder the dividend.
//
// The VHDL unit's (data/vhdl/handshake/generic/handshake_divider_sequential.vhd)
// core, register for register, and its four architectures as four modules
// (the `arch-name` of each entry in the RTL configuration).
module divider_sequential_core #(
  parameter DATA_TYPE = 32,
  parameter IS_SIGNED = 0, // the operands and the result are two's complement
  parameter REMAINDER = 0  // the remainder leaves, not the quotient
)(
  input  clk,
  input  rst,
  input  [DATA_TYPE - 1 : 0] lhs,
  input  lhs_valid,
  output lhs_ready,
  input  [DATA_TYPE - 1 : 0] rhs,
  input  rhs_valid,
  output rhs_ready,
  output [DATA_TYPE - 1 : 0] result,
  output result_valid,
  input  result_ready
);
  localparam COUNT_WIDTH = $clog2(DATA_TYPE + 1);

  wire join_valid, idle, accept;
  reg busy, done, negate;
  reg [COUNT_WIDTH - 1 : 0] count;
  reg [DATA_TYPE - 1 : 0] dividend, divisor, remd;
  wire [DATA_TYPE - 1 : 0] comb, lhs_mag, rhs_mag, leaving;
  wire [DATA_TYPE : 0] cal;

  // the operands are taken together, when nothing is running and no result
  // is waiting (or it goes this cycle)
  assign idle = (~busy) & ((~done) | result_ready);
  join_type #(.SIZE(2)) join_inputs (
    .ins_valid  ({rhs_valid, lhs_valid}),
    .outs_ready (idle),
    .ins_ready  ({rhs_ready, lhs_ready}),
    .outs_valid (join_valid)
  );
  assign accept = join_valid & idle;

  // signed: the magnitudes go into the iteration
  generate
    if (IS_SIGNED) begin : g_magnitudes
      assign lhs_mag = lhs[DATA_TYPE - 1] ? (~lhs) + 1'b1 : lhs;
      assign rhs_mag = rhs[DATA_TYPE - 1] ? (~rhs) + 1'b1 : rhs;
    end else begin : g_operands
      assign lhs_mag = lhs;
      assign rhs_mag = rhs;
    end
  endgenerate

  // one restoring step: the remainder shifted left one place with the
  // dividend's top bit shifted in (the low DATA_TYPE bits of the pair, so
  // that DATA_TYPE = 1 elaborates too), minus the divisor
  wire [DATA_TYPE : 0] shifted = {remd, dividend[DATA_TYPE - 1]};
  assign comb = shifted[DATA_TYPE - 1 : 0];
  assign cal = {1'b0, comb} - {1'b0, divisor};
  // the dividend register shifted left one place with the quotient bit in
  wire [DATA_TYPE : 0] quotient_shift = {dividend, ~cal[DATA_TYPE]};

  always @(posedge clk) begin
    if (rst) begin
      busy  <= 1'b0;
      done  <= 1'b0;
      count <= {COUNT_WIDTH{1'b0}};
    end else begin
      if (done && result_ready)
        done <= 1'b0;
      if (accept) begin
        dividend <= lhs_mag;
        divisor  <= rhs_mag;
        remd     <= {DATA_TYPE{1'b0}};
        count    <= {COUNT_WIDTH{1'b0}};
        busy     <= 1'b1;
        if (IS_SIGNED) begin
          if (REMAINDER)
            negate <= lhs[DATA_TYPE - 1];
          else
            negate <= lhs[DATA_TYPE - 1] ^ rhs[DATA_TYPE - 1];
        end
      end else if (busy) begin
        // the quotient bit shifts in from the right; after DATA_TYPE steps
        // the dividend register holds the quotient
        dividend <= quotient_shift[DATA_TYPE - 1 : 0];
        if (cal[DATA_TYPE])
          remd <= comb;
        else
          remd <= cal[DATA_TYPE - 1 : 0];
        if (count == DATA_TYPE - 1) begin
          busy <= 1'b0;
          done <= 1'b1;
        end
        count <= count + 1'b1;
      end
    end
  end

  assign leaving = REMAINDER ? remd : dividend;
  // signed: the result is negated on the way out when the operands' signs
  // differ (quotient) or the dividend is negative (remainder)
  generate
    if (IS_SIGNED) begin : g_signed_result
      assign result = negate ? (~leaving) + 1'b1 : leaving;
    end else begin : g_result
      assign result = leaving;
    end
  endgenerate
  assign result_valid = done;
endmodule

// the unsigned quotient
module divui_sequential #(
  parameter DATA_TYPE = 32
)(
  input  clk,
  input  rst,
  input  [DATA_TYPE - 1 : 0] lhs,
  input  lhs_valid,
  output lhs_ready,
  input  [DATA_TYPE - 1 : 0] rhs,
  input  rhs_valid,
  output rhs_ready,
  output [DATA_TYPE - 1 : 0] result,
  output result_valid,
  input  result_ready
);
  divider_sequential_core #(.DATA_TYPE(DATA_TYPE), .IS_SIGNED(0), .REMAINDER(0)) core (
    .clk(clk), .rst(rst),
    .lhs(lhs), .lhs_valid(lhs_valid), .lhs_ready(lhs_ready),
    .rhs(rhs), .rhs_valid(rhs_valid), .rhs_ready(rhs_ready),
    .result(result), .result_valid(result_valid), .result_ready(result_ready)
  );
endmodule

// the signed quotient
module divsi_sequential #(
  parameter DATA_TYPE = 32
)(
  input  clk,
  input  rst,
  input  [DATA_TYPE - 1 : 0] lhs,
  input  lhs_valid,
  output lhs_ready,
  input  [DATA_TYPE - 1 : 0] rhs,
  input  rhs_valid,
  output rhs_ready,
  output [DATA_TYPE - 1 : 0] result,
  output result_valid,
  input  result_ready
);
  divider_sequential_core #(.DATA_TYPE(DATA_TYPE), .IS_SIGNED(1), .REMAINDER(0)) core (
    .clk(clk), .rst(rst),
    .lhs(lhs), .lhs_valid(lhs_valid), .lhs_ready(lhs_ready),
    .rhs(rhs), .rhs_valid(rhs_valid), .rhs_ready(rhs_ready),
    .result(result), .result_valid(result_valid), .result_ready(result_ready)
  );
endmodule

// the unsigned remainder
module remui_sequential #(
  parameter DATA_TYPE = 32
)(
  input  clk,
  input  rst,
  input  [DATA_TYPE - 1 : 0] lhs,
  input  lhs_valid,
  output lhs_ready,
  input  [DATA_TYPE - 1 : 0] rhs,
  input  rhs_valid,
  output rhs_ready,
  output [DATA_TYPE - 1 : 0] result,
  output result_valid,
  input  result_ready
);
  divider_sequential_core #(.DATA_TYPE(DATA_TYPE), .IS_SIGNED(0), .REMAINDER(1)) core (
    .clk(clk), .rst(rst),
    .lhs(lhs), .lhs_valid(lhs_valid), .lhs_ready(lhs_ready),
    .rhs(rhs), .rhs_valid(rhs_valid), .rhs_ready(rhs_ready),
    .result(result), .result_valid(result_valid), .result_ready(result_ready)
  );
endmodule

// the signed remainder
module remsi_sequential #(
  parameter DATA_TYPE = 32
)(
  input  clk,
  input  rst,
  input  [DATA_TYPE - 1 : 0] lhs,
  input  lhs_valid,
  output lhs_ready,
  input  [DATA_TYPE - 1 : 0] rhs,
  input  rhs_valid,
  output rhs_ready,
  output [DATA_TYPE - 1 : 0] result,
  output result_valid,
  input  result_ready
);
  divider_sequential_core #(.DATA_TYPE(DATA_TYPE), .IS_SIGNED(1), .REMAINDER(1)) core (
    .clk(clk), .rst(rst),
    .lhs(lhs), .lhs_valid(lhs_valid), .lhs_ready(lhs_ready),
    .rhs(rhs), .rhs_valid(rhs_valid), .rhs_ready(rhs_ready),
    .result(result), .result_valid(result_valid), .result_ready(result_ready)
  );
endmodule
