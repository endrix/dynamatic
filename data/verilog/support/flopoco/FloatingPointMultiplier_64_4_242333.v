`timescale 1ns/1ps
// FloPoCo's double-precision multiplier of the VHDL route, 3 stages
// (FloatingPointMultiplier_64_4_242333 and the entities it instantiates,
// data/vhdl/support/flopoco_ip_cores.vhd, as GHDL binds them), translated
// from the VHDL source to Verilog entity for entity and signal for signal: a
// signal name's _cN is its pipeline stage, a register of stage N takes its
// _c(N-1) value under ce_N, and no register is reset (as in the VHDL). The
// significand product, FloPoCo's bit heap in the VHDL, is written with
// multiplies here, over the same stages (its module says how). Operands and
// result are FloPoCo's format: two exception bits, sign, exponent, fraction.

// The 53x53-bit product of the significands in 2 stages: the VHDL entity's
// bit heap (DSP blocks and LUT multipliers summed by compressors and a
// pipelined adder, the whole of it 2 stages deep) written as multiplies: X
// times each 17-bit slice of Y (4 slices, the last the bits left) at stage 0,
// the partial products registered at stage 1 and summed there, the sum
// registered at stage 2.
module IntMultiplier_53x53_106_Freq300_uid5 (
  input clk, input ce_1, input ce_2,
  input [52:0] X,
  input [52:0] Y,
  output [105:0] R
);
  wire [69:0] pp0_c0 = X * Y[16:0];
  wire [69:0] pp1_c0 = X * Y[33:17];
  wire [69:0] pp2_c0 = X * Y[50:34];
  wire [54:0] pp3_c0 = X * Y[52:51];
  reg [69:0] pp0_c1;
  reg [69:0] pp1_c1;
  reg [69:0] pp2_c1;
  reg [54:0] pp3_c1;
  wire [105:0] prod_c1 = {36'd0, pp0_c1} + {19'd0, pp1_c1, 17'd0} + {2'd0, pp2_c1, 34'd0} + {pp3_c1, 51'd0};
  reg [105:0] prod_c2;

  always @(posedge clk) begin
    if (ce_1) begin
      pp0_c1 <= pp0_c0;
      pp1_c1 <= pp1_c0;
      pp2_c1 <= pp2_c0;
      pp3_c1 <= pp3_c0;
    end
    if (ce_2) prod_c2 <= prod_c1;
  end

  assign R = prod_c2;
endmodule

// X + Y + Cin on 65 bits, pipelined as the VHDL: in chunks, each chunk summed
// at its stage with the carry of the one below. Pipeline depth 3 cycles
// (FloPoCo's target: Kintex7 at 300 MHz). FloPoCo operator by Bogdan Pasca,
// Florent de Dinechin (2008-2016).
module IntAdder_65_Freq300_uid975 (
  input clk, input ce_1, input ce_2, input ce_3,
  input [64:0] X,
  input [64:0] Y,
  input Cin,
  output [64:0] R
);
  wire Cin_1_c2;
  reg Cin_1_c3;
  wire [65:0] X_1_c2;
  reg [65:0] X_1_c3;
  wire [65:0] Y_1_c0;
  reg [65:0] Y_1_c1, Y_1_c2, Y_1_c3;
  wire [65:0] S_1_c3;
  wire [64:0] R_1_c3;
  assign Cin_1_c2 = Cin;
  assign X_1_c2 = {1'b0, X};
  assign Y_1_c0 = {1'b0, Y};
  assign S_1_c3 = X_1_c3 + Y_1_c3 + {65'b0, Cin_1_c3};
  assign R_1_c3 = S_1_c3[64:0];
  assign R = R_1_c3;

  always @(posedge clk) begin
    if (ce_1) begin
      Y_1_c1 <= Y_1_c0;
    end
    if (ce_2) begin
      Y_1_c2 <= Y_1_c1;
    end
    if (ce_3) begin
      Cin_1_c3 <= Cin_1_c2;
      X_1_c3 <= X_1_c2;
      Y_1_c3 <= Y_1_c2;
    end
  end
endmodule

// X * Y, rounded to nearest even. Pipeline depth 3 cycles (FloPoCo's target:
// Kintex7 at 300 MHz). FloPoCo operator by Bogdan Pasca, Florent de Dinechin
// 2008-2021.
module FloatingPointMultiplier_64_4_242333 (
  input clk, input ce_1, input ce_2, input ce_3,
  input [65:0] X,
  input [65:0] Y,
  output [65:0] R
);
  wire sign_c0;
  reg sign_c1, sign_c2, sign_c3;
  wire [10:0] expX_c0;
  wire [10:0] expY_c0;
  wire [12:0] expSumPreSub_c0;
  wire [12:0] bias_c0;
  wire [12:0] expSum_c0;
  reg [12:0] expSum_c1, expSum_c2;
  wire [52:0] sigX_c0;
  wire [52:0] sigY_c0;
  wire [105:0] sigProd_c2;
  wire [3:0] excSel_c0;
  reg [1:0] exc_c0, exc_c1, exc_c2, exc_c3;
  wire norm_c2;
  wire [12:0] expPostNorm_c2;
  wire [105:0] sigProdExt_c2;
  wire [64:0] expSig_c2;
  wire sticky_c2;
  wire guard_c2;
  wire round_c2;
  wire [64:0] expSigPostRound_c3;
  reg [1:0] excPostNorm_c3;
  wire [1:0] finalExc_c3;
  assign sign_c0 = X[63] ^ Y[63];
  assign expX_c0 = X[62:52];
  assign expY_c0 = Y[62:52];
  assign expSumPreSub_c0 = ({2'b00, expX_c0}) + ({2'b00, expY_c0});
  assign bias_c0 = 13'd1023;
  assign expSum_c0 = expSumPreSub_c0 - bias_c0;
  assign sigX_c0 = {1'b1, X[51:0]};
  assign sigY_c0 = {1'b1, Y[51:0]};
  IntMultiplier_53x53_106_Freq300_uid5 SignificandMultiplication (
    .clk(clk), .ce_1(ce_1), .ce_2(ce_2),
    .X(sigX_c0),
    .Y(sigY_c0),
    .R(sigProd_c2)
  );
  assign excSel_c0 = {X[65:64], Y[65:64]};
  always @(*) begin
    case (excSel_c0)
      4'b0000, 4'b0001, 4'b0100: exc_c0 = 2'b00;
      4'b0101: exc_c0 = 2'b01;
      4'b0110, 4'b1001, 4'b1010: exc_c0 = 2'b10;
      default: exc_c0 = 2'b11;
    endcase
  end
  assign norm_c2 = sigProd_c2[105];
  // exponent update
  assign expPostNorm_c2 = expSum_c2 + ({12'b0, norm_c2});
  // significand normalization shift
  assign sigProdExt_c2 = (norm_c2 == 1'b1) ? {sigProd_c2[104:0], 1'b0} : {sigProd_c2[103:0], 2'b00};
  assign expSig_c2 = {expPostNorm_c2, sigProdExt_c2[105:54]};
  assign sticky_c2 = sigProdExt_c2[53];
  assign guard_c2 = (sigProdExt_c2[52:0] == 53'b0) ? 1'b0 : 1'b1;
  assign round_c2 = sticky_c2 & ((guard_c2 & (~(sigProdExt_c2[54]))) | (sigProdExt_c2[54]));
  IntAdder_65_Freq300_uid975 RoundingAdder (
    .clk(clk), .ce_1(ce_1), .ce_2(ce_2), .ce_3(ce_3),
    .Cin(round_c2),
    .X(expSig_c2),
    .Y(65'b0),
    .R(expSigPostRound_c3)
  );
  always @(*) begin
    case (expSigPostRound_c3[64:63])
      2'b00: excPostNorm_c3 = 2'b01;
      2'b01: excPostNorm_c3 = 2'b10;
      2'b11, 2'b10: excPostNorm_c3 = 2'b00;
      default: excPostNorm_c3 = 2'b11;
    endcase
  end
  assign finalExc_c3 = ((exc_c3 == 2'b11) || (exc_c3 == 2'b10) || (exc_c3 == 2'b00)) ? exc_c3 : excPostNorm_c3;
  assign R = {finalExc_c3, sign_c3, expSigPostRound_c3[62:0]};

  always @(posedge clk) begin
    if (ce_1) begin
      sign_c1 <= sign_c0;
      expSum_c1 <= expSum_c0;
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
    end
  end
endmodule
