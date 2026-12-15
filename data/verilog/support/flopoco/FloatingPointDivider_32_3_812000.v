`timescale 1ns/1ps
// FloPoCo's single-precision divider of the VHDL route, 15 stages
// (FloatingPointDivider_32_3_812000 and the entities it instantiates,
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
// digits. Pipeline depth 15 cycles (FloPoCo's target: Kintex7 at 500 MHz).
// FloPoCo operator by Maxime Christ, Florent de Dinechin (2015).
module FloatingPointDivider_32_3_812000 (
  input clk, input ce_1, input ce_2, input ce_3, input ce_4, input ce_5, input ce_6, input ce_7, input ce_8, input ce_9, input ce_10, input ce_11, input ce_12, input ce_13, input ce_14, input ce_15,
  input [33:0] X,
  input [33:0] Y,
  output [33:0] R
);
  wire [23:0] fX_c0;
  wire [23:0] fY_c0;
  wire [9:0] expR0_c0;
  reg [9:0] expR0_c1, expR0_c2, expR0_c3, expR0_c4, expR0_c5, expR0_c6, expR0_c7, expR0_c8, expR0_c9, expR0_c10, expR0_c11, expR0_c12, expR0_c13, expR0_c14, expR0_c15;
  wire sR_c0;
  reg sR_c1, sR_c2, sR_c3, sR_c4, sR_c5, sR_c6, sR_c7, sR_c8, sR_c9, sR_c10, sR_c11, sR_c12, sR_c13, sR_c14, sR_c15;
  wire [3:0] exnXY_c0;
  reg [1:0] exnR0_c0, exnR0_c1, exnR0_c2, exnR0_c3, exnR0_c4, exnR0_c5, exnR0_c6, exnR0_c7, exnR0_c8, exnR0_c9, exnR0_c10, exnR0_c11, exnR0_c12, exnR0_c13, exnR0_c14, exnR0_c15;
  wire [23:0] D_c0;
  reg [23:0] D_c1, D_c2, D_c3, D_c4, D_c5, D_c6, D_c7, D_c8, D_c9, D_c10, D_c11, D_c12, D_c13;
  wire [24:0] psX_c0;
  wire [26:0] betaw14_c0;
  reg [26:0] betaw14_c1;
  wire [8:0] sel14_c0;
  wire [2:0] q14_c0;
  reg [2:0] q14_c1;
  wire [2:0] q14_copy5_c0;
  reg [26:0] absq14D_c0, absq14D_c1;
  wire [26:0] w13_c1;
  wire [26:0] betaw13_c1;
  reg [26:0] betaw13_c2;
  wire [8:0] sel13_c1;
  wire [2:0] q13_c1;
  reg [2:0] q13_c2;
  wire [2:0] q13_copy6_c1;
  reg [26:0] absq13D_c1, absq13D_c2;
  wire [26:0] w12_c2;
  wire [26:0] betaw12_c2;
  reg [26:0] betaw12_c3;
  wire [8:0] sel12_c2;
  wire [2:0] q12_c2;
  reg [2:0] q12_c3;
  wire [2:0] q12_copy7_c2;
  reg [26:0] absq12D_c2, absq12D_c3;
  wire [26:0] w11_c3;
  wire [26:0] betaw11_c3;
  reg [26:0] betaw11_c4;
  wire [8:0] sel11_c3;
  wire [2:0] q11_c3;
  reg [2:0] q11_c4;
  wire [2:0] q11_copy8_c3;
  reg [26:0] absq11D_c3, absq11D_c4;
  wire [26:0] w10_c4;
  wire [26:0] betaw10_c4;
  reg [26:0] betaw10_c5;
  wire [8:0] sel10_c4;
  wire [2:0] q10_c4;
  reg [2:0] q10_c5;
  wire [2:0] q10_copy9_c4;
  reg [26:0] absq10D_c4, absq10D_c5;
  wire [26:0] w9_c5;
  wire [26:0] betaw9_c5;
  reg [26:0] betaw9_c6;
  wire [8:0] sel9_c5;
  wire [2:0] q9_c5;
  reg [2:0] q9_c6;
  wire [2:0] q9_copy10_c5;
  reg [26:0] absq9D_c5, absq9D_c6;
  wire [26:0] w8_c6;
  wire [26:0] betaw8_c6;
  reg [26:0] betaw8_c7;
  wire [8:0] sel8_c6;
  wire [2:0] q8_c6;
  reg [2:0] q8_c7;
  wire [2:0] q8_copy11_c6;
  reg [26:0] absq8D_c6, absq8D_c7;
  wire [26:0] w7_c7;
  wire [26:0] betaw7_c7;
  reg [26:0] betaw7_c8;
  wire [8:0] sel7_c7;
  wire [2:0] q7_c7;
  reg [2:0] q7_c8;
  wire [2:0] q7_copy12_c7;
  reg [26:0] absq7D_c7, absq7D_c8;
  wire [26:0] w6_c8;
  wire [26:0] betaw6_c8;
  reg [26:0] betaw6_c9;
  wire [8:0] sel6_c8;
  wire [2:0] q6_c8;
  reg [2:0] q6_c9;
  wire [2:0] q6_copy13_c8;
  reg [26:0] absq6D_c8, absq6D_c9;
  wire [26:0] w5_c9;
  wire [26:0] betaw5_c9;
  reg [26:0] betaw5_c10;
  wire [8:0] sel5_c9;
  wire [2:0] q5_c9;
  reg [2:0] q5_c10;
  wire [2:0] q5_copy14_c9;
  reg [26:0] absq5D_c9, absq5D_c10;
  wire [26:0] w4_c10;
  wire [26:0] betaw4_c10;
  reg [26:0] betaw4_c11;
  wire [8:0] sel4_c10;
  wire [2:0] q4_c10;
  reg [2:0] q4_c11;
  wire [2:0] q4_copy15_c10;
  reg [26:0] absq4D_c10, absq4D_c11;
  wire [26:0] w3_c11;
  wire [26:0] betaw3_c11;
  reg [26:0] betaw3_c12;
  wire [8:0] sel3_c11;
  wire [2:0] q3_c11;
  reg [2:0] q3_c12;
  wire [2:0] q3_copy16_c11;
  reg [26:0] absq3D_c11, absq3D_c12;
  wire [26:0] w2_c12;
  wire [26:0] betaw2_c12;
  reg [26:0] betaw2_c13;
  wire [8:0] sel2_c12;
  wire [2:0] q2_c12;
  reg [2:0] q2_c13;
  wire [2:0] q2_copy17_c12;
  reg [26:0] absq2D_c12, absq2D_c13;
  wire [26:0] w1_c13;
  wire [26:0] betaw1_c13;
  reg [26:0] betaw1_c14;
  wire [8:0] sel1_c13;
  wire [2:0] q1_c13;
  reg [2:0] q1_c14;
  wire [2:0] q1_copy18_c13;
  reg [26:0] absq1D_c13, absq1D_c14;
  wire [26:0] w0_c14;
  wire [24:0] wfinal_c14;
  wire qM0_c14;
  wire [1:0] qP14_c0;
  reg [1:0] qP14_c1, qP14_c2, qP14_c3, qP14_c4, qP14_c5, qP14_c6, qP14_c7, qP14_c8, qP14_c9, qP14_c10, qP14_c11, qP14_c12, qP14_c13;
  wire [1:0] qM14_c0;
  reg [1:0] qM14_c1, qM14_c2, qM14_c3, qM14_c4, qM14_c5, qM14_c6, qM14_c7, qM14_c8, qM14_c9, qM14_c10, qM14_c11, qM14_c12, qM14_c13, qM14_c14;
  wire [1:0] qP13_c1;
  reg [1:0] qP13_c2, qP13_c3, qP13_c4, qP13_c5, qP13_c6, qP13_c7, qP13_c8, qP13_c9, qP13_c10, qP13_c11, qP13_c12, qP13_c13;
  wire [1:0] qM13_c1;
  reg [1:0] qM13_c2, qM13_c3, qM13_c4, qM13_c5, qM13_c6, qM13_c7, qM13_c8, qM13_c9, qM13_c10, qM13_c11, qM13_c12, qM13_c13, qM13_c14;
  wire [1:0] qP12_c2;
  reg [1:0] qP12_c3, qP12_c4, qP12_c5, qP12_c6, qP12_c7, qP12_c8, qP12_c9, qP12_c10, qP12_c11, qP12_c12, qP12_c13;
  wire [1:0] qM12_c2;
  reg [1:0] qM12_c3, qM12_c4, qM12_c5, qM12_c6, qM12_c7, qM12_c8, qM12_c9, qM12_c10, qM12_c11, qM12_c12, qM12_c13, qM12_c14;
  wire [1:0] qP11_c3;
  reg [1:0] qP11_c4, qP11_c5, qP11_c6, qP11_c7, qP11_c8, qP11_c9, qP11_c10, qP11_c11, qP11_c12, qP11_c13;
  wire [1:0] qM11_c3;
  reg [1:0] qM11_c4, qM11_c5, qM11_c6, qM11_c7, qM11_c8, qM11_c9, qM11_c10, qM11_c11, qM11_c12, qM11_c13, qM11_c14;
  wire [1:0] qP10_c4;
  reg [1:0] qP10_c5, qP10_c6, qP10_c7, qP10_c8, qP10_c9, qP10_c10, qP10_c11, qP10_c12, qP10_c13;
  wire [1:0] qM10_c4;
  reg [1:0] qM10_c5, qM10_c6, qM10_c7, qM10_c8, qM10_c9, qM10_c10, qM10_c11, qM10_c12, qM10_c13, qM10_c14;
  wire [1:0] qP9_c5;
  reg [1:0] qP9_c6, qP9_c7, qP9_c8, qP9_c9, qP9_c10, qP9_c11, qP9_c12, qP9_c13;
  wire [1:0] qM9_c5;
  reg [1:0] qM9_c6, qM9_c7, qM9_c8, qM9_c9, qM9_c10, qM9_c11, qM9_c12, qM9_c13, qM9_c14;
  wire [1:0] qP8_c6;
  reg [1:0] qP8_c7, qP8_c8, qP8_c9, qP8_c10, qP8_c11, qP8_c12, qP8_c13;
  wire [1:0] qM8_c6;
  reg [1:0] qM8_c7, qM8_c8, qM8_c9, qM8_c10, qM8_c11, qM8_c12, qM8_c13, qM8_c14;
  wire [1:0] qP7_c7;
  reg [1:0] qP7_c8, qP7_c9, qP7_c10, qP7_c11, qP7_c12, qP7_c13;
  wire [1:0] qM7_c7;
  reg [1:0] qM7_c8, qM7_c9, qM7_c10, qM7_c11, qM7_c12, qM7_c13, qM7_c14;
  wire [1:0] qP6_c8;
  reg [1:0] qP6_c9, qP6_c10, qP6_c11, qP6_c12, qP6_c13;
  wire [1:0] qM6_c8;
  reg [1:0] qM6_c9, qM6_c10, qM6_c11, qM6_c12, qM6_c13, qM6_c14;
  wire [1:0] qP5_c9;
  reg [1:0] qP5_c10, qP5_c11, qP5_c12, qP5_c13;
  wire [1:0] qM5_c9;
  reg [1:0] qM5_c10, qM5_c11, qM5_c12, qM5_c13, qM5_c14;
  wire [1:0] qP4_c10;
  reg [1:0] qP4_c11, qP4_c12, qP4_c13;
  wire [1:0] qM4_c10;
  reg [1:0] qM4_c11, qM4_c12, qM4_c13, qM4_c14;
  wire [1:0] qP3_c11;
  reg [1:0] qP3_c12, qP3_c13;
  wire [1:0] qM3_c11;
  reg [1:0] qM3_c12, qM3_c13, qM3_c14;
  wire [1:0] qP2_c12;
  reg [1:0] qP2_c13;
  wire [1:0] qM2_c12;
  reg [1:0] qM2_c13, qM2_c14;
  wire [1:0] qP1_c13;
  wire [1:0] qM1_c13;
  reg [1:0] qM1_c14;
  wire [27:0] qP_c13;
  reg [27:0] qP_c14, qP_c15;
  wire [27:0] qM_c14;
  reg [27:0] qM_c15;
  wire [27:0] quotient_c15;
  wire [25:0] mR_c15;
  wire [23:0] fRnorm_c15;
  wire round_c15;
  wire [9:0] expR1_c15;
  wire [32:0] expfrac_c15;
  wire [32:0] expfracR_c15;
  wire [1:0] exnR_c15;
  wire [1:0] exnRfinal_c15;
  assign fX_c0 = {1'b1, X[22:0]};
  assign fY_c0 = {1'b1, Y[22:0]};
  // exponent difference, sign and exception combination computed early, to have fewer bits to pipeline
  assign expR0_c0 = ({2'b00, X[30:23]}) - ({2'b00, Y[30:23]});
  assign sR_c0 = X[31] ^ Y[31];
  // early exception handling
  assign exnXY_c0 = {X[33:32], Y[33:32]};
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
  assign betaw14_c0 = {2'b00, psX_c0};
  assign sel14_c0 = {betaw14_c0[26:21], D_c0[22:20]};
  selFunction SelFunctionTable14 (
    .X(sel14_c0),
    .Y(q14_copy5_c0)
  );
  assign q14_c0 = q14_copy5_c0;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q14_c0)
      3'b001, 3'b111: absq14D_c0 = {3'b000, D_c0};
      3'b010, 3'b110: absq14D_c0 = {2'b00, D_c0, 1'b0};
      default: absq14D_c0 = 27'b0;
    endcase
  end
  assign w13_c1 = (q14_c1[2] == 1'b0) ? (betaw14_c1 - absq14D_c1) : (betaw14_c1 + absq14D_c1);
  assign betaw13_c1 = {w13_c1[24:0], 2'b00};  // multiplication by the radix
  assign sel13_c1 = {betaw13_c1[26:21], D_c1[22:20]};
  selFunction SelFunctionTable13 (
    .X(sel13_c1),
    .Y(q13_copy6_c1)
  );
  assign q13_c1 = q13_copy6_c1;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q13_c1)
      3'b001, 3'b111: absq13D_c1 = {3'b000, D_c1};
      3'b010, 3'b110: absq13D_c1 = {2'b00, D_c1, 1'b0};
      default: absq13D_c1 = 27'b0;
    endcase
  end
  assign w12_c2 = (q13_c2[2] == 1'b0) ? (betaw13_c2 - absq13D_c2) : (betaw13_c2 + absq13D_c2);
  assign betaw12_c2 = {w12_c2[24:0], 2'b00};  // multiplication by the radix
  assign sel12_c2 = {betaw12_c2[26:21], D_c2[22:20]};
  selFunction SelFunctionTable12 (
    .X(sel12_c2),
    .Y(q12_copy7_c2)
  );
  assign q12_c2 = q12_copy7_c2;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q12_c2)
      3'b001, 3'b111: absq12D_c2 = {3'b000, D_c2};
      3'b010, 3'b110: absq12D_c2 = {2'b00, D_c2, 1'b0};
      default: absq12D_c2 = 27'b0;
    endcase
  end
  assign w11_c3 = (q12_c3[2] == 1'b0) ? (betaw12_c3 - absq12D_c3) : (betaw12_c3 + absq12D_c3);
  assign betaw11_c3 = {w11_c3[24:0], 2'b00};  // multiplication by the radix
  assign sel11_c3 = {betaw11_c3[26:21], D_c3[22:20]};
  selFunction SelFunctionTable11 (
    .X(sel11_c3),
    .Y(q11_copy8_c3)
  );
  assign q11_c3 = q11_copy8_c3;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q11_c3)
      3'b001, 3'b111: absq11D_c3 = {3'b000, D_c3};
      3'b010, 3'b110: absq11D_c3 = {2'b00, D_c3, 1'b0};
      default: absq11D_c3 = 27'b0;
    endcase
  end
  assign w10_c4 = (q11_c4[2] == 1'b0) ? (betaw11_c4 - absq11D_c4) : (betaw11_c4 + absq11D_c4);
  assign betaw10_c4 = {w10_c4[24:0], 2'b00};  // multiplication by the radix
  assign sel10_c4 = {betaw10_c4[26:21], D_c4[22:20]};
  selFunction SelFunctionTable10 (
    .X(sel10_c4),
    .Y(q10_copy9_c4)
  );
  assign q10_c4 = q10_copy9_c4;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q10_c4)
      3'b001, 3'b111: absq10D_c4 = {3'b000, D_c4};
      3'b010, 3'b110: absq10D_c4 = {2'b00, D_c4, 1'b0};
      default: absq10D_c4 = 27'b0;
    endcase
  end
  assign w9_c5 = (q10_c5[2] == 1'b0) ? (betaw10_c5 - absq10D_c5) : (betaw10_c5 + absq10D_c5);
  assign betaw9_c5 = {w9_c5[24:0], 2'b00};  // multiplication by the radix
  assign sel9_c5 = {betaw9_c5[26:21], D_c5[22:20]};
  selFunction SelFunctionTable9 (
    .X(sel9_c5),
    .Y(q9_copy10_c5)
  );
  assign q9_c5 = q9_copy10_c5;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q9_c5)
      3'b001, 3'b111: absq9D_c5 = {3'b000, D_c5};
      3'b010, 3'b110: absq9D_c5 = {2'b00, D_c5, 1'b0};
      default: absq9D_c5 = 27'b0;
    endcase
  end
  assign w8_c6 = (q9_c6[2] == 1'b0) ? (betaw9_c6 - absq9D_c6) : (betaw9_c6 + absq9D_c6);
  assign betaw8_c6 = {w8_c6[24:0], 2'b00};  // multiplication by the radix
  assign sel8_c6 = {betaw8_c6[26:21], D_c6[22:20]};
  selFunction SelFunctionTable8 (
    .X(sel8_c6),
    .Y(q8_copy11_c6)
  );
  assign q8_c6 = q8_copy11_c6;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q8_c6)
      3'b001, 3'b111: absq8D_c6 = {3'b000, D_c6};
      3'b010, 3'b110: absq8D_c6 = {2'b00, D_c6, 1'b0};
      default: absq8D_c6 = 27'b0;
    endcase
  end
  assign w7_c7 = (q8_c7[2] == 1'b0) ? (betaw8_c7 - absq8D_c7) : (betaw8_c7 + absq8D_c7);
  assign betaw7_c7 = {w7_c7[24:0], 2'b00};  // multiplication by the radix
  assign sel7_c7 = {betaw7_c7[26:21], D_c7[22:20]};
  selFunction SelFunctionTable7 (
    .X(sel7_c7),
    .Y(q7_copy12_c7)
  );
  assign q7_c7 = q7_copy12_c7;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q7_c7)
      3'b001, 3'b111: absq7D_c7 = {3'b000, D_c7};
      3'b010, 3'b110: absq7D_c7 = {2'b00, D_c7, 1'b0};
      default: absq7D_c7 = 27'b0;
    endcase
  end
  assign w6_c8 = (q7_c8[2] == 1'b0) ? (betaw7_c8 - absq7D_c8) : (betaw7_c8 + absq7D_c8);
  assign betaw6_c8 = {w6_c8[24:0], 2'b00};  // multiplication by the radix
  assign sel6_c8 = {betaw6_c8[26:21], D_c8[22:20]};
  selFunction SelFunctionTable6 (
    .X(sel6_c8),
    .Y(q6_copy13_c8)
  );
  assign q6_c8 = q6_copy13_c8;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q6_c8)
      3'b001, 3'b111: absq6D_c8 = {3'b000, D_c8};
      3'b010, 3'b110: absq6D_c8 = {2'b00, D_c8, 1'b0};
      default: absq6D_c8 = 27'b0;
    endcase
  end
  assign w5_c9 = (q6_c9[2] == 1'b0) ? (betaw6_c9 - absq6D_c9) : (betaw6_c9 + absq6D_c9);
  assign betaw5_c9 = {w5_c9[24:0], 2'b00};  // multiplication by the radix
  assign sel5_c9 = {betaw5_c9[26:21], D_c9[22:20]};
  selFunction SelFunctionTable5 (
    .X(sel5_c9),
    .Y(q5_copy14_c9)
  );
  assign q5_c9 = q5_copy14_c9;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q5_c9)
      3'b001, 3'b111: absq5D_c9 = {3'b000, D_c9};
      3'b010, 3'b110: absq5D_c9 = {2'b00, D_c9, 1'b0};
      default: absq5D_c9 = 27'b0;
    endcase
  end
  assign w4_c10 = (q5_c10[2] == 1'b0) ? (betaw5_c10 - absq5D_c10) : (betaw5_c10 + absq5D_c10);
  assign betaw4_c10 = {w4_c10[24:0], 2'b00};  // multiplication by the radix
  assign sel4_c10 = {betaw4_c10[26:21], D_c10[22:20]};
  selFunction SelFunctionTable4 (
    .X(sel4_c10),
    .Y(q4_copy15_c10)
  );
  assign q4_c10 = q4_copy15_c10;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q4_c10)
      3'b001, 3'b111: absq4D_c10 = {3'b000, D_c10};
      3'b010, 3'b110: absq4D_c10 = {2'b00, D_c10, 1'b0};
      default: absq4D_c10 = 27'b0;
    endcase
  end
  assign w3_c11 = (q4_c11[2] == 1'b0) ? (betaw4_c11 - absq4D_c11) : (betaw4_c11 + absq4D_c11);
  assign betaw3_c11 = {w3_c11[24:0], 2'b00};  // multiplication by the radix
  assign sel3_c11 = {betaw3_c11[26:21], D_c11[22:20]};
  selFunction SelFunctionTable3 (
    .X(sel3_c11),
    .Y(q3_copy16_c11)
  );
  assign q3_c11 = q3_copy16_c11;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q3_c11)
      3'b001, 3'b111: absq3D_c11 = {3'b000, D_c11};
      3'b010, 3'b110: absq3D_c11 = {2'b00, D_c11, 1'b0};
      default: absq3D_c11 = 27'b0;
    endcase
  end
  assign w2_c12 = (q3_c12[2] == 1'b0) ? (betaw3_c12 - absq3D_c12) : (betaw3_c12 + absq3D_c12);
  assign betaw2_c12 = {w2_c12[24:0], 2'b00};  // multiplication by the radix
  assign sel2_c12 = {betaw2_c12[26:21], D_c12[22:20]};
  selFunction SelFunctionTable2 (
    .X(sel2_c12),
    .Y(q2_copy17_c12)
  );
  assign q2_c12 = q2_copy17_c12;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q2_c12)
      3'b001, 3'b111: absq2D_c12 = {3'b000, D_c12};
      3'b010, 3'b110: absq2D_c12 = {2'b00, D_c12, 1'b0};
      default: absq2D_c12 = 27'b0;
    endcase
  end
  assign w1_c13 = (q2_c13[2] == 1'b0) ? (betaw2_c13 - absq2D_c13) : (betaw2_c13 + absq2D_c13);
  assign betaw1_c13 = {w1_c13[24:0], 2'b00};  // multiplication by the radix
  assign sel1_c13 = {betaw1_c13[26:21], D_c13[22:20]};
  selFunction SelFunctionTable1 (
    .X(sel1_c13),
    .Y(q1_copy18_c13)
  );
  assign q1_c13 = q1_copy18_c13;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q1_c13)
      3'b001, 3'b111: absq1D_c13 = {3'b000, D_c13};
      3'b010, 3'b110: absq1D_c13 = {2'b00, D_c13, 1'b0};
      default: absq1D_c13 = 27'b0;
    endcase
  end
  assign w0_c14 = (q1_c14[2] == 1'b0) ? (betaw1_c14 - absq1D_c14) : (betaw1_c14 + absq1D_c14);
  assign wfinal_c14 = w0_c14[24:0];
  assign qM0_c14 = wfinal_c14[24];  // rounding bit is the sign of the remainder
  assign qP14_c0 = q14_c0[1:0];
  assign qM14_c0 = {q14_c0[2], 1'b0};
  assign qP13_c1 = q13_c1[1:0];
  assign qM13_c1 = {q13_c1[2], 1'b0};
  assign qP12_c2 = q12_c2[1:0];
  assign qM12_c2 = {q12_c2[2], 1'b0};
  assign qP11_c3 = q11_c3[1:0];
  assign qM11_c3 = {q11_c3[2], 1'b0};
  assign qP10_c4 = q10_c4[1:0];
  assign qM10_c4 = {q10_c4[2], 1'b0};
  assign qP9_c5 = q9_c5[1:0];
  assign qM9_c5 = {q9_c5[2], 1'b0};
  assign qP8_c6 = q8_c6[1:0];
  assign qM8_c6 = {q8_c6[2], 1'b0};
  assign qP7_c7 = q7_c7[1:0];
  assign qM7_c7 = {q7_c7[2], 1'b0};
  assign qP6_c8 = q6_c8[1:0];
  assign qM6_c8 = {q6_c8[2], 1'b0};
  assign qP5_c9 = q5_c9[1:0];
  assign qM5_c9 = {q5_c9[2], 1'b0};
  assign qP4_c10 = q4_c10[1:0];
  assign qM4_c10 = {q4_c10[2], 1'b0};
  assign qP3_c11 = q3_c11[1:0];
  assign qM3_c11 = {q3_c11[2], 1'b0};
  assign qP2_c12 = q2_c12[1:0];
  assign qM2_c12 = {q2_c12[2], 1'b0};
  assign qP1_c13 = q1_c13[1:0];
  assign qM1_c13 = {q1_c13[2], 1'b0};
  assign qP_c13 = {qP14_c13, qP13_c13, qP12_c13, qP11_c13, qP10_c13, qP9_c13, qP8_c13, qP7_c13, qP6_c13, qP5_c13, qP4_c13, qP3_c13, qP2_c13, qP1_c13};
  assign qM_c14 = {qM14_c14[0], qM13_c14, qM12_c14, qM11_c14, qM10_c14, qM9_c14, qM8_c14, qM7_c14, qM6_c14, qM5_c14, qM4_c14, qM3_c14, qM2_c14, qM1_c14, qM0_c14};
  assign quotient_c15 = qP_c15 - qM_c15;
  // We need a mR in (0, -wf-2) format: 1+wF fraction bits, 1 round bit, and 1 guard bit for the normalisation,
  // quotient is the truncation of the exact quotient to at least 2^(-wF-2) bits
  // now discarding its possible known MSB zeroes, and dropping the possible extra LSB bit (due to radix 4)
  assign mR_c15 = quotient_c15[26:1];
  // normalisation
  assign fRnorm_c15 = (mR_c15[25] == 1'b1) ? mR_c15[24:1] : mR_c15[23:0];  // now fRnorm is a (-1, -wF-1) fraction
  assign round_c15 = fRnorm_c15[0];
  assign expR1_c15 = expR0_c15 + ({3'b000, {6{1'b1}}, mR_c15[25]});  // add back bias
  // final rounding
  assign expfrac_c15 = {expR1_c15, fRnorm_c15[23:1]};
  assign expfracR_c15 = expfrac_c15 + ({32'b0, round_c15});
  assign exnR_c15 = (expfracR_c15[32] == 1'b1) ? 2'b00 : (expfracR_c15[32:31] == 2'b01) ? 2'b10 : 2'b01;  // 00, normal case
  assign exnRfinal_c15 = (exnR0_c15 == 2'b01) ? exnR_c15 : exnR0_c15;
  assign R = {exnRfinal_c15, sR_c15, expfracR_c15[30:0]};

  always @(posedge clk) begin
    if (ce_1) begin
      expR0_c1 <= expR0_c0;
      sR_c1 <= sR_c0;
      exnR0_c1 <= exnR0_c0;
      D_c1 <= D_c0;
      betaw14_c1 <= betaw14_c0;
      q14_c1 <= q14_c0;
      absq14D_c1 <= absq14D_c0;
      qP14_c1 <= qP14_c0;
      qM14_c1 <= qM14_c0;
    end
    if (ce_2) begin
      expR0_c2 <= expR0_c1;
      sR_c2 <= sR_c1;
      exnR0_c2 <= exnR0_c1;
      D_c2 <= D_c1;
      betaw13_c2 <= betaw13_c1;
      q13_c2 <= q13_c1;
      absq13D_c2 <= absq13D_c1;
      qP14_c2 <= qP14_c1;
      qM14_c2 <= qM14_c1;
      qP13_c2 <= qP13_c1;
      qM13_c2 <= qM13_c1;
    end
    if (ce_3) begin
      expR0_c3 <= expR0_c2;
      sR_c3 <= sR_c2;
      exnR0_c3 <= exnR0_c2;
      D_c3 <= D_c2;
      betaw12_c3 <= betaw12_c2;
      q12_c3 <= q12_c2;
      absq12D_c3 <= absq12D_c2;
      qP14_c3 <= qP14_c2;
      qM14_c3 <= qM14_c2;
      qP13_c3 <= qP13_c2;
      qM13_c3 <= qM13_c2;
      qP12_c3 <= qP12_c2;
      qM12_c3 <= qM12_c2;
    end
    if (ce_4) begin
      expR0_c4 <= expR0_c3;
      sR_c4 <= sR_c3;
      exnR0_c4 <= exnR0_c3;
      D_c4 <= D_c3;
      betaw11_c4 <= betaw11_c3;
      q11_c4 <= q11_c3;
      absq11D_c4 <= absq11D_c3;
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
      betaw10_c5 <= betaw10_c4;
      q10_c5 <= q10_c4;
      absq10D_c5 <= absq10D_c4;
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
    end
    if (ce_6) begin
      expR0_c6 <= expR0_c5;
      sR_c6 <= sR_c5;
      exnR0_c6 <= exnR0_c5;
      D_c6 <= D_c5;
      betaw9_c6 <= betaw9_c5;
      q9_c6 <= q9_c5;
      absq9D_c6 <= absq9D_c5;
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
    end
    if (ce_7) begin
      expR0_c7 <= expR0_c6;
      sR_c7 <= sR_c6;
      exnR0_c7 <= exnR0_c6;
      D_c7 <= D_c6;
      betaw8_c7 <= betaw8_c6;
      q8_c7 <= q8_c6;
      absq8D_c7 <= absq8D_c6;
      qP14_c7 <= qP14_c6;
      qM14_c7 <= qM14_c6;
      qP13_c7 <= qP13_c6;
      qM13_c7 <= qM13_c6;
      qP12_c7 <= qP12_c6;
      qM12_c7 <= qM12_c6;
      qP11_c7 <= qP11_c6;
      qM11_c7 <= qM11_c6;
      qP10_c7 <= qP10_c6;
      qM10_c7 <= qM10_c6;
      qP9_c7 <= qP9_c6;
      qM9_c7 <= qM9_c6;
      qP8_c7 <= qP8_c6;
      qM8_c7 <= qM8_c6;
    end
    if (ce_8) begin
      expR0_c8 <= expR0_c7;
      sR_c8 <= sR_c7;
      exnR0_c8 <= exnR0_c7;
      D_c8 <= D_c7;
      betaw7_c8 <= betaw7_c7;
      q7_c8 <= q7_c7;
      absq7D_c8 <= absq7D_c7;
      qP14_c8 <= qP14_c7;
      qM14_c8 <= qM14_c7;
      qP13_c8 <= qP13_c7;
      qM13_c8 <= qM13_c7;
      qP12_c8 <= qP12_c7;
      qM12_c8 <= qM12_c7;
      qP11_c8 <= qP11_c7;
      qM11_c8 <= qM11_c7;
      qP10_c8 <= qP10_c7;
      qM10_c8 <= qM10_c7;
      qP9_c8 <= qP9_c7;
      qM9_c8 <= qM9_c7;
      qP8_c8 <= qP8_c7;
      qM8_c8 <= qM8_c7;
      qP7_c8 <= qP7_c7;
      qM7_c8 <= qM7_c7;
    end
    if (ce_9) begin
      expR0_c9 <= expR0_c8;
      sR_c9 <= sR_c8;
      exnR0_c9 <= exnR0_c8;
      D_c9 <= D_c8;
      betaw6_c9 <= betaw6_c8;
      q6_c9 <= q6_c8;
      absq6D_c9 <= absq6D_c8;
      qP14_c9 <= qP14_c8;
      qM14_c9 <= qM14_c8;
      qP13_c9 <= qP13_c8;
      qM13_c9 <= qM13_c8;
      qP12_c9 <= qP12_c8;
      qM12_c9 <= qM12_c8;
      qP11_c9 <= qP11_c8;
      qM11_c9 <= qM11_c8;
      qP10_c9 <= qP10_c8;
      qM10_c9 <= qM10_c8;
      qP9_c9 <= qP9_c8;
      qM9_c9 <= qM9_c8;
      qP8_c9 <= qP8_c8;
      qM8_c9 <= qM8_c8;
      qP7_c9 <= qP7_c8;
      qM7_c9 <= qM7_c8;
      qP6_c9 <= qP6_c8;
      qM6_c9 <= qM6_c8;
    end
    if (ce_10) begin
      expR0_c10 <= expR0_c9;
      sR_c10 <= sR_c9;
      exnR0_c10 <= exnR0_c9;
      D_c10 <= D_c9;
      betaw5_c10 <= betaw5_c9;
      q5_c10 <= q5_c9;
      absq5D_c10 <= absq5D_c9;
      qP14_c10 <= qP14_c9;
      qM14_c10 <= qM14_c9;
      qP13_c10 <= qP13_c9;
      qM13_c10 <= qM13_c9;
      qP12_c10 <= qP12_c9;
      qM12_c10 <= qM12_c9;
      qP11_c10 <= qP11_c9;
      qM11_c10 <= qM11_c9;
      qP10_c10 <= qP10_c9;
      qM10_c10 <= qM10_c9;
      qP9_c10 <= qP9_c9;
      qM9_c10 <= qM9_c9;
      qP8_c10 <= qP8_c9;
      qM8_c10 <= qM8_c9;
      qP7_c10 <= qP7_c9;
      qM7_c10 <= qM7_c9;
      qP6_c10 <= qP6_c9;
      qM6_c10 <= qM6_c9;
      qP5_c10 <= qP5_c9;
      qM5_c10 <= qM5_c9;
    end
    if (ce_11) begin
      expR0_c11 <= expR0_c10;
      sR_c11 <= sR_c10;
      exnR0_c11 <= exnR0_c10;
      D_c11 <= D_c10;
      betaw4_c11 <= betaw4_c10;
      q4_c11 <= q4_c10;
      absq4D_c11 <= absq4D_c10;
      qP14_c11 <= qP14_c10;
      qM14_c11 <= qM14_c10;
      qP13_c11 <= qP13_c10;
      qM13_c11 <= qM13_c10;
      qP12_c11 <= qP12_c10;
      qM12_c11 <= qM12_c10;
      qP11_c11 <= qP11_c10;
      qM11_c11 <= qM11_c10;
      qP10_c11 <= qP10_c10;
      qM10_c11 <= qM10_c10;
      qP9_c11 <= qP9_c10;
      qM9_c11 <= qM9_c10;
      qP8_c11 <= qP8_c10;
      qM8_c11 <= qM8_c10;
      qP7_c11 <= qP7_c10;
      qM7_c11 <= qM7_c10;
      qP6_c11 <= qP6_c10;
      qM6_c11 <= qM6_c10;
      qP5_c11 <= qP5_c10;
      qM5_c11 <= qM5_c10;
      qP4_c11 <= qP4_c10;
      qM4_c11 <= qM4_c10;
    end
    if (ce_12) begin
      expR0_c12 <= expR0_c11;
      sR_c12 <= sR_c11;
      exnR0_c12 <= exnR0_c11;
      D_c12 <= D_c11;
      betaw3_c12 <= betaw3_c11;
      q3_c12 <= q3_c11;
      absq3D_c12 <= absq3D_c11;
      qP14_c12 <= qP14_c11;
      qM14_c12 <= qM14_c11;
      qP13_c12 <= qP13_c11;
      qM13_c12 <= qM13_c11;
      qP12_c12 <= qP12_c11;
      qM12_c12 <= qM12_c11;
      qP11_c12 <= qP11_c11;
      qM11_c12 <= qM11_c11;
      qP10_c12 <= qP10_c11;
      qM10_c12 <= qM10_c11;
      qP9_c12 <= qP9_c11;
      qM9_c12 <= qM9_c11;
      qP8_c12 <= qP8_c11;
      qM8_c12 <= qM8_c11;
      qP7_c12 <= qP7_c11;
      qM7_c12 <= qM7_c11;
      qP6_c12 <= qP6_c11;
      qM6_c12 <= qM6_c11;
      qP5_c12 <= qP5_c11;
      qM5_c12 <= qM5_c11;
      qP4_c12 <= qP4_c11;
      qM4_c12 <= qM4_c11;
      qP3_c12 <= qP3_c11;
      qM3_c12 <= qM3_c11;
    end
    if (ce_13) begin
      expR0_c13 <= expR0_c12;
      sR_c13 <= sR_c12;
      exnR0_c13 <= exnR0_c12;
      D_c13 <= D_c12;
      betaw2_c13 <= betaw2_c12;
      q2_c13 <= q2_c12;
      absq2D_c13 <= absq2D_c12;
      qP14_c13 <= qP14_c12;
      qM14_c13 <= qM14_c12;
      qP13_c13 <= qP13_c12;
      qM13_c13 <= qM13_c12;
      qP12_c13 <= qP12_c12;
      qM12_c13 <= qM12_c12;
      qP11_c13 <= qP11_c12;
      qM11_c13 <= qM11_c12;
      qP10_c13 <= qP10_c12;
      qM10_c13 <= qM10_c12;
      qP9_c13 <= qP9_c12;
      qM9_c13 <= qM9_c12;
      qP8_c13 <= qP8_c12;
      qM8_c13 <= qM8_c12;
      qP7_c13 <= qP7_c12;
      qM7_c13 <= qM7_c12;
      qP6_c13 <= qP6_c12;
      qM6_c13 <= qM6_c12;
      qP5_c13 <= qP5_c12;
      qM5_c13 <= qM5_c12;
      qP4_c13 <= qP4_c12;
      qM4_c13 <= qM4_c12;
      qP3_c13 <= qP3_c12;
      qM3_c13 <= qM3_c12;
      qP2_c13 <= qP2_c12;
      qM2_c13 <= qM2_c12;
    end
    if (ce_14) begin
      expR0_c14 <= expR0_c13;
      sR_c14 <= sR_c13;
      exnR0_c14 <= exnR0_c13;
      betaw1_c14 <= betaw1_c13;
      q1_c14 <= q1_c13;
      absq1D_c14 <= absq1D_c13;
      qM14_c14 <= qM14_c13;
      qM13_c14 <= qM13_c13;
      qM12_c14 <= qM12_c13;
      qM11_c14 <= qM11_c13;
      qM10_c14 <= qM10_c13;
      qM9_c14 <= qM9_c13;
      qM8_c14 <= qM8_c13;
      qM7_c14 <= qM7_c13;
      qM6_c14 <= qM6_c13;
      qM5_c14 <= qM5_c13;
      qM4_c14 <= qM4_c13;
      qM3_c14 <= qM3_c13;
      qM2_c14 <= qM2_c13;
      qM1_c14 <= qM1_c13;
      qP_c14 <= qP_c13;
    end
    if (ce_15) begin
      expR0_c15 <= expR0_c14;
      sR_c15 <= sR_c14;
      exnR0_c15 <= exnR0_c14;
      qP_c15 <= qP_c14;
      qM_c15 <= qM_c14;
    end
  end
endmodule
