`timescale 1ns/1ps
// FloPoCo's single-precision multiplier of the VHDL route
// (FloatingPointMultiplier_32_2_875333 and the two entities it instantiates,
// data/vhdl/support/flopoco_ip_cores.vhd), translated to Verilog entity for
// entity and signal for signal: a signal name's _cN is its pipeline stage, a
// register of stage N takes its _c(N-1) value under ce_N, and no register is
// reset (as in the VHDL). Operands and result are FloPoCo's format: two
// exception bits, sign, exponent, fraction.

// The 24x24-bit product of the significands, one stage: the VHDL entity's
// bit heap (a DSP block and LUT multipliers summed by compressors, its sums
// registered at stage 1) written as a multiply, the product registered at
// stage 1.
module IntMultiplier_24x24_48_Freq300_testDifferentiator_uid5 (
  input clk, input ce_1,
  input [23:0] X,
  input [23:0] Y,
  output [47:0] R
);
  wire [47:0] prod_c0 = X * Y;
  reg [47:0] prod_c1;

  always @(posedge clk) begin
    if (ce_1) prod_c1 <= prod_c0;
  end

  assign R = prod_c1;
endmodule

// X + Y + Cin, Y taken at stage 0, X and Cin at stage 1, the sum at stage 2.
module IntAdder_33_Freq300_testDifferentiator_uid355 (
  input clk, input ce_1, input ce_2,
  input [32:0] X,
  input [32:0] Y,
  input Cin,
  output [32:0] R
);
  reg [32:0] X_c2;
  reg [32:0] Y_c1, Y_c2;
  wire [32:0] Rtmp_c2 = X_c2 + Y_c2 + {32'b0, Cin};

  always @(posedge clk) begin
    if (ce_1) begin
      Y_c1 <= Y;
    end
    if (ce_2) begin
      X_c2 <= X;
      Y_c2 <= Y_c1;
    end
  end

  assign R = Rtmp_c2;
endmodule

// X * Y, rounded to nearest even, in two stages.
module FloatingPointMultiplier_32_2_875333 (
  input clk, input ce_1, input ce_2,
  input [33:0] X,
  input [33:0] Y,
  output [33:0] R
);
  wire sign_c0 = X[31] ^ Y[31];
  reg sign_c1, sign_c2;
  wire [7:0] expX_c0 = X[30:23];
  wire [7:0] expY_c0 = Y[30:23];
  wire [9:0] expSumPreSub_c0 = {2'b00, expX_c0} + {2'b00, expY_c0};
  wire [9:0] bias_c0 = 10'd127;
  wire [9:0] expSum_c0 = expSumPreSub_c0 - bias_c0;
  reg [9:0] expSum_c1;
  wire [23:0] sigX_c0 = {1'b1, X[22:0]};
  wire [23:0] sigY_c0 = {1'b1, Y[22:0]};
  wire [47:0] sigProd_c1;
  IntMultiplier_24x24_48_Freq300_testDifferentiator_uid5 SignificandMultiplication (
    .clk(clk), .ce_1(ce_1), .X(sigX_c0), .Y(sigY_c0), .R(sigProd_c1)
  );
  wire [3:0] excSel_c0 = {X[33:32], Y[33:32]};
  reg [1:0] exc_c0;
  always @(*) begin
    case (excSel_c0)
      4'b0000, 4'b0001, 4'b0100: exc_c0 = 2'b00;
      4'b0101: exc_c0 = 2'b01;
      4'b0110, 4'b1001, 4'b1010: exc_c0 = 2'b10;
      default: exc_c0 = 2'b11;
    endcase
  end
  reg [1:0] exc_c1, exc_c2;
  wire norm_c1 = sigProd_c1[47];
  // exponent update
  wire [9:0] expPostNorm_c1 = expSum_c1 + {9'b0, norm_c1};
  // significand normalization shift
  wire [47:0] sigProdExt_c1 = (norm_c1 == 1'b1) ? {sigProd_c1[46:0], 1'b0} : {sigProd_c1[45:0], 2'b00};
  reg [47:0] sigProdExt_c2;
  wire [32:0] expSig_c1 = {expPostNorm_c1, sigProdExt_c1[47:25]};
  wire sticky_c1 = sigProdExt_c1[24];
  reg sticky_c2;
  wire guard_c2 = (sigProdExt_c2[23:0] != 24'b0);
  wire round_c2 = sticky_c2 & ((guard_c2 & ~sigProdExt_c2[25]) | sigProdExt_c2[25]);
  wire [32:0] expSigPostRound_c2;
  IntAdder_33_Freq300_testDifferentiator_uid355 RoundingAdder (
    .clk(clk), .ce_1(ce_1), .ce_2(ce_2),
    .Cin(round_c2), .X(expSig_c1), .Y(33'b0), .R(expSigPostRound_c2)
  );
  reg [1:0] excPostNorm_c2;
  always @(*) begin
    case (expSigPostRound_c2[32:31])
      2'b00: excPostNorm_c2 = 2'b01;
      2'b01: excPostNorm_c2 = 2'b10;
      default: excPostNorm_c2 = 2'b00;
    endcase
  end
  wire [1:0] finalExc_c2 = (exc_c2 == 2'b11 || exc_c2 == 2'b10 || exc_c2 == 2'b00) ? exc_c2 : excPostNorm_c2;

  always @(posedge clk) begin
    if (ce_1) begin
      sign_c1 <= sign_c0;
      expSum_c1 <= expSum_c0;
      exc_c1 <= exc_c0;
    end
    if (ce_2) begin
      sign_c2 <= sign_c1;
      exc_c2 <= exc_c1;
      sigProdExt_c2 <= sigProdExt_c1;
      sticky_c2 <= sticky_c1;
    end
  end

  assign R = {finalExc_c2, sign_c2, expSigPostRound_c2[30:0]};
endmodule
