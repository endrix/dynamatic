`timescale 1ns/1ps
// FloPoCo's single-precision divider of the VHDL route, 9 stages
// (FloatingPointDivider_32_6_629333 and the entities it instantiates,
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
// digits. Pipeline depth 9 cycles (FloPoCo's target: Kintex7 at 300 MHz).
// FloPoCo operator by Maxime Christ, Florent de Dinechin (2015).
module FloatingPointDivider_32_6_629333 (
  input clk, input ce_1, input ce_2, input ce_3, input ce_4, input ce_5, input ce_6, input ce_7, input ce_8, input ce_9,
  input [33:0] X,
  input [33:0] Y,
  output [33:0] R
);
  wire [23:0] fX_c0;
  wire [23:0] fY_c0;
  wire [9:0] expR0_c0;
  reg [9:0] expR0_c1, expR0_c2, expR0_c3, expR0_c4, expR0_c5, expR0_c6, expR0_c7, expR0_c8, expR0_c9;
  wire sR_c0;
  reg sR_c1, sR_c2, sR_c3, sR_c4, sR_c5, sR_c6, sR_c7, sR_c8, sR_c9;
  wire [3:0] exnXY_c0;
  reg [1:0] exnR0_c0, exnR0_c1, exnR0_c2, exnR0_c3, exnR0_c4, exnR0_c5, exnR0_c6, exnR0_c7, exnR0_c8, exnR0_c9;
  wire [23:0] D_c0;
  reg [23:0] D_c1, D_c2, D_c3, D_c4, D_c5, D_c6, D_c7;
  wire [24:0] psX_c0;
  wire [26:0] betaw14_c0;
  wire [8:0] sel14_c0;
  wire [2:0] q14_c0;
  wire [2:0] q14_copy5_c0;
  reg [26:0] absq14D_c0;
  wire [26:0] w13_c0;
  wire [26:0] betaw13_c0;
  reg [26:0] betaw13_c1;
  wire [8:0] sel13_c0;
  wire [2:0] q13_c0;
  reg [2:0] q13_c1;
  wire [2:0] q13_copy6_c0;
  reg [26:0] absq13D_c0, absq13D_c1;
  wire [26:0] w12_c1;
  wire [26:0] betaw12_c1;
  wire [8:0] sel12_c1;
  wire [2:0] q12_c1;
  wire [2:0] q12_copy7_c1;
  reg [26:0] absq12D_c1;
  wire [26:0] w11_c1;
  wire [26:0] betaw11_c1;
  reg [26:0] betaw11_c2;
  wire [8:0] sel11_c1;
  wire [2:0] q11_c1;
  reg [2:0] q11_c2;
  wire [2:0] q11_copy8_c1;
  reg [26:0] absq11D_c1, absq11D_c2;
  wire [26:0] w10_c2;
  wire [26:0] betaw10_c2;
  wire [8:0] sel10_c2;
  wire [2:0] q10_c2;
  wire [2:0] q10_copy9_c2;
  reg [26:0] absq10D_c2;
  wire [26:0] w9_c2;
  wire [26:0] betaw9_c2;
  reg [26:0] betaw9_c3;
  wire [8:0] sel9_c2;
  wire [2:0] q9_c3;
  wire [2:0] q9_copy10_c2;
  reg [2:0] q9_copy10_c3;
  reg [26:0] absq9D_c3;
  wire [26:0] w8_c3;
  wire [26:0] betaw8_c3;
  reg [26:0] betaw8_c4;
  wire [8:0] sel8_c3;
  wire [2:0] q8_c3;
  reg [2:0] q8_c4;
  wire [2:0] q8_copy11_c3;
  reg [26:0] absq8D_c3, absq8D_c4;
  wire [26:0] w7_c4;
  wire [26:0] betaw7_c4;
  wire [8:0] sel7_c4;
  wire [2:0] q7_c4;
  wire [2:0] q7_copy12_c4;
  reg [26:0] absq7D_c4;
  wire [26:0] w6_c4;
  wire [26:0] betaw6_c4;
  reg [26:0] betaw6_c5;
  wire [8:0] sel6_c4;
  wire [2:0] q6_c4;
  reg [2:0] q6_c5;
  wire [2:0] q6_copy13_c4;
  reg [26:0] absq6D_c4, absq6D_c5;
  wire [26:0] w5_c5;
  wire [26:0] betaw5_c5;
  wire [8:0] sel5_c5;
  wire [2:0] q5_c5;
  wire [2:0] q5_copy14_c5;
  reg [26:0] absq5D_c5;
  wire [26:0] w4_c5;
  wire [26:0] betaw4_c5;
  reg [26:0] betaw4_c6;
  wire [8:0] sel4_c5;
  wire [2:0] q4_c6;
  wire [2:0] q4_copy15_c5;
  reg [2:0] q4_copy15_c6;
  reg [26:0] absq4D_c6;
  wire [26:0] w3_c6;
  wire [26:0] betaw3_c6;
  reg [26:0] betaw3_c7;
  wire [8:0] sel3_c6;
  wire [2:0] q3_c6;
  reg [2:0] q3_c7;
  wire [2:0] q3_copy16_c6;
  reg [26:0] absq3D_c6, absq3D_c7;
  wire [26:0] w2_c7;
  wire [26:0] betaw2_c7;
  wire [8:0] sel2_c7;
  wire [2:0] q2_c7;
  wire [2:0] q2_copy17_c7;
  reg [26:0] absq2D_c7;
  wire [26:0] w1_c7;
  wire [26:0] betaw1_c7;
  reg [26:0] betaw1_c8;
  wire [8:0] sel1_c7;
  wire [2:0] q1_c7;
  reg [2:0] q1_c8;
  wire [2:0] q1_copy18_c7;
  reg [26:0] absq1D_c7, absq1D_c8;
  wire [26:0] w0_c8;
  wire [24:0] wfinal_c8;
  wire qM0_c8;
  wire [1:0] qP14_c0;
  reg [1:0] qP14_c1, qP14_c2, qP14_c3, qP14_c4, qP14_c5, qP14_c6, qP14_c7;
  wire [1:0] qM14_c0;
  reg [1:0] qM14_c1, qM14_c2, qM14_c3, qM14_c4, qM14_c5, qM14_c6, qM14_c7, qM14_c8;
  wire [1:0] qP13_c0;
  reg [1:0] qP13_c1, qP13_c2, qP13_c3, qP13_c4, qP13_c5, qP13_c6, qP13_c7;
  wire [1:0] qM13_c0;
  reg [1:0] qM13_c1, qM13_c2, qM13_c3, qM13_c4, qM13_c5, qM13_c6, qM13_c7, qM13_c8;
  wire [1:0] qP12_c1;
  reg [1:0] qP12_c2, qP12_c3, qP12_c4, qP12_c5, qP12_c6, qP12_c7;
  wire [1:0] qM12_c1;
  reg [1:0] qM12_c2, qM12_c3, qM12_c4, qM12_c5, qM12_c6, qM12_c7, qM12_c8;
  wire [1:0] qP11_c1;
  reg [1:0] qP11_c2, qP11_c3, qP11_c4, qP11_c5, qP11_c6, qP11_c7;
  wire [1:0] qM11_c1;
  reg [1:0] qM11_c2, qM11_c3, qM11_c4, qM11_c5, qM11_c6, qM11_c7, qM11_c8;
  wire [1:0] qP10_c2;
  reg [1:0] qP10_c3, qP10_c4, qP10_c5, qP10_c6, qP10_c7;
  wire [1:0] qM10_c2;
  reg [1:0] qM10_c3, qM10_c4, qM10_c5, qM10_c6, qM10_c7, qM10_c8;
  wire [1:0] qP9_c3;
  reg [1:0] qP9_c4, qP9_c5, qP9_c6, qP9_c7;
  wire [1:0] qM9_c3;
  reg [1:0] qM9_c4, qM9_c5, qM9_c6, qM9_c7, qM9_c8;
  wire [1:0] qP8_c3;
  reg [1:0] qP8_c4, qP8_c5, qP8_c6, qP8_c7;
  wire [1:0] qM8_c3;
  reg [1:0] qM8_c4, qM8_c5, qM8_c6, qM8_c7, qM8_c8;
  wire [1:0] qP7_c4;
  reg [1:0] qP7_c5, qP7_c6, qP7_c7;
  wire [1:0] qM7_c4;
  reg [1:0] qM7_c5, qM7_c6, qM7_c7, qM7_c8;
  wire [1:0] qP6_c4;
  reg [1:0] qP6_c5, qP6_c6, qP6_c7;
  wire [1:0] qM6_c4;
  reg [1:0] qM6_c5, qM6_c6, qM6_c7, qM6_c8;
  wire [1:0] qP5_c5;
  reg [1:0] qP5_c6, qP5_c7;
  wire [1:0] qM5_c5;
  reg [1:0] qM5_c6, qM5_c7, qM5_c8;
  wire [1:0] qP4_c6;
  reg [1:0] qP4_c7;
  wire [1:0] qM4_c6;
  reg [1:0] qM4_c7, qM4_c8;
  wire [1:0] qP3_c6;
  reg [1:0] qP3_c7;
  wire [1:0] qM3_c6;
  reg [1:0] qM3_c7, qM3_c8;
  wire [1:0] qP2_c7;
  wire [1:0] qM2_c7;
  reg [1:0] qM2_c8;
  wire [1:0] qP1_c7;
  wire [1:0] qM1_c7;
  reg [1:0] qM1_c8;
  wire [27:0] qP_c7;
  reg [27:0] qP_c8;
  wire [27:0] qM_c8;
  wire [27:0] quotient_c8;
  wire [25:0] mR_c8;
  reg [25:0] mR_c9;
  wire [23:0] fRnorm_c8;
  reg [23:0] fRnorm_c9;
  wire round_c8;
  reg round_c9;
  wire [9:0] expR1_c9;
  wire [32:0] expfrac_c9;
  wire [32:0] expfracR_c9;
  wire [1:0] exnR_c9;
  wire [1:0] exnRfinal_c9;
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
  assign w13_c0 = (q14_c0[2] == 1'b0) ? (betaw14_c0 - absq14D_c0) : (betaw14_c0 + absq14D_c0);
  assign betaw13_c0 = {w13_c0[24:0], 2'b00};  // multiplication by the radix
  assign sel13_c0 = {betaw13_c0[26:21], D_c0[22:20]};
  selFunction SelFunctionTable13 (
    .X(sel13_c0),
    .Y(q13_copy6_c0)
  );
  assign q13_c0 = q13_copy6_c0;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q13_c0)
      3'b001, 3'b111: absq13D_c0 = {3'b000, D_c0};
      3'b010, 3'b110: absq13D_c0 = {2'b00, D_c0, 1'b0};
      default: absq13D_c0 = 27'b0;
    endcase
  end
  assign w12_c1 = (q13_c1[2] == 1'b0) ? (betaw13_c1 - absq13D_c1) : (betaw13_c1 + absq13D_c1);
  assign betaw12_c1 = {w12_c1[24:0], 2'b00};  // multiplication by the radix
  assign sel12_c1 = {betaw12_c1[26:21], D_c1[22:20]};
  selFunction SelFunctionTable12 (
    .X(sel12_c1),
    .Y(q12_copy7_c1)
  );
  assign q12_c1 = q12_copy7_c1;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q12_c1)
      3'b001, 3'b111: absq12D_c1 = {3'b000, D_c1};
      3'b010, 3'b110: absq12D_c1 = {2'b00, D_c1, 1'b0};
      default: absq12D_c1 = 27'b0;
    endcase
  end
  assign w11_c1 = (q12_c1[2] == 1'b0) ? (betaw12_c1 - absq12D_c1) : (betaw12_c1 + absq12D_c1);
  assign betaw11_c1 = {w11_c1[24:0], 2'b00};  // multiplication by the radix
  assign sel11_c1 = {betaw11_c1[26:21], D_c1[22:20]};
  selFunction SelFunctionTable11 (
    .X(sel11_c1),
    .Y(q11_copy8_c1)
  );
  assign q11_c1 = q11_copy8_c1;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q11_c1)
      3'b001, 3'b111: absq11D_c1 = {3'b000, D_c1};
      3'b010, 3'b110: absq11D_c1 = {2'b00, D_c1, 1'b0};
      default: absq11D_c1 = 27'b0;
    endcase
  end
  assign w10_c2 = (q11_c2[2] == 1'b0) ? (betaw11_c2 - absq11D_c2) : (betaw11_c2 + absq11D_c2);
  assign betaw10_c2 = {w10_c2[24:0], 2'b00};  // multiplication by the radix
  assign sel10_c2 = {betaw10_c2[26:21], D_c2[22:20]};
  selFunction SelFunctionTable10 (
    .X(sel10_c2),
    .Y(q10_copy9_c2)
  );
  assign q10_c2 = q10_copy9_c2;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q10_c2)
      3'b001, 3'b111: absq10D_c2 = {3'b000, D_c2};
      3'b010, 3'b110: absq10D_c2 = {2'b00, D_c2, 1'b0};
      default: absq10D_c2 = 27'b0;
    endcase
  end
  assign w9_c2 = (q10_c2[2] == 1'b0) ? (betaw10_c2 - absq10D_c2) : (betaw10_c2 + absq10D_c2);
  assign betaw9_c2 = {w9_c2[24:0], 2'b00};  // multiplication by the radix
  assign sel9_c2 = {betaw9_c2[26:21], D_c2[22:20]};
  selFunction SelFunctionTable9 (
    .X(sel9_c2),
    .Y(q9_copy10_c2)
  );
  assign q9_c3 = q9_copy10_c3;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q9_c3)
      3'b001, 3'b111: absq9D_c3 = {3'b000, D_c3};
      3'b010, 3'b110: absq9D_c3 = {2'b00, D_c3, 1'b0};
      default: absq9D_c3 = 27'b0;
    endcase
  end
  assign w8_c3 = (q9_c3[2] == 1'b0) ? (betaw9_c3 - absq9D_c3) : (betaw9_c3 + absq9D_c3);
  assign betaw8_c3 = {w8_c3[24:0], 2'b00};  // multiplication by the radix
  assign sel8_c3 = {betaw8_c3[26:21], D_c3[22:20]};
  selFunction SelFunctionTable8 (
    .X(sel8_c3),
    .Y(q8_copy11_c3)
  );
  assign q8_c3 = q8_copy11_c3;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q8_c3)
      3'b001, 3'b111: absq8D_c3 = {3'b000, D_c3};
      3'b010, 3'b110: absq8D_c3 = {2'b00, D_c3, 1'b0};
      default: absq8D_c3 = 27'b0;
    endcase
  end
  assign w7_c4 = (q8_c4[2] == 1'b0) ? (betaw8_c4 - absq8D_c4) : (betaw8_c4 + absq8D_c4);
  assign betaw7_c4 = {w7_c4[24:0], 2'b00};  // multiplication by the radix
  assign sel7_c4 = {betaw7_c4[26:21], D_c4[22:20]};
  selFunction SelFunctionTable7 (
    .X(sel7_c4),
    .Y(q7_copy12_c4)
  );
  assign q7_c4 = q7_copy12_c4;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q7_c4)
      3'b001, 3'b111: absq7D_c4 = {3'b000, D_c4};
      3'b010, 3'b110: absq7D_c4 = {2'b00, D_c4, 1'b0};
      default: absq7D_c4 = 27'b0;
    endcase
  end
  assign w6_c4 = (q7_c4[2] == 1'b0) ? (betaw7_c4 - absq7D_c4) : (betaw7_c4 + absq7D_c4);
  assign betaw6_c4 = {w6_c4[24:0], 2'b00};  // multiplication by the radix
  assign sel6_c4 = {betaw6_c4[26:21], D_c4[22:20]};
  selFunction SelFunctionTable6 (
    .X(sel6_c4),
    .Y(q6_copy13_c4)
  );
  assign q6_c4 = q6_copy13_c4;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q6_c4)
      3'b001, 3'b111: absq6D_c4 = {3'b000, D_c4};
      3'b010, 3'b110: absq6D_c4 = {2'b00, D_c4, 1'b0};
      default: absq6D_c4 = 27'b0;
    endcase
  end
  assign w5_c5 = (q6_c5[2] == 1'b0) ? (betaw6_c5 - absq6D_c5) : (betaw6_c5 + absq6D_c5);
  assign betaw5_c5 = {w5_c5[24:0], 2'b00};  // multiplication by the radix
  assign sel5_c5 = {betaw5_c5[26:21], D_c5[22:20]};
  selFunction SelFunctionTable5 (
    .X(sel5_c5),
    .Y(q5_copy14_c5)
  );
  assign q5_c5 = q5_copy14_c5;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q5_c5)
      3'b001, 3'b111: absq5D_c5 = {3'b000, D_c5};
      3'b010, 3'b110: absq5D_c5 = {2'b00, D_c5, 1'b0};
      default: absq5D_c5 = 27'b0;
    endcase
  end
  assign w4_c5 = (q5_c5[2] == 1'b0) ? (betaw5_c5 - absq5D_c5) : (betaw5_c5 + absq5D_c5);
  assign betaw4_c5 = {w4_c5[24:0], 2'b00};  // multiplication by the radix
  assign sel4_c5 = {betaw4_c5[26:21], D_c5[22:20]};
  selFunction SelFunctionTable4 (
    .X(sel4_c5),
    .Y(q4_copy15_c5)
  );
  assign q4_c6 = q4_copy15_c6;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q4_c6)
      3'b001, 3'b111: absq4D_c6 = {3'b000, D_c6};
      3'b010, 3'b110: absq4D_c6 = {2'b00, D_c6, 1'b0};
      default: absq4D_c6 = 27'b0;
    endcase
  end
  assign w3_c6 = (q4_c6[2] == 1'b0) ? (betaw4_c6 - absq4D_c6) : (betaw4_c6 + absq4D_c6);
  assign betaw3_c6 = {w3_c6[24:0], 2'b00};  // multiplication by the radix
  assign sel3_c6 = {betaw3_c6[26:21], D_c6[22:20]};
  selFunction SelFunctionTable3 (
    .X(sel3_c6),
    .Y(q3_copy16_c6)
  );
  assign q3_c6 = q3_copy16_c6;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q3_c6)
      3'b001, 3'b111: absq3D_c6 = {3'b000, D_c6};
      3'b010, 3'b110: absq3D_c6 = {2'b00, D_c6, 1'b0};
      default: absq3D_c6 = 27'b0;
    endcase
  end
  assign w2_c7 = (q3_c7[2] == 1'b0) ? (betaw3_c7 - absq3D_c7) : (betaw3_c7 + absq3D_c7);
  assign betaw2_c7 = {w2_c7[24:0], 2'b00};  // multiplication by the radix
  assign sel2_c7 = {betaw2_c7[26:21], D_c7[22:20]};
  selFunction SelFunctionTable2 (
    .X(sel2_c7),
    .Y(q2_copy17_c7)
  );
  assign q2_c7 = q2_copy17_c7;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q2_c7)
      3'b001, 3'b111: absq2D_c7 = {3'b000, D_c7};
      3'b010, 3'b110: absq2D_c7 = {2'b00, D_c7, 1'b0};
      default: absq2D_c7 = 27'b0;
    endcase
  end
  assign w1_c7 = (q2_c7[2] == 1'b0) ? (betaw2_c7 - absq2D_c7) : (betaw2_c7 + absq2D_c7);
  assign betaw1_c7 = {w1_c7[24:0], 2'b00};  // multiplication by the radix
  assign sel1_c7 = {betaw1_c7[26:21], D_c7[22:20]};
  selFunction SelFunctionTable1 (
    .X(sel1_c7),
    .Y(q1_copy18_c7)
  );
  assign q1_c7 = q1_copy18_c7;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q1_c7)
      3'b001, 3'b111: absq1D_c7 = {3'b000, D_c7};
      3'b010, 3'b110: absq1D_c7 = {2'b00, D_c7, 1'b0};
      default: absq1D_c7 = 27'b0;
    endcase
  end
  assign w0_c8 = (q1_c8[2] == 1'b0) ? (betaw1_c8 - absq1D_c8) : (betaw1_c8 + absq1D_c8);
  assign wfinal_c8 = w0_c8[24:0];
  assign qM0_c8 = wfinal_c8[24];  // rounding bit is the sign of the remainder
  assign qP14_c0 = q14_c0[1:0];
  assign qM14_c0 = {q14_c0[2], 1'b0};
  assign qP13_c0 = q13_c0[1:0];
  assign qM13_c0 = {q13_c0[2], 1'b0};
  assign qP12_c1 = q12_c1[1:0];
  assign qM12_c1 = {q12_c1[2], 1'b0};
  assign qP11_c1 = q11_c1[1:0];
  assign qM11_c1 = {q11_c1[2], 1'b0};
  assign qP10_c2 = q10_c2[1:0];
  assign qM10_c2 = {q10_c2[2], 1'b0};
  assign qP9_c3 = q9_c3[1:0];
  assign qM9_c3 = {q9_c3[2], 1'b0};
  assign qP8_c3 = q8_c3[1:0];
  assign qM8_c3 = {q8_c3[2], 1'b0};
  assign qP7_c4 = q7_c4[1:0];
  assign qM7_c4 = {q7_c4[2], 1'b0};
  assign qP6_c4 = q6_c4[1:0];
  assign qM6_c4 = {q6_c4[2], 1'b0};
  assign qP5_c5 = q5_c5[1:0];
  assign qM5_c5 = {q5_c5[2], 1'b0};
  assign qP4_c6 = q4_c6[1:0];
  assign qM4_c6 = {q4_c6[2], 1'b0};
  assign qP3_c6 = q3_c6[1:0];
  assign qM3_c6 = {q3_c6[2], 1'b0};
  assign qP2_c7 = q2_c7[1:0];
  assign qM2_c7 = {q2_c7[2], 1'b0};
  assign qP1_c7 = q1_c7[1:0];
  assign qM1_c7 = {q1_c7[2], 1'b0};
  assign qP_c7 = {qP14_c7, qP13_c7, qP12_c7, qP11_c7, qP10_c7, qP9_c7, qP8_c7, qP7_c7, qP6_c7, qP5_c7, qP4_c7, qP3_c7, qP2_c7, qP1_c7};
  assign qM_c8 = {qM14_c8[0], qM13_c8, qM12_c8, qM11_c8, qM10_c8, qM9_c8, qM8_c8, qM7_c8, qM6_c8, qM5_c8, qM4_c8, qM3_c8, qM2_c8, qM1_c8, qM0_c8};
  assign quotient_c8 = qP_c8 - qM_c8;
  // We need a mR in (0, -wf-2) format: 1+wF fraction bits, 1 round bit, and 1 guard bit for the normalisation,
  // quotient is the truncation of the exact quotient to at least 2^(-wF-2) bits
  // now discarding its possible known MSB zeroes, and dropping the possible extra LSB bit (due to radix 4)
  assign mR_c8 = quotient_c8[26:1];
  // normalisation
  assign fRnorm_c8 = (mR_c8[25] == 1'b1) ? mR_c8[24:1] : mR_c8[23:0];  // now fRnorm is a (-1, -wF-1) fraction
  assign round_c8 = fRnorm_c8[0];
  assign expR1_c9 = expR0_c9 + ({3'b000, {6{1'b1}}, mR_c9[25]});  // add back bias
  // final rounding
  assign expfrac_c9 = {expR1_c9, fRnorm_c9[23:1]};
  assign expfracR_c9 = expfrac_c9 + ({32'b0, round_c9});
  assign exnR_c9 = (expfracR_c9[32] == 1'b1) ? 2'b00 : (expfracR_c9[32:31] == 2'b01) ? 2'b10 : 2'b01;  // 00, normal case
  assign exnRfinal_c9 = (exnR0_c9 == 2'b01) ? exnR_c9 : exnR0_c9;
  assign R = {exnRfinal_c9, sR_c9, expfracR_c9[30:0]};

  always @(posedge clk) begin
    if (ce_1) begin
      expR0_c1 <= expR0_c0;
      sR_c1 <= sR_c0;
      exnR0_c1 <= exnR0_c0;
      D_c1 <= D_c0;
      betaw13_c1 <= betaw13_c0;
      q13_c1 <= q13_c0;
      absq13D_c1 <= absq13D_c0;
      qP14_c1 <= qP14_c0;
      qM14_c1 <= qM14_c0;
      qP13_c1 <= qP13_c0;
      qM13_c1 <= qM13_c0;
    end
    if (ce_2) begin
      expR0_c2 <= expR0_c1;
      sR_c2 <= sR_c1;
      exnR0_c2 <= exnR0_c1;
      D_c2 <= D_c1;
      betaw11_c2 <= betaw11_c1;
      q11_c2 <= q11_c1;
      absq11D_c2 <= absq11D_c1;
      qP14_c2 <= qP14_c1;
      qM14_c2 <= qM14_c1;
      qP13_c2 <= qP13_c1;
      qM13_c2 <= qM13_c1;
      qP12_c2 <= qP12_c1;
      qM12_c2 <= qM12_c1;
      qP11_c2 <= qP11_c1;
      qM11_c2 <= qM11_c1;
    end
    if (ce_3) begin
      expR0_c3 <= expR0_c2;
      sR_c3 <= sR_c2;
      exnR0_c3 <= exnR0_c2;
      D_c3 <= D_c2;
      betaw9_c3 <= betaw9_c2;
      q9_copy10_c3 <= q9_copy10_c2;
      qP14_c3 <= qP14_c2;
      qM14_c3 <= qM14_c2;
      qP13_c3 <= qP13_c2;
      qM13_c3 <= qM13_c2;
      qP12_c3 <= qP12_c2;
      qM12_c3 <= qM12_c2;
      qP11_c3 <= qP11_c2;
      qM11_c3 <= qM11_c2;
      qP10_c3 <= qP10_c2;
      qM10_c3 <= qM10_c2;
    end
    if (ce_4) begin
      expR0_c4 <= expR0_c3;
      sR_c4 <= sR_c3;
      exnR0_c4 <= exnR0_c3;
      D_c4 <= D_c3;
      betaw8_c4 <= betaw8_c3;
      q8_c4 <= q8_c3;
      absq8D_c4 <= absq8D_c3;
      qP14_c4 <= qP14_c3;
      qM14_c4 <= qM14_c3;
      qP13_c4 <= qP13_c3;
      qM13_c4 <= qM13_c3;
      qP12_c4 <= qP12_c3;
      qM12_c4 <= qM12_c3;
      qP11_c4 <= qP11_c3;
      qM11_c4 <= qM11_c3;
      qP10_c4 <= qP10_c3;
      qM10_c4 <= qM10_c3;
      qP9_c4 <= qP9_c3;
      qM9_c4 <= qM9_c3;
      qP8_c4 <= qP8_c3;
      qM8_c4 <= qM8_c3;
    end
    if (ce_5) begin
      expR0_c5 <= expR0_c4;
      sR_c5 <= sR_c4;
      exnR0_c5 <= exnR0_c4;
      D_c5 <= D_c4;
      betaw6_c5 <= betaw6_c4;
      q6_c5 <= q6_c4;
      absq6D_c5 <= absq6D_c4;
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
      qP6_c5 <= qP6_c4;
      qM6_c5 <= qM6_c4;
    end
    if (ce_6) begin
      expR0_c6 <= expR0_c5;
      sR_c6 <= sR_c5;
      exnR0_c6 <= exnR0_c5;
      D_c6 <= D_c5;
      betaw4_c6 <= betaw4_c5;
      q4_copy15_c6 <= q4_copy15_c5;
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
    end
    if (ce_7) begin
      expR0_c7 <= expR0_c6;
      sR_c7 <= sR_c6;
      exnR0_c7 <= exnR0_c6;
      D_c7 <= D_c6;
      betaw3_c7 <= betaw3_c6;
      q3_c7 <= q3_c6;
      absq3D_c7 <= absq3D_c6;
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
      qP7_c7 <= qP7_c6;
      qM7_c7 <= qM7_c6;
      qP6_c7 <= qP6_c6;
      qM6_c7 <= qM6_c6;
      qP5_c7 <= qP5_c6;
      qM5_c7 <= qM5_c6;
      qP4_c7 <= qP4_c6;
      qM4_c7 <= qM4_c6;
      qP3_c7 <= qP3_c6;
      qM3_c7 <= qM3_c6;
    end
    if (ce_8) begin
      expR0_c8 <= expR0_c7;
      sR_c8 <= sR_c7;
      exnR0_c8 <= exnR0_c7;
      betaw1_c8 <= betaw1_c7;
      q1_c8 <= q1_c7;
      absq1D_c8 <= absq1D_c7;
      qM14_c8 <= qM14_c7;
      qM13_c8 <= qM13_c7;
      qM12_c8 <= qM12_c7;
      qM11_c8 <= qM11_c7;
      qM10_c8 <= qM10_c7;
      qM9_c8 <= qM9_c7;
      qM8_c8 <= qM8_c7;
      qM7_c8 <= qM7_c7;
      qM6_c8 <= qM6_c7;
      qM5_c8 <= qM5_c7;
      qM4_c8 <= qM4_c7;
      qM3_c8 <= qM3_c7;
      qM2_c8 <= qM2_c7;
      qM1_c8 <= qM1_c7;
      qP_c8 <= qP_c7;
    end
    if (ce_9) begin
      expR0_c9 <= expR0_c8;
      sR_c9 <= sR_c8;
      exnR0_c9 <= exnR0_c8;
      mR_c9 <= mR_c8;
      fRnorm_c9 <= fRnorm_c8;
      round_c9 <= round_c8;
    end
  end
endmodule
