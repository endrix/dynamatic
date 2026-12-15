`timescale 1ns/1ps
// FloPoCo's single-precision multiplier of the VHDL route, 4 stages
// (FloatingPointMultiplier_32_2_783000 and the entities it instantiates,
// data/vhdl/support/flopoco_ip_cores.vhd, as GHDL binds them), translated
// from the VHDL source to Verilog entity for entity and signal for signal: a
// signal name's _cN is its pipeline stage, a register of stage N takes its
// _c(N-1) value under ce_N, and no register is reset (as in the VHDL). The
// significand product, FloPoCo's bit heap in the VHDL, is written with
// multiplies here, over the same stages (its module says how). Operands and
// result are FloPoCo's format: two exception bits, sign, exponent, fraction.

// The 24x24-bit product of the significands in 2 stages: the VHDL entity's
// bit heap (DSP blocks and LUT multipliers summed by compressors and a
// pipelined adder, the whole of it 2 stages deep) written as multiplies: X
// times each 17-bit slice of Y (2 slices, the last the bits left) at stage 0,
// the partial products registered at stage 1 and summed there, the sum
// registered at stage 2.
module IntMultiplier_24x24_48_Freq500_uid5 (
  input clk, input ce_1, input ce_2,
  input [23:0] X,
  input [23:0] Y,
  output [47:0] R
);
  wire [40:0] pp0_c0 = X * Y[16:0];
  wire [30:0] pp1_c0 = X * Y[23:17];
  reg [40:0] pp0_c1;
  reg [30:0] pp1_c1;
  wire [47:0] prod_c1 = {7'd0, pp0_c1} + {pp1_c1, 17'd0};
  reg [47:0] prod_c2;

  always @(posedge clk) begin
    if (ce_1) begin
      pp0_c1 <= pp0_c0;
      pp1_c1 <= pp1_c0;
    end
    if (ce_2) prod_c2 <= prod_c1;
  end

  assign R = prod_c2;
endmodule

// X + Y + Cin on 33 bits, pipelined as the VHDL: in chunks, each chunk summed
// at its stage with the carry of the one below. Pipeline depth 4 cycles
// (FloPoCo's target: Kintex7 at 500 MHz). FloPoCo operator by Bogdan Pasca,
// Florent de Dinechin (2008-2016).
module IntAdder_33_Freq500_uid333 (
  input clk, input ce_1, input ce_2, input ce_3, input ce_4,
  input [32:0] X,
  input [32:0] Y,
  input Cin,
  output [32:0] R
);
  wire Cin_1_c3;
  reg Cin_1_c4;
  wire [33:0] X_1_c2;
  reg [33:0] X_1_c3, X_1_c4;
  wire [33:0] Y_1_c0;
  reg [33:0] Y_1_c1, Y_1_c2, Y_1_c3, Y_1_c4;
  wire [33:0] S_1_c4;
  wire [32:0] R_1_c4;
  assign Cin_1_c3 = Cin;
  assign X_1_c2 = {1'b0, X};
  assign Y_1_c0 = {1'b0, Y};
  assign S_1_c4 = X_1_c4 + Y_1_c4 + {33'b0, Cin_1_c4};
  assign R_1_c4 = S_1_c4[32:0];
  assign R = R_1_c4;

  always @(posedge clk) begin
    if (ce_1) begin
      Y_1_c1 <= Y_1_c0;
    end
    if (ce_2) begin
      Y_1_c2 <= Y_1_c1;
    end
    if (ce_3) begin
      X_1_c3 <= X_1_c2;
      Y_1_c3 <= Y_1_c2;
    end
    if (ce_4) begin
      Cin_1_c4 <= Cin_1_c3;
      X_1_c4 <= X_1_c3;
      Y_1_c4 <= Y_1_c3;
    end
  end
endmodule

// X * Y, rounded to nearest even. Pipeline depth 4 cycles (FloPoCo's target:
// Kintex7 at 500 MHz). FloPoCo operator by Bogdan Pasca, Florent de Dinechin
// 2008-2021.
module FloatingPointMultiplier_32_2_783000 (
  input clk, input ce_1, input ce_2, input ce_3, input ce_4,
  input [33:0] X,
  input [33:0] Y,
  output [33:0] R
);
  wire sign_c0;
  reg sign_c1, sign_c2, sign_c3, sign_c4;
  wire [7:0] expX_c0;
  wire [7:0] expY_c0;
  wire [9:0] expSumPreSub_c0;
  reg [9:0] expSumPreSub_c1;
  wire [9:0] bias_c0;
  reg [9:0] bias_c1;
  wire [9:0] expSum_c1;
  reg [9:0] expSum_c2;
  wire [23:0] sigX_c0;
  wire [23:0] sigY_c0;
  wire [47:0] sigProd_c2;
  wire [3:0] excSel_c0;
  reg [1:0] exc_c0, exc_c1, exc_c2, exc_c3, exc_c4;
  wire norm_c2;
  wire [9:0] expPostNorm_c2;
  wire [47:0] sigProdExt_c2;
  reg [47:0] sigProdExt_c3;
  wire [32:0] expSig_c2;
  wire sticky_c2;
  reg sticky_c3;
  wire guard_c3;
  wire round_c3;
  wire [32:0] expSigPostRound_c4;
  reg [1:0] excPostNorm_c4;
  wire [1:0] finalExc_c4;
  assign sign_c0 = X[31] ^ Y[31];
  assign expX_c0 = X[30:23];
  assign expY_c0 = Y[30:23];
  assign expSumPreSub_c0 = ({2'b00, expX_c0}) + ({2'b00, expY_c0});
  assign bias_c0 = 10'd127;
  assign expSum_c1 = expSumPreSub_c1 - bias_c1;
  assign sigX_c0 = {1'b1, X[22:0]};
  assign sigY_c0 = {1'b1, Y[22:0]};
  IntMultiplier_24x24_48_Freq500_uid5 SignificandMultiplication (
    .clk(clk), .ce_1(ce_1), .ce_2(ce_2),
    .X(sigX_c0),
    .Y(sigY_c0),
    .R(sigProd_c2)
  );
  assign excSel_c0 = {X[33:32], Y[33:32]};
  always @(*) begin
    case (excSel_c0)
      4'b0000, 4'b0001, 4'b0100: exc_c0 = 2'b00;
      4'b0101: exc_c0 = 2'b01;
      4'b0110, 4'b1001, 4'b1010: exc_c0 = 2'b10;
      default: exc_c0 = 2'b11;
    endcase
  end
  assign norm_c2 = sigProd_c2[47];
  // exponent update
  assign expPostNorm_c2 = expSum_c2 + ({9'b0, norm_c2});
  // significand normalization shift
  assign sigProdExt_c2 = (norm_c2 == 1'b1) ? {sigProd_c2[46:0], 1'b0} : {sigProd_c2[45:0], 2'b00};
  assign expSig_c2 = {expPostNorm_c2, sigProdExt_c2[47:25]};
  assign sticky_c2 = sigProdExt_c2[24];
  assign guard_c3 = (sigProdExt_c3[23:0] == 24'b0) ? 1'b0 : 1'b1;
  assign round_c3 = sticky_c3 & ((guard_c3 & (~(sigProdExt_c3[25]))) | (sigProdExt_c3[25]));
  IntAdder_33_Freq500_uid333 RoundingAdder (
    .clk(clk), .ce_1(ce_1), .ce_2(ce_2), .ce_3(ce_3), .ce_4(ce_4),
    .Cin(round_c3),
    .X(expSig_c2),
    .Y(33'b0),
    .R(expSigPostRound_c4)
  );
  always @(*) begin
    case (expSigPostRound_c4[32:31])
      2'b00: excPostNorm_c4 = 2'b01;
      2'b01: excPostNorm_c4 = 2'b10;
      2'b11, 2'b10: excPostNorm_c4 = 2'b00;
      default: excPostNorm_c4 = 2'b11;
    endcase
  end
  assign finalExc_c4 = ((exc_c4 == 2'b11) || (exc_c4 == 2'b10) || (exc_c4 == 2'b00)) ? exc_c4 : excPostNorm_c4;
  assign R = {finalExc_c4, sign_c4, expSigPostRound_c4[30:0]};

  always @(posedge clk) begin
    if (ce_1) begin
      sign_c1 <= sign_c0;
      expSumPreSub_c1 <= expSumPreSub_c0;
      bias_c1 <= bias_c0;
      exc_c1 <= exc_c0;
    end
    if (ce_2) begin
      sign_c2 <= sign_c1;
      expSum_c2 <= expSum_c1;
      exc_c2 <= exc_c1;
    end
    if (ce_3) begin
      sign_c3 <= sign_c2;
      exc_c3 <= exc_c2;
      sigProdExt_c3 <= sigProdExt_c2;
      sticky_c3 <= sticky_c2;
    end
    if (ce_4) begin
      sign_c4 <= sign_c3;
      exc_c4 <= exc_c3;
    end
  end
endmodule
