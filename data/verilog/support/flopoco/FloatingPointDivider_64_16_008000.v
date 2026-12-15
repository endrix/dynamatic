`timescale 1ns/1ps
// FloPoCo's double-precision divider of the VHDL route, 6 stages
// (FloatingPointDivider_64_16_008000 and the entities it instantiates,
// data/vhdl/support/flopoco_ip_cores.vhd, as GHDL binds them), translated
// from the VHDL source to Verilog entity for entity and signal for signal: a
// signal name's _cN is its pipeline stage, a register of stage N takes its
// _c(N-1) value under ce_N, and no register is reset (as in the VHDL). The
// quotient digit selection table is the module selFunction (selFunction.v):
// the VHDL's selFunction_Freq*_uid4 entities are that one table. Operands and
// result are FloPoCo's format: two exception bits, sign, exponent, fraction.

// X / Y, rounded to nearest even: a radix-4 SRT digit recurrence (one
// quotient digit in -2..2 an iteration, chosen by selFunction from the
// partial remainder and the divisor), the quotient converted from its signed
// digits. Pipeline depth 6 cycles (FloPoCo's target: Kintex7 at 100 MHz).
// FloPoCo operator by Maxime Christ, Florent de Dinechin (2015).
module FloatingPointDivider_64_16_008000 (
  input clk, input ce_1, input ce_2, input ce_3, input ce_4, input ce_5, input ce_6,
  input [65:0] X,
  input [65:0] Y,
  output [65:0] R
);
  wire [52:0] fX_c0;
  wire [52:0] fY_c0;
  wire [12:0] expR0_c0;
  reg [12:0] expR0_c1, expR0_c2, expR0_c3, expR0_c4, expR0_c5, expR0_c6;
  wire sR_c0;
  reg sR_c1, sR_c2, sR_c3, sR_c4, sR_c5, sR_c6;
  wire [3:0] exnXY_c0;
  reg [1:0] exnR0_c0, exnR0_c1, exnR0_c2, exnR0_c3, exnR0_c4, exnR0_c5, exnR0_c6;
  wire [52:0] D_c0;
  reg [52:0] D_c1, D_c2, D_c3, D_c4, D_c5, D_c6;
  wire [53:0] psX_c0;
  wire [55:0] betaw28_c0;
  wire [8:0] sel28_c0;
  wire [2:0] q28_c0;
  wire [2:0] q28_copy5_c0;
  reg [55:0] absq28D_c0;
  wire [55:0] w27_c0;
  wire [55:0] betaw27_c0;
  wire [8:0] sel27_c0;
  wire [2:0] q27_c0;
  wire [2:0] q27_copy6_c0;
  reg [55:0] absq27D_c0;
  wire [55:0] w26_c0;
  wire [55:0] betaw26_c0;
  wire [8:0] sel26_c0;
  wire [2:0] q26_c0;
  wire [2:0] q26_copy7_c0;
  reg [55:0] absq26D_c0;
  wire [55:0] w25_c0;
  wire [55:0] betaw25_c0;
  wire [8:0] sel25_c0;
  wire [2:0] q25_c0;
  wire [2:0] q25_copy8_c0;
  reg [55:0] absq25D_c0;
  wire [55:0] w24_c0;
  wire [55:0] betaw24_c0;
  reg [55:0] betaw24_c1;
  wire [8:0] sel24_c0;
  wire [2:0] q24_c0;
  reg [2:0] q24_c1;
  wire [2:0] q24_copy9_c0;
  reg [55:0] absq24D_c0, absq24D_c1;
  wire [55:0] w23_c1;
  wire [55:0] betaw23_c1;
  wire [8:0] sel23_c1;
  wire [2:0] q23_c1;
  wire [2:0] q23_copy10_c1;
  reg [55:0] absq23D_c1;
  wire [55:0] w22_c1;
  wire [55:0] betaw22_c1;
  wire [8:0] sel22_c1;
  wire [2:0] q22_c1;
  wire [2:0] q22_copy11_c1;
  reg [55:0] absq22D_c1;
  wire [55:0] w21_c1;
  wire [55:0] betaw21_c1;
  wire [8:0] sel21_c1;
  wire [2:0] q21_c1;
  wire [2:0] q21_copy12_c1;
  reg [55:0] absq21D_c1;
  wire [55:0] w20_c1;
  wire [55:0] betaw20_c1;
  reg [55:0] betaw20_c2;
  wire [8:0] sel20_c1;
  wire [2:0] q20_c1;
  reg [2:0] q20_c2;
  wire [2:0] q20_copy13_c1;
  reg [55:0] absq20D_c1, absq20D_c2;
  wire [55:0] w19_c2;
  wire [55:0] betaw19_c2;
  wire [8:0] sel19_c2;
  wire [2:0] q19_c2;
  wire [2:0] q19_copy14_c2;
  reg [55:0] absq19D_c2;
  wire [55:0] w18_c2;
  wire [55:0] betaw18_c2;
  wire [8:0] sel18_c2;
  wire [2:0] q18_c2;
  wire [2:0] q18_copy15_c2;
  reg [55:0] absq18D_c2;
  wire [55:0] w17_c2;
  wire [55:0] betaw17_c2;
  wire [8:0] sel17_c2;
  wire [2:0] q17_c2;
  wire [2:0] q17_copy16_c2;
  reg [55:0] absq17D_c2;
  wire [55:0] w16_c2;
  wire [55:0] betaw16_c2;
  wire [8:0] sel16_c2;
  wire [2:0] q16_c2;
  wire [2:0] q16_copy17_c2;
  reg [55:0] absq16D_c2;
  wire [55:0] w15_c2;
  wire [55:0] betaw15_c2;
  reg [55:0] betaw15_c3;
  wire [8:0] sel15_c2;
  wire [2:0] q15_c3;
  wire [2:0] q15_copy18_c2;
  reg [2:0] q15_copy18_c3;
  reg [55:0] absq15D_c3;
  wire [55:0] w14_c3;
  wire [55:0] betaw14_c3;
  wire [8:0] sel14_c3;
  wire [2:0] q14_c3;
  wire [2:0] q14_copy19_c3;
  reg [55:0] absq14D_c3;
  wire [55:0] w13_c3;
  wire [55:0] betaw13_c3;
  wire [8:0] sel13_c3;
  wire [2:0] q13_c3;
  wire [2:0] q13_copy20_c3;
  reg [55:0] absq13D_c3;
  wire [55:0] w12_c3;
  wire [55:0] betaw12_c3;
  wire [8:0] sel12_c3;
  wire [2:0] q12_c3;
  wire [2:0] q12_copy21_c3;
  reg [55:0] absq12D_c3;
  wire [55:0] w11_c3;
  wire [55:0] betaw11_c3;
  reg [55:0] betaw11_c4;
  wire [8:0] sel11_c3;
  wire [2:0] q11_c3;
  reg [2:0] q11_c4;
  wire [2:0] q11_copy22_c3;
  reg [55:0] absq11D_c3, absq11D_c4;
  wire [55:0] w10_c4;
  wire [55:0] betaw10_c4;
  wire [8:0] sel10_c4;
  wire [2:0] q10_c4;
  wire [2:0] q10_copy23_c4;
  reg [55:0] absq10D_c4;
  wire [55:0] w9_c4;
  wire [55:0] betaw9_c4;
  wire [8:0] sel9_c4;
  wire [2:0] q9_c4;
  wire [2:0] q9_copy24_c4;
  reg [55:0] absq9D_c4;
  wire [55:0] w8_c4;
  wire [55:0] betaw8_c4;
  wire [8:0] sel8_c4;
  wire [2:0] q8_c4;
  wire [2:0] q8_copy25_c4;
  reg [55:0] absq8D_c4;
  wire [55:0] w7_c4;
  wire [55:0] betaw7_c4;
  wire [8:0] sel7_c4;
  wire [2:0] q7_c4;
  wire [2:0] q7_copy26_c4;
  reg [55:0] absq7D_c4;
  wire [55:0] w6_c4;
  wire [55:0] betaw6_c4;
  reg [55:0] betaw6_c5;
  wire [8:0] sel6_c4;
  wire [2:0] q6_c5;
  wire [2:0] q6_copy27_c4;
  reg [2:0] q6_copy27_c5;
  reg [55:0] absq6D_c5;
  wire [55:0] w5_c5;
  wire [55:0] betaw5_c5;
  wire [8:0] sel5_c5;
  wire [2:0] q5_c5;
  wire [2:0] q5_copy28_c5;
  reg [55:0] absq5D_c5;
  wire [55:0] w4_c5;
  wire [55:0] betaw4_c5;
  wire [8:0] sel4_c5;
  wire [2:0] q4_c5;
  wire [2:0] q4_copy29_c5;
  reg [55:0] absq4D_c5;
  wire [55:0] w3_c5;
  wire [55:0] betaw3_c5;
  wire [8:0] sel3_c5;
  wire [2:0] q3_c5;
  wire [2:0] q3_copy30_c5;
  reg [55:0] absq3D_c5;
  wire [55:0] w2_c5;
  wire [55:0] betaw2_c5;
  reg [55:0] betaw2_c6;
  wire [8:0] sel2_c5;
  wire [2:0] q2_c5;
  reg [2:0] q2_c6;
  wire [2:0] q2_copy31_c5;
  reg [55:0] absq2D_c5, absq2D_c6;
  wire [55:0] w1_c6;
  wire [55:0] betaw1_c6;
  wire [8:0] sel1_c6;
  wire [2:0] q1_c6;
  wire [2:0] q1_copy32_c6;
  reg [55:0] absq1D_c6;
  wire [55:0] w0_c6;
  wire [53:0] wfinal_c6;
  wire qM0_c6;
  wire [1:0] qP28_c0;
  reg [1:0] qP28_c1, qP28_c2, qP28_c3, qP28_c4, qP28_c5, qP28_c6;
  wire [1:0] qM28_c0;
  reg [1:0] qM28_c1, qM28_c2, qM28_c3, qM28_c4, qM28_c5, qM28_c6;
  wire [1:0] qP27_c0;
  reg [1:0] qP27_c1, qP27_c2, qP27_c3, qP27_c4, qP27_c5, qP27_c6;
  wire [1:0] qM27_c0;
  reg [1:0] qM27_c1, qM27_c2, qM27_c3, qM27_c4, qM27_c5, qM27_c6;
  wire [1:0] qP26_c0;
  reg [1:0] qP26_c1, qP26_c2, qP26_c3, qP26_c4, qP26_c5, qP26_c6;
  wire [1:0] qM26_c0;
  reg [1:0] qM26_c1, qM26_c2, qM26_c3, qM26_c4, qM26_c5, qM26_c6;
  wire [1:0] qP25_c0;
  reg [1:0] qP25_c1, qP25_c2, qP25_c3, qP25_c4, qP25_c5, qP25_c6;
  wire [1:0] qM25_c0;
  reg [1:0] qM25_c1, qM25_c2, qM25_c3, qM25_c4, qM25_c5, qM25_c6;
  wire [1:0] qP24_c0;
  reg [1:0] qP24_c1, qP24_c2, qP24_c3, qP24_c4, qP24_c5, qP24_c6;
  wire [1:0] qM24_c0;
  reg [1:0] qM24_c1, qM24_c2, qM24_c3, qM24_c4, qM24_c5, qM24_c6;
  wire [1:0] qP23_c1;
  reg [1:0] qP23_c2, qP23_c3, qP23_c4, qP23_c5, qP23_c6;
  wire [1:0] qM23_c1;
  reg [1:0] qM23_c2, qM23_c3, qM23_c4, qM23_c5, qM23_c6;
  wire [1:0] qP22_c1;
  reg [1:0] qP22_c2, qP22_c3, qP22_c4, qP22_c5, qP22_c6;
  wire [1:0] qM22_c1;
  reg [1:0] qM22_c2, qM22_c3, qM22_c4, qM22_c5, qM22_c6;
  wire [1:0] qP21_c1;
  reg [1:0] qP21_c2, qP21_c3, qP21_c4, qP21_c5, qP21_c6;
  wire [1:0] qM21_c1;
  reg [1:0] qM21_c2, qM21_c3, qM21_c4, qM21_c5, qM21_c6;
  wire [1:0] qP20_c1;
  reg [1:0] qP20_c2, qP20_c3, qP20_c4, qP20_c5, qP20_c6;
  wire [1:0] qM20_c1;
  reg [1:0] qM20_c2, qM20_c3, qM20_c4, qM20_c5, qM20_c6;
  wire [1:0] qP19_c2;
  reg [1:0] qP19_c3, qP19_c4, qP19_c5, qP19_c6;
  wire [1:0] qM19_c2;
  reg [1:0] qM19_c3, qM19_c4, qM19_c5, qM19_c6;
  wire [1:0] qP18_c2;
  reg [1:0] qP18_c3, qP18_c4, qP18_c5, qP18_c6;
  wire [1:0] qM18_c2;
  reg [1:0] qM18_c3, qM18_c4, qM18_c5, qM18_c6;
  wire [1:0] qP17_c2;
  reg [1:0] qP17_c3, qP17_c4, qP17_c5, qP17_c6;
  wire [1:0] qM17_c2;
  reg [1:0] qM17_c3, qM17_c4, qM17_c5, qM17_c6;
  wire [1:0] qP16_c2;
  reg [1:0] qP16_c3, qP16_c4, qP16_c5, qP16_c6;
  wire [1:0] qM16_c2;
  reg [1:0] qM16_c3, qM16_c4, qM16_c5, qM16_c6;
  wire [1:0] qP15_c3;
  reg [1:0] qP15_c4, qP15_c5, qP15_c6;
  wire [1:0] qM15_c3;
  reg [1:0] qM15_c4, qM15_c5, qM15_c6;
  wire [1:0] qP14_c3;
  reg [1:0] qP14_c4, qP14_c5, qP14_c6;
  wire [1:0] qM14_c3;
  reg [1:0] qM14_c4, qM14_c5, qM14_c6;
  wire [1:0] qP13_c3;
  reg [1:0] qP13_c4, qP13_c5, qP13_c6;
  wire [1:0] qM13_c3;
  reg [1:0] qM13_c4, qM13_c5, qM13_c6;
  wire [1:0] qP12_c3;
  reg [1:0] qP12_c4, qP12_c5, qP12_c6;
  wire [1:0] qM12_c3;
  reg [1:0] qM12_c4, qM12_c5, qM12_c6;
  wire [1:0] qP11_c3;
  reg [1:0] qP11_c4, qP11_c5, qP11_c6;
  wire [1:0] qM11_c3;
  reg [1:0] qM11_c4, qM11_c5, qM11_c6;
  wire [1:0] qP10_c4;
  reg [1:0] qP10_c5, qP10_c6;
  wire [1:0] qM10_c4;
  reg [1:0] qM10_c5, qM10_c6;
  wire [1:0] qP9_c4;
  reg [1:0] qP9_c5, qP9_c6;
  wire [1:0] qM9_c4;
  reg [1:0] qM9_c5, qM9_c6;
  wire [1:0] qP8_c4;
  reg [1:0] qP8_c5, qP8_c6;
  wire [1:0] qM8_c4;
  reg [1:0] qM8_c5, qM8_c6;
  wire [1:0] qP7_c4;
  reg [1:0] qP7_c5, qP7_c6;
  wire [1:0] qM7_c4;
  reg [1:0] qM7_c5, qM7_c6;
  wire [1:0] qP6_c5;
  reg [1:0] qP6_c6;
  wire [1:0] qM6_c5;
  reg [1:0] qM6_c6;
  wire [1:0] qP5_c5;
  reg [1:0] qP5_c6;
  wire [1:0] qM5_c5;
  reg [1:0] qM5_c6;
  wire [1:0] qP4_c5;
  reg [1:0] qP4_c6;
  wire [1:0] qM4_c5;
  reg [1:0] qM4_c6;
  wire [1:0] qP3_c5;
  reg [1:0] qP3_c6;
  wire [1:0] qM3_c5;
  reg [1:0] qM3_c6;
  wire [1:0] qP2_c5;
  reg [1:0] qP2_c6;
  wire [1:0] qM2_c5;
  reg [1:0] qM2_c6;
  wire [1:0] qP1_c6;
  wire [1:0] qM1_c6;
  wire [55:0] qP_c6;
  wire [55:0] qM_c6;
  wire [55:0] quotient_c6;
  wire [54:0] mR_c6;
  wire [52:0] fRnorm_c6;
  wire round_c6;
  wire [12:0] expR1_c6;
  wire [64:0] expfrac_c6;
  wire [64:0] expfracR_c6;
  wire [1:0] exnR_c6;
  wire [1:0] exnRfinal_c6;
  assign fX_c0 = {1'b1, X[51:0]};
  assign fY_c0 = {1'b1, Y[51:0]};
  // exponent difference, sign and exception combination computed early, to have fewer bits to pipeline
  assign expR0_c0 = ({2'b00, X[62:52]}) - ({2'b00, Y[62:52]});
  assign sR_c0 = X[63] ^ Y[63];
  // early exception handling
  assign exnXY_c0 = {X[65:64], Y[65:64]};
  // NaN
  always @(*) begin
    case (exnXY_c0)
      4'b0101: exnR0_c0 = 2'b01;
      4'b0001, 4'b0010, 4'b0110: exnR0_c0 = 2'b00;
      4'b0100, 4'b1000, 4'b1001: exnR0_c0 = 2'b10;
      default: exnR0_c0 = 2'b11;
    endcase
  end
  assign D_c0 = fY_c0;
  assign psX_c0 = {1'b0, fX_c0};
  assign betaw28_c0 = {2'b00, psX_c0};
  assign sel28_c0 = {betaw28_c0[55:50], D_c0[51:49]};
  selFunction SelFunctionTable28 (
    .X(sel28_c0),
    .Y(q28_copy5_c0)
  );
  assign q28_c0 = q28_copy5_c0;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q28_c0)
      3'b001, 3'b111: absq28D_c0 = {3'b000, D_c0};
      3'b010, 3'b110: absq28D_c0 = {2'b00, D_c0, 1'b0};
      default: absq28D_c0 = 56'b0;
    endcase
  end
  assign w27_c0 = (q28_c0[2] == 1'b0) ? (betaw28_c0 - absq28D_c0) : (betaw28_c0 + absq28D_c0);
  assign betaw27_c0 = {w27_c0[53:0], 2'b00};  // multiplication by the radix
  assign sel27_c0 = {betaw27_c0[55:50], D_c0[51:49]};
  selFunction SelFunctionTable27 (
    .X(sel27_c0),
    .Y(q27_copy6_c0)
  );
  assign q27_c0 = q27_copy6_c0;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q27_c0)
      3'b001, 3'b111: absq27D_c0 = {3'b000, D_c0};
      3'b010, 3'b110: absq27D_c0 = {2'b00, D_c0, 1'b0};
      default: absq27D_c0 = 56'b0;
    endcase
  end
  assign w26_c0 = (q27_c0[2] == 1'b0) ? (betaw27_c0 - absq27D_c0) : (betaw27_c0 + absq27D_c0);
  assign betaw26_c0 = {w26_c0[53:0], 2'b00};  // multiplication by the radix
  assign sel26_c0 = {betaw26_c0[55:50], D_c0[51:49]};
  selFunction SelFunctionTable26 (
    .X(sel26_c0),
    .Y(q26_copy7_c0)
  );
  assign q26_c0 = q26_copy7_c0;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q26_c0)
      3'b001, 3'b111: absq26D_c0 = {3'b000, D_c0};
      3'b010, 3'b110: absq26D_c0 = {2'b00, D_c0, 1'b0};
      default: absq26D_c0 = 56'b0;
    endcase
  end
  assign w25_c0 = (q26_c0[2] == 1'b0) ? (betaw26_c0 - absq26D_c0) : (betaw26_c0 + absq26D_c0);
  assign betaw25_c0 = {w25_c0[53:0], 2'b00};  // multiplication by the radix
  assign sel25_c0 = {betaw25_c0[55:50], D_c0[51:49]};
  selFunction SelFunctionTable25 (
    .X(sel25_c0),
    .Y(q25_copy8_c0)
  );
  assign q25_c0 = q25_copy8_c0;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q25_c0)
      3'b001, 3'b111: absq25D_c0 = {3'b000, D_c0};
      3'b010, 3'b110: absq25D_c0 = {2'b00, D_c0, 1'b0};
      default: absq25D_c0 = 56'b0;
    endcase
  end
  assign w24_c0 = (q25_c0[2] == 1'b0) ? (betaw25_c0 - absq25D_c0) : (betaw25_c0 + absq25D_c0);
  assign betaw24_c0 = {w24_c0[53:0], 2'b00};  // multiplication by the radix
  assign sel24_c0 = {betaw24_c0[55:50], D_c0[51:49]};
  selFunction SelFunctionTable24 (
    .X(sel24_c0),
    .Y(q24_copy9_c0)
  );
  assign q24_c0 = q24_copy9_c0;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q24_c0)
      3'b001, 3'b111: absq24D_c0 = {3'b000, D_c0};
      3'b010, 3'b110: absq24D_c0 = {2'b00, D_c0, 1'b0};
      default: absq24D_c0 = 56'b0;
    endcase
  end
  assign w23_c1 = (q24_c1[2] == 1'b0) ? (betaw24_c1 - absq24D_c1) : (betaw24_c1 + absq24D_c1);
  assign betaw23_c1 = {w23_c1[53:0], 2'b00};  // multiplication by the radix
  assign sel23_c1 = {betaw23_c1[55:50], D_c1[51:49]};
  selFunction SelFunctionTable23 (
    .X(sel23_c1),
    .Y(q23_copy10_c1)
  );
  assign q23_c1 = q23_copy10_c1;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q23_c1)
      3'b001, 3'b111: absq23D_c1 = {3'b000, D_c1};
      3'b010, 3'b110: absq23D_c1 = {2'b00, D_c1, 1'b0};
      default: absq23D_c1 = 56'b0;
    endcase
  end
  assign w22_c1 = (q23_c1[2] == 1'b0) ? (betaw23_c1 - absq23D_c1) : (betaw23_c1 + absq23D_c1);
  assign betaw22_c1 = {w22_c1[53:0], 2'b00};  // multiplication by the radix
  assign sel22_c1 = {betaw22_c1[55:50], D_c1[51:49]};
  selFunction SelFunctionTable22 (
    .X(sel22_c1),
    .Y(q22_copy11_c1)
  );
  assign q22_c1 = q22_copy11_c1;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q22_c1)
      3'b001, 3'b111: absq22D_c1 = {3'b000, D_c1};
      3'b010, 3'b110: absq22D_c1 = {2'b00, D_c1, 1'b0};
      default: absq22D_c1 = 56'b0;
    endcase
  end
  assign w21_c1 = (q22_c1[2] == 1'b0) ? (betaw22_c1 - absq22D_c1) : (betaw22_c1 + absq22D_c1);
  assign betaw21_c1 = {w21_c1[53:0], 2'b00};  // multiplication by the radix
  assign sel21_c1 = {betaw21_c1[55:50], D_c1[51:49]};
  selFunction SelFunctionTable21 (
    .X(sel21_c1),
    .Y(q21_copy12_c1)
  );
  assign q21_c1 = q21_copy12_c1;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q21_c1)
      3'b001, 3'b111: absq21D_c1 = {3'b000, D_c1};
      3'b010, 3'b110: absq21D_c1 = {2'b00, D_c1, 1'b0};
      default: absq21D_c1 = 56'b0;
    endcase
  end
  assign w20_c1 = (q21_c1[2] == 1'b0) ? (betaw21_c1 - absq21D_c1) : (betaw21_c1 + absq21D_c1);
  assign betaw20_c1 = {w20_c1[53:0], 2'b00};  // multiplication by the radix
  assign sel20_c1 = {betaw20_c1[55:50], D_c1[51:49]};
  selFunction SelFunctionTable20 (
    .X(sel20_c1),
    .Y(q20_copy13_c1)
  );
  assign q20_c1 = q20_copy13_c1;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q20_c1)
      3'b001, 3'b111: absq20D_c1 = {3'b000, D_c1};
      3'b010, 3'b110: absq20D_c1 = {2'b00, D_c1, 1'b0};
      default: absq20D_c1 = 56'b0;
    endcase
  end
  assign w19_c2 = (q20_c2[2] == 1'b0) ? (betaw20_c2 - absq20D_c2) : (betaw20_c2 + absq20D_c2);
  assign betaw19_c2 = {w19_c2[53:0], 2'b00};  // multiplication by the radix
  assign sel19_c2 = {betaw19_c2[55:50], D_c2[51:49]};
  selFunction SelFunctionTable19 (
    .X(sel19_c2),
    .Y(q19_copy14_c2)
  );
  assign q19_c2 = q19_copy14_c2;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q19_c2)
      3'b001, 3'b111: absq19D_c2 = {3'b000, D_c2};
      3'b010, 3'b110: absq19D_c2 = {2'b00, D_c2, 1'b0};
      default: absq19D_c2 = 56'b0;
    endcase
  end
  assign w18_c2 = (q19_c2[2] == 1'b0) ? (betaw19_c2 - absq19D_c2) : (betaw19_c2 + absq19D_c2);
  assign betaw18_c2 = {w18_c2[53:0], 2'b00};  // multiplication by the radix
  assign sel18_c2 = {betaw18_c2[55:50], D_c2[51:49]};
  selFunction SelFunctionTable18 (
    .X(sel18_c2),
    .Y(q18_copy15_c2)
  );
  assign q18_c2 = q18_copy15_c2;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q18_c2)
      3'b001, 3'b111: absq18D_c2 = {3'b000, D_c2};
      3'b010, 3'b110: absq18D_c2 = {2'b00, D_c2, 1'b0};
      default: absq18D_c2 = 56'b0;
    endcase
  end
  assign w17_c2 = (q18_c2[2] == 1'b0) ? (betaw18_c2 - absq18D_c2) : (betaw18_c2 + absq18D_c2);
  assign betaw17_c2 = {w17_c2[53:0], 2'b00};  // multiplication by the radix
  assign sel17_c2 = {betaw17_c2[55:50], D_c2[51:49]};
  selFunction SelFunctionTable17 (
    .X(sel17_c2),
    .Y(q17_copy16_c2)
  );
  assign q17_c2 = q17_copy16_c2;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q17_c2)
      3'b001, 3'b111: absq17D_c2 = {3'b000, D_c2};
      3'b010, 3'b110: absq17D_c2 = {2'b00, D_c2, 1'b0};
      default: absq17D_c2 = 56'b0;
    endcase
  end
  assign w16_c2 = (q17_c2[2] == 1'b0) ? (betaw17_c2 - absq17D_c2) : (betaw17_c2 + absq17D_c2);
  assign betaw16_c2 = {w16_c2[53:0], 2'b00};  // multiplication by the radix
  assign sel16_c2 = {betaw16_c2[55:50], D_c2[51:49]};
  selFunction SelFunctionTable16 (
    .X(sel16_c2),
    .Y(q16_copy17_c2)
  );
  assign q16_c2 = q16_copy17_c2;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q16_c2)
      3'b001, 3'b111: absq16D_c2 = {3'b000, D_c2};
      3'b010, 3'b110: absq16D_c2 = {2'b00, D_c2, 1'b0};
      default: absq16D_c2 = 56'b0;
    endcase
  end
  assign w15_c2 = (q16_c2[2] == 1'b0) ? (betaw16_c2 - absq16D_c2) : (betaw16_c2 + absq16D_c2);
  assign betaw15_c2 = {w15_c2[53:0], 2'b00};  // multiplication by the radix
  assign sel15_c2 = {betaw15_c2[55:50], D_c2[51:49]};
  selFunction SelFunctionTable15 (
    .X(sel15_c2),
    .Y(q15_copy18_c2)
  );
  assign q15_c3 = q15_copy18_c3;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q15_c3)
      3'b001, 3'b111: absq15D_c3 = {3'b000, D_c3};
      3'b010, 3'b110: absq15D_c3 = {2'b00, D_c3, 1'b0};
      default: absq15D_c3 = 56'b0;
    endcase
  end
  assign w14_c3 = (q15_c3[2] == 1'b0) ? (betaw15_c3 - absq15D_c3) : (betaw15_c3 + absq15D_c3);
  assign betaw14_c3 = {w14_c3[53:0], 2'b00};  // multiplication by the radix
  assign sel14_c3 = {betaw14_c3[55:50], D_c3[51:49]};
  selFunction SelFunctionTable14 (
    .X(sel14_c3),
    .Y(q14_copy19_c3)
  );
  assign q14_c3 = q14_copy19_c3;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q14_c3)
      3'b001, 3'b111: absq14D_c3 = {3'b000, D_c3};
      3'b010, 3'b110: absq14D_c3 = {2'b00, D_c3, 1'b0};
      default: absq14D_c3 = 56'b0;
    endcase
  end
  assign w13_c3 = (q14_c3[2] == 1'b0) ? (betaw14_c3 - absq14D_c3) : (betaw14_c3 + absq14D_c3);
  assign betaw13_c3 = {w13_c3[53:0], 2'b00};  // multiplication by the radix
  assign sel13_c3 = {betaw13_c3[55:50], D_c3[51:49]};
  selFunction SelFunctionTable13 (
    .X(sel13_c3),
    .Y(q13_copy20_c3)
  );
  assign q13_c3 = q13_copy20_c3;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q13_c3)
      3'b001, 3'b111: absq13D_c3 = {3'b000, D_c3};
      3'b010, 3'b110: absq13D_c3 = {2'b00, D_c3, 1'b0};
      default: absq13D_c3 = 56'b0;
    endcase
  end
  assign w12_c3 = (q13_c3[2] == 1'b0) ? (betaw13_c3 - absq13D_c3) : (betaw13_c3 + absq13D_c3);
  assign betaw12_c3 = {w12_c3[53:0], 2'b00};  // multiplication by the radix
  assign sel12_c3 = {betaw12_c3[55:50], D_c3[51:49]};
  selFunction SelFunctionTable12 (
    .X(sel12_c3),
    .Y(q12_copy21_c3)
  );
  assign q12_c3 = q12_copy21_c3;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q12_c3)
      3'b001, 3'b111: absq12D_c3 = {3'b000, D_c3};
      3'b010, 3'b110: absq12D_c3 = {2'b00, D_c3, 1'b0};
      default: absq12D_c3 = 56'b0;
    endcase
  end
  assign w11_c3 = (q12_c3[2] == 1'b0) ? (betaw12_c3 - absq12D_c3) : (betaw12_c3 + absq12D_c3);
  assign betaw11_c3 = {w11_c3[53:0], 2'b00};  // multiplication by the radix
  assign sel11_c3 = {betaw11_c3[55:50], D_c3[51:49]};
  selFunction SelFunctionTable11 (
    .X(sel11_c3),
    .Y(q11_copy22_c3)
  );
  assign q11_c3 = q11_copy22_c3;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q11_c3)
      3'b001, 3'b111: absq11D_c3 = {3'b000, D_c3};
      3'b010, 3'b110: absq11D_c3 = {2'b00, D_c3, 1'b0};
      default: absq11D_c3 = 56'b0;
    endcase
  end
  assign w10_c4 = (q11_c4[2] == 1'b0) ? (betaw11_c4 - absq11D_c4) : (betaw11_c4 + absq11D_c4);
  assign betaw10_c4 = {w10_c4[53:0], 2'b00};  // multiplication by the radix
  assign sel10_c4 = {betaw10_c4[55:50], D_c4[51:49]};
  selFunction SelFunctionTable10 (
    .X(sel10_c4),
    .Y(q10_copy23_c4)
  );
  assign q10_c4 = q10_copy23_c4;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q10_c4)
      3'b001, 3'b111: absq10D_c4 = {3'b000, D_c4};
      3'b010, 3'b110: absq10D_c4 = {2'b00, D_c4, 1'b0};
      default: absq10D_c4 = 56'b0;
    endcase
  end
  assign w9_c4 = (q10_c4[2] == 1'b0) ? (betaw10_c4 - absq10D_c4) : (betaw10_c4 + absq10D_c4);
  assign betaw9_c4 = {w9_c4[53:0], 2'b00};  // multiplication by the radix
  assign sel9_c4 = {betaw9_c4[55:50], D_c4[51:49]};
  selFunction SelFunctionTable9 (
    .X(sel9_c4),
    .Y(q9_copy24_c4)
  );
  assign q9_c4 = q9_copy24_c4;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q9_c4)
      3'b001, 3'b111: absq9D_c4 = {3'b000, D_c4};
      3'b010, 3'b110: absq9D_c4 = {2'b00, D_c4, 1'b0};
      default: absq9D_c4 = 56'b0;
    endcase
  end
  assign w8_c4 = (q9_c4[2] == 1'b0) ? (betaw9_c4 - absq9D_c4) : (betaw9_c4 + absq9D_c4);
  assign betaw8_c4 = {w8_c4[53:0], 2'b00};  // multiplication by the radix
  assign sel8_c4 = {betaw8_c4[55:50], D_c4[51:49]};
  selFunction SelFunctionTable8 (
    .X(sel8_c4),
    .Y(q8_copy25_c4)
  );
  assign q8_c4 = q8_copy25_c4;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q8_c4)
      3'b001, 3'b111: absq8D_c4 = {3'b000, D_c4};
      3'b010, 3'b110: absq8D_c4 = {2'b00, D_c4, 1'b0};
      default: absq8D_c4 = 56'b0;
    endcase
  end
  assign w7_c4 = (q8_c4[2] == 1'b0) ? (betaw8_c4 - absq8D_c4) : (betaw8_c4 + absq8D_c4);
  assign betaw7_c4 = {w7_c4[53:0], 2'b00};  // multiplication by the radix
  assign sel7_c4 = {betaw7_c4[55:50], D_c4[51:49]};
  selFunction SelFunctionTable7 (
    .X(sel7_c4),
    .Y(q7_copy26_c4)
  );
  assign q7_c4 = q7_copy26_c4;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q7_c4)
      3'b001, 3'b111: absq7D_c4 = {3'b000, D_c4};
      3'b010, 3'b110: absq7D_c4 = {2'b00, D_c4, 1'b0};
      default: absq7D_c4 = 56'b0;
    endcase
  end
  assign w6_c4 = (q7_c4[2] == 1'b0) ? (betaw7_c4 - absq7D_c4) : (betaw7_c4 + absq7D_c4);
  assign betaw6_c4 = {w6_c4[53:0], 2'b00};  // multiplication by the radix
  assign sel6_c4 = {betaw6_c4[55:50], D_c4[51:49]};
  selFunction SelFunctionTable6 (
    .X(sel6_c4),
    .Y(q6_copy27_c4)
  );
  assign q6_c5 = q6_copy27_c5;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q6_c5)
      3'b001, 3'b111: absq6D_c5 = {3'b000, D_c5};
      3'b010, 3'b110: absq6D_c5 = {2'b00, D_c5, 1'b0};
      default: absq6D_c5 = 56'b0;
    endcase
  end
  assign w5_c5 = (q6_c5[2] == 1'b0) ? (betaw6_c5 - absq6D_c5) : (betaw6_c5 + absq6D_c5);
  assign betaw5_c5 = {w5_c5[53:0], 2'b00};  // multiplication by the radix
  assign sel5_c5 = {betaw5_c5[55:50], D_c5[51:49]};
  selFunction SelFunctionTable5 (
    .X(sel5_c5),
    .Y(q5_copy28_c5)
  );
  assign q5_c5 = q5_copy28_c5;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q5_c5)
      3'b001, 3'b111: absq5D_c5 = {3'b000, D_c5};
      3'b010, 3'b110: absq5D_c5 = {2'b00, D_c5, 1'b0};
      default: absq5D_c5 = 56'b0;
    endcase
  end
  assign w4_c5 = (q5_c5[2] == 1'b0) ? (betaw5_c5 - absq5D_c5) : (betaw5_c5 + absq5D_c5);
  assign betaw4_c5 = {w4_c5[53:0], 2'b00};  // multiplication by the radix
  assign sel4_c5 = {betaw4_c5[55:50], D_c5[51:49]};
  selFunction SelFunctionTable4 (
    .X(sel4_c5),
    .Y(q4_copy29_c5)
  );
  assign q4_c5 = q4_copy29_c5;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q4_c5)
      3'b001, 3'b111: absq4D_c5 = {3'b000, D_c5};
      3'b010, 3'b110: absq4D_c5 = {2'b00, D_c5, 1'b0};
      default: absq4D_c5 = 56'b0;
    endcase
  end
  assign w3_c5 = (q4_c5[2] == 1'b0) ? (betaw4_c5 - absq4D_c5) : (betaw4_c5 + absq4D_c5);
  assign betaw3_c5 = {w3_c5[53:0], 2'b00};  // multiplication by the radix
  assign sel3_c5 = {betaw3_c5[55:50], D_c5[51:49]};
  selFunction SelFunctionTable3 (
    .X(sel3_c5),
    .Y(q3_copy30_c5)
  );
  assign q3_c5 = q3_copy30_c5;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q3_c5)
      3'b001, 3'b111: absq3D_c5 = {3'b000, D_c5};
      3'b010, 3'b110: absq3D_c5 = {2'b00, D_c5, 1'b0};
      default: absq3D_c5 = 56'b0;
    endcase
  end
  assign w2_c5 = (q3_c5[2] == 1'b0) ? (betaw3_c5 - absq3D_c5) : (betaw3_c5 + absq3D_c5);
  assign betaw2_c5 = {w2_c5[53:0], 2'b00};  // multiplication by the radix
  assign sel2_c5 = {betaw2_c5[55:50], D_c5[51:49]};
  selFunction SelFunctionTable2 (
    .X(sel2_c5),
    .Y(q2_copy31_c5)
  );
  assign q2_c5 = q2_copy31_c5;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q2_c5)
      3'b001, 3'b111: absq2D_c5 = {3'b000, D_c5};
      3'b010, 3'b110: absq2D_c5 = {2'b00, D_c5, 1'b0};
      default: absq2D_c5 = 56'b0;
    endcase
  end
  assign w1_c6 = (q2_c6[2] == 1'b0) ? (betaw2_c6 - absq2D_c6) : (betaw2_c6 + absq2D_c6);
  assign betaw1_c6 = {w1_c6[53:0], 2'b00};  // multiplication by the radix
  assign sel1_c6 = {betaw1_c6[55:50], D_c6[51:49]};
  selFunction SelFunctionTable1 (
    .X(sel1_c6),
    .Y(q1_copy32_c6)
  );
  assign q1_c6 = q1_copy32_c6;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q1_c6)
      3'b001, 3'b111: absq1D_c6 = {3'b000, D_c6};
      3'b010, 3'b110: absq1D_c6 = {2'b00, D_c6, 1'b0};
      default: absq1D_c6 = 56'b0;
    endcase
  end
  assign w0_c6 = (q1_c6[2] == 1'b0) ? (betaw1_c6 - absq1D_c6) : (betaw1_c6 + absq1D_c6);
  assign wfinal_c6 = w0_c6[53:0];
  assign qM0_c6 = wfinal_c6[53];  // rounding bit is the sign of the remainder
  assign qP28_c0 = q28_c0[1:0];
  assign qM28_c0 = {q28_c0[2], 1'b0};
  assign qP27_c0 = q27_c0[1:0];
  assign qM27_c0 = {q27_c0[2], 1'b0};
  assign qP26_c0 = q26_c0[1:0];
  assign qM26_c0 = {q26_c0[2], 1'b0};
  assign qP25_c0 = q25_c0[1:0];
  assign qM25_c0 = {q25_c0[2], 1'b0};
  assign qP24_c0 = q24_c0[1:0];
  assign qM24_c0 = {q24_c0[2], 1'b0};
  assign qP23_c1 = q23_c1[1:0];
  assign qM23_c1 = {q23_c1[2], 1'b0};
  assign qP22_c1 = q22_c1[1:0];
  assign qM22_c1 = {q22_c1[2], 1'b0};
  assign qP21_c1 = q21_c1[1:0];
  assign qM21_c1 = {q21_c1[2], 1'b0};
  assign qP20_c1 = q20_c1[1:0];
  assign qM20_c1 = {q20_c1[2], 1'b0};
  assign qP19_c2 = q19_c2[1:0];
  assign qM19_c2 = {q19_c2[2], 1'b0};
  assign qP18_c2 = q18_c2[1:0];
  assign qM18_c2 = {q18_c2[2], 1'b0};
  assign qP17_c2 = q17_c2[1:0];
  assign qM17_c2 = {q17_c2[2], 1'b0};
  assign qP16_c2 = q16_c2[1:0];
  assign qM16_c2 = {q16_c2[2], 1'b0};
  assign qP15_c3 = q15_c3[1:0];
  assign qM15_c3 = {q15_c3[2], 1'b0};
  assign qP14_c3 = q14_c3[1:0];
  assign qM14_c3 = {q14_c3[2], 1'b0};
  assign qP13_c3 = q13_c3[1:0];
  assign qM13_c3 = {q13_c3[2], 1'b0};
  assign qP12_c3 = q12_c3[1:0];
  assign qM12_c3 = {q12_c3[2], 1'b0};
  assign qP11_c3 = q11_c3[1:0];
  assign qM11_c3 = {q11_c3[2], 1'b0};
  assign qP10_c4 = q10_c4[1:0];
  assign qM10_c4 = {q10_c4[2], 1'b0};
  assign qP9_c4 = q9_c4[1:0];
  assign qM9_c4 = {q9_c4[2], 1'b0};
  assign qP8_c4 = q8_c4[1:0];
  assign qM8_c4 = {q8_c4[2], 1'b0};
  assign qP7_c4 = q7_c4[1:0];
  assign qM7_c4 = {q7_c4[2], 1'b0};
  assign qP6_c5 = q6_c5[1:0];
  assign qM6_c5 = {q6_c5[2], 1'b0};
  assign qP5_c5 = q5_c5[1:0];
  assign qM5_c5 = {q5_c5[2], 1'b0};
  assign qP4_c5 = q4_c5[1:0];
  assign qM4_c5 = {q4_c5[2], 1'b0};
  assign qP3_c5 = q3_c5[1:0];
  assign qM3_c5 = {q3_c5[2], 1'b0};
  assign qP2_c5 = q2_c5[1:0];
  assign qM2_c5 = {q2_c5[2], 1'b0};
  assign qP1_c6 = q1_c6[1:0];
  assign qM1_c6 = {q1_c6[2], 1'b0};
  assign qP_c6 = {qP28_c6, qP27_c6, qP26_c6, qP25_c6, qP24_c6, qP23_c6, qP22_c6, qP21_c6, qP20_c6, qP19_c6, qP18_c6, qP17_c6, qP16_c6, qP15_c6, qP14_c6, qP13_c6, qP12_c6, qP11_c6, qP10_c6, qP9_c6, qP8_c6, qP7_c6, qP6_c6, qP5_c6, qP4_c6, qP3_c6, qP2_c6, qP1_c6};
  assign qM_c6 = {qM28_c6[0], qM27_c6, qM26_c6, qM25_c6, qM24_c6, qM23_c6, qM22_c6, qM21_c6, qM20_c6, qM19_c6, qM18_c6, qM17_c6, qM16_c6, qM15_c6, qM14_c6, qM13_c6, qM12_c6, qM11_c6, qM10_c6, qM9_c6, qM8_c6, qM7_c6, qM6_c6, qM5_c6, qM4_c6, qM3_c6, qM2_c6, qM1_c6, qM0_c6};
  assign quotient_c6 = qP_c6 - qM_c6;
  // We need a mR in (0, -wf-2) format: 1+wF fraction bits, 1 round bit, and 1 guard bit for the normalisation,
  // quotient is the truncation of the exact quotient to at least 2^(-wF-2) bits
  // now discarding its possible known MSB zeroes, and dropping the possible extra LSB bit (due to radix 4)
  assign mR_c6 = quotient_c6[54:0];
  // normalisation
  assign fRnorm_c6 = (mR_c6[54] == 1'b1) ? mR_c6[53:1] : mR_c6[52:0];  // now fRnorm is a (-1, -wF-1) fraction
  assign round_c6 = fRnorm_c6[0];
  assign expR1_c6 = expR0_c6 + ({3'b000, {9{1'b1}}, mR_c6[54]});  // add back bias
  // final rounding
  assign expfrac_c6 = {expR1_c6, fRnorm_c6[52:1]};
  assign expfracR_c6 = expfrac_c6 + ({64'b0, round_c6});
  assign exnR_c6 = (expfracR_c6[64] == 1'b1) ? 2'b00 : (expfracR_c6[64:63] == 2'b01) ? 2'b10 : 2'b01;  // 00, normal case
  assign exnRfinal_c6 = (exnR0_c6 == 2'b01) ? exnR_c6 : exnR0_c6;
  assign R = {exnRfinal_c6, sR_c6, expfracR_c6[62:0]};

  always @(posedge clk) begin
    if (ce_1) begin
      expR0_c1 <= expR0_c0;
      sR_c1 <= sR_c0;
      exnR0_c1 <= exnR0_c0;
      D_c1 <= D_c0;
      betaw24_c1 <= betaw24_c0;
      q24_c1 <= q24_c0;
      absq24D_c1 <= absq24D_c0;
      qP28_c1 <= qP28_c0;
      qM28_c1 <= qM28_c0;
      qP27_c1 <= qP27_c0;
      qM27_c1 <= qM27_c0;
      qP26_c1 <= qP26_c0;
      qM26_c1 <= qM26_c0;
      qP25_c1 <= qP25_c0;
      qM25_c1 <= qM25_c0;
      qP24_c1 <= qP24_c0;
      qM24_c1 <= qM24_c0;
    end
    if (ce_2) begin
      expR0_c2 <= expR0_c1;
      sR_c2 <= sR_c1;
      exnR0_c2 <= exnR0_c1;
      D_c2 <= D_c1;
      betaw20_c2 <= betaw20_c1;
      q20_c2 <= q20_c1;
      absq20D_c2 <= absq20D_c1;
      qP28_c2 <= qP28_c1;
      qM28_c2 <= qM28_c1;
      qP27_c2 <= qP27_c1;
      qM27_c2 <= qM27_c1;
      qP26_c2 <= qP26_c1;
      qM26_c2 <= qM26_c1;
      qP25_c2 <= qP25_c1;
      qM25_c2 <= qM25_c1;
      qP24_c2 <= qP24_c1;
      qM24_c2 <= qM24_c1;
      qP23_c2 <= qP23_c1;
      qM23_c2 <= qM23_c1;
      qP22_c2 <= qP22_c1;
      qM22_c2 <= qM22_c1;
      qP21_c2 <= qP21_c1;
      qM21_c2 <= qM21_c1;
      qP20_c2 <= qP20_c1;
      qM20_c2 <= qM20_c1;
    end
    if (ce_3) begin
      expR0_c3 <= expR0_c2;
      sR_c3 <= sR_c2;
      exnR0_c3 <= exnR0_c2;
      D_c3 <= D_c2;
      betaw15_c3 <= betaw15_c2;
      q15_copy18_c3 <= q15_copy18_c2;
      qP28_c3 <= qP28_c2;
      qM28_c3 <= qM28_c2;
      qP27_c3 <= qP27_c2;
      qM27_c3 <= qM27_c2;
      qP26_c3 <= qP26_c2;
      qM26_c3 <= qM26_c2;
      qP25_c3 <= qP25_c2;
      qM25_c3 <= qM25_c2;
      qP24_c3 <= qP24_c2;
      qM24_c3 <= qM24_c2;
      qP23_c3 <= qP23_c2;
      qM23_c3 <= qM23_c2;
      qP22_c3 <= qP22_c2;
      qM22_c3 <= qM22_c2;
      qP21_c3 <= qP21_c2;
      qM21_c3 <= qM21_c2;
      qP20_c3 <= qP20_c2;
      qM20_c3 <= qM20_c2;
      qP19_c3 <= qP19_c2;
      qM19_c3 <= qM19_c2;
      qP18_c3 <= qP18_c2;
      qM18_c3 <= qM18_c2;
      qP17_c3 <= qP17_c2;
      qM17_c3 <= qM17_c2;
      qP16_c3 <= qP16_c2;
      qM16_c3 <= qM16_c2;
    end
    if (ce_4) begin
      expR0_c4 <= expR0_c3;
      sR_c4 <= sR_c3;
      exnR0_c4 <= exnR0_c3;
      D_c4 <= D_c3;
      betaw11_c4 <= betaw11_c3;
      q11_c4 <= q11_c3;
      absq11D_c4 <= absq11D_c3;
      qP28_c4 <= qP28_c3;
      qM28_c4 <= qM28_c3;
      qP27_c4 <= qP27_c3;
      qM27_c4 <= qM27_c3;
      qP26_c4 <= qP26_c3;
      qM26_c4 <= qM26_c3;
      qP25_c4 <= qP25_c3;
      qM25_c4 <= qM25_c3;
      qP24_c4 <= qP24_c3;
      qM24_c4 <= qM24_c3;
      qP23_c4 <= qP23_c3;
      qM23_c4 <= qM23_c3;
      qP22_c4 <= qP22_c3;
      qM22_c4 <= qM22_c3;
      qP21_c4 <= qP21_c3;
      qM21_c4 <= qM21_c3;
      qP20_c4 <= qP20_c3;
      qM20_c4 <= qM20_c3;
      qP19_c4 <= qP19_c3;
      qM19_c4 <= qM19_c3;
      qP18_c4 <= qP18_c3;
      qM18_c4 <= qM18_c3;
      qP17_c4 <= qP17_c3;
      qM17_c4 <= qM17_c3;
      qP16_c4 <= qP16_c3;
      qM16_c4 <= qM16_c3;
      qP15_c4 <= qP15_c3;
      qM15_c4 <= qM15_c3;
      qP14_c4 <= qP14_c3;
      qM14_c4 <= qM14_c3;
      qP13_c4 <= qP13_c3;
      qM13_c4 <= qM13_c3;
      qP12_c4 <= qP12_c3;
      qM12_c4 <= qM12_c3;
      qP11_c4 <= qP11_c3;
      qM11_c4 <= qM11_c3;
    end
    if (ce_5) begin
      expR0_c5 <= expR0_c4;
      sR_c5 <= sR_c4;
      exnR0_c5 <= exnR0_c4;
      D_c5 <= D_c4;
      betaw6_c5 <= betaw6_c4;
      q6_copy27_c5 <= q6_copy27_c4;
      qP28_c5 <= qP28_c4;
      qM28_c5 <= qM28_c4;
      qP27_c5 <= qP27_c4;
      qM27_c5 <= qM27_c4;
      qP26_c5 <= qP26_c4;
      qM26_c5 <= qM26_c4;
      qP25_c5 <= qP25_c4;
      qM25_c5 <= qM25_c4;
      qP24_c5 <= qP24_c4;
      qM24_c5 <= qM24_c4;
      qP23_c5 <= qP23_c4;
      qM23_c5 <= qM23_c4;
      qP22_c5 <= qP22_c4;
      qM22_c5 <= qM22_c4;
      qP21_c5 <= qP21_c4;
      qM21_c5 <= qM21_c4;
      qP20_c5 <= qP20_c4;
      qM20_c5 <= qM20_c4;
      qP19_c5 <= qP19_c4;
      qM19_c5 <= qM19_c4;
      qP18_c5 <= qP18_c4;
      qM18_c5 <= qM18_c4;
      qP17_c5 <= qP17_c4;
      qM17_c5 <= qM17_c4;
      qP16_c5 <= qP16_c4;
      qM16_c5 <= qM16_c4;
      qP15_c5 <= qP15_c4;
      qM15_c5 <= qM15_c4;
      qP14_c5 <= qP14_c4;
      qM14_c5 <= qM14_c4;
      qP13_c5 <= qP13_c4;
      qM13_c5 <= qM13_c4;
      qP12_c5 <= qP12_c4;
      qM12_c5 <= qM12_c4;
      qP11_c5 <= qP11_c4;
      qM11_c5 <= qM11_c4;
      qP10_c5 <= qP10_c4;
      qM10_c5 <= qM10_c4;
      qP9_c5 <= qP9_c4;
      qM9_c5 <= qM9_c4;
      qP8_c5 <= qP8_c4;
      qM8_c5 <= qM8_c4;
      qP7_c5 <= qP7_c4;
      qM7_c5 <= qM7_c4;
    end
    if (ce_6) begin
      expR0_c6 <= expR0_c5;
      sR_c6 <= sR_c5;
      exnR0_c6 <= exnR0_c5;
      D_c6 <= D_c5;
      betaw2_c6 <= betaw2_c5;
      q2_c6 <= q2_c5;
      absq2D_c6 <= absq2D_c5;
      qP28_c6 <= qP28_c5;
      qM28_c6 <= qM28_c5;
      qP27_c6 <= qP27_c5;
      qM27_c6 <= qM27_c5;
      qP26_c6 <= qP26_c5;
      qM26_c6 <= qM26_c5;
      qP25_c6 <= qP25_c5;
      qM25_c6 <= qM25_c5;
      qP24_c6 <= qP24_c5;
      qM24_c6 <= qM24_c5;
      qP23_c6 <= qP23_c5;
      qM23_c6 <= qM23_c5;
      qP22_c6 <= qP22_c5;
      qM22_c6 <= qM22_c5;
      qP21_c6 <= qP21_c5;
      qM21_c6 <= qM21_c5;
      qP20_c6 <= qP20_c5;
      qM20_c6 <= qM20_c5;
      qP19_c6 <= qP19_c5;
      qM19_c6 <= qM19_c5;
      qP18_c6 <= qP18_c5;
      qM18_c6 <= qM18_c5;
      qP17_c6 <= qP17_c5;
      qM17_c6 <= qM17_c5;
      qP16_c6 <= qP16_c5;
      qM16_c6 <= qM16_c5;
      qP15_c6 <= qP15_c5;
      qM15_c6 <= qM15_c5;
      qP14_c6 <= qP14_c5;
      qM14_c6 <= qM14_c5;
      qP13_c6 <= qP13_c5;
      qM13_c6 <= qM13_c5;
      qP12_c6 <= qP12_c5;
      qM12_c6 <= qM12_c5;
      qP11_c6 <= qP11_c5;
      qM11_c6 <= qM11_c5;
      qP10_c6 <= qP10_c5;
      qM10_c6 <= qM10_c5;
      qP9_c6 <= qP9_c5;
      qM9_c6 <= qM9_c5;
      qP8_c6 <= qP8_c5;
      qM8_c6 <= qM8_c5;
      qP7_c6 <= qP7_c5;
      qM7_c6 <= qM7_c5;
      qP6_c6 <= qP6_c5;
      qM6_c6 <= qM6_c5;
      qP5_c6 <= qP5_c5;
      qM5_c6 <= qM5_c5;
      qP4_c6 <= qP4_c5;
      qM4_c6 <= qM4_c5;
      qP3_c6 <= qP3_c5;
      qM3_c6 <= qM3_c5;
      qP2_c6 <= qP2_c5;
      qM2_c6 <= qM2_c5;
    end
  end
endmodule
