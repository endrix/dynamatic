`timescale 1ns/1ps
// FloPoCo's double-precision divider of the VHDL route, 63 stages
// (FloatingPointDivider_64_4_345000 and the entities it instantiates,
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
// digits. Pipeline depth 63 cycles (FloPoCo's target: Kintex7 at 800 MHz).
// FloPoCo operator by Maxime Christ, Florent de Dinechin (2015).
module FloatingPointDivider_64_4_345000 (
  input clk, input ce_1, input ce_2, input ce_3, input ce_4, input ce_5, input ce_6, input ce_7, input ce_8, input ce_9, input ce_10, input ce_11, input ce_12, input ce_13, input ce_14, input ce_15, input ce_16, input ce_17, input ce_18, input ce_19, input ce_20, input ce_21, input ce_22, input ce_23, input ce_24, input ce_25, input ce_26, input ce_27, input ce_28, input ce_29, input ce_30, input ce_31, input ce_32, input ce_33, input ce_34, input ce_35, input ce_36, input ce_37, input ce_38, input ce_39, input ce_40, input ce_41, input ce_42, input ce_43, input ce_44, input ce_45, input ce_46, input ce_47, input ce_48, input ce_49, input ce_50, input ce_51, input ce_52, input ce_53, input ce_54, input ce_55, input ce_56, input ce_57, input ce_58, input ce_59, input ce_60, input ce_61, input ce_62, input ce_63,
  input [65:0] X,
  input [65:0] Y,
  output [65:0] R
);
  wire [52:0] fX_c0;
  wire [52:0] fY_c0;
  wire [12:0] expR0_c0;
  reg [12:0] expR0_c1, expR0_c2, expR0_c3, expR0_c4, expR0_c5, expR0_c6, expR0_c7, expR0_c8, expR0_c9, expR0_c10, expR0_c11, expR0_c12, expR0_c13, expR0_c14, expR0_c15, expR0_c16, expR0_c17, expR0_c18, expR0_c19, expR0_c20, expR0_c21, expR0_c22, expR0_c23, expR0_c24, expR0_c25, expR0_c26, expR0_c27, expR0_c28, expR0_c29, expR0_c30, expR0_c31, expR0_c32, expR0_c33, expR0_c34, expR0_c35, expR0_c36, expR0_c37, expR0_c38, expR0_c39, expR0_c40, expR0_c41, expR0_c42, expR0_c43, expR0_c44, expR0_c45, expR0_c46, expR0_c47, expR0_c48, expR0_c49, expR0_c50, expR0_c51, expR0_c52, expR0_c53, expR0_c54, expR0_c55, expR0_c56, expR0_c57, expR0_c58, expR0_c59, expR0_c60, expR0_c61, expR0_c62;
  wire sR_c0;
  reg sR_c1, sR_c2, sR_c3, sR_c4, sR_c5, sR_c6, sR_c7, sR_c8, sR_c9, sR_c10, sR_c11, sR_c12, sR_c13, sR_c14, sR_c15, sR_c16, sR_c17, sR_c18, sR_c19, sR_c20, sR_c21, sR_c22, sR_c23, sR_c24, sR_c25, sR_c26, sR_c27, sR_c28, sR_c29, sR_c30, sR_c31, sR_c32, sR_c33, sR_c34, sR_c35, sR_c36, sR_c37, sR_c38, sR_c39, sR_c40, sR_c41, sR_c42, sR_c43, sR_c44, sR_c45, sR_c46, sR_c47, sR_c48, sR_c49, sR_c50, sR_c51, sR_c52, sR_c53, sR_c54, sR_c55, sR_c56, sR_c57, sR_c58, sR_c59, sR_c60, sR_c61, sR_c62, sR_c63;
  wire [3:0] exnXY_c0;
  reg [1:0] exnR0_c0, exnR0_c1, exnR0_c2, exnR0_c3, exnR0_c4, exnR0_c5, exnR0_c6, exnR0_c7, exnR0_c8, exnR0_c9, exnR0_c10, exnR0_c11, exnR0_c12, exnR0_c13, exnR0_c14, exnR0_c15, exnR0_c16, exnR0_c17, exnR0_c18, exnR0_c19, exnR0_c20, exnR0_c21, exnR0_c22, exnR0_c23, exnR0_c24, exnR0_c25, exnR0_c26, exnR0_c27, exnR0_c28, exnR0_c29, exnR0_c30, exnR0_c31, exnR0_c32, exnR0_c33, exnR0_c34, exnR0_c35, exnR0_c36, exnR0_c37, exnR0_c38, exnR0_c39, exnR0_c40, exnR0_c41, exnR0_c42, exnR0_c43, exnR0_c44, exnR0_c45, exnR0_c46, exnR0_c47, exnR0_c48, exnR0_c49, exnR0_c50, exnR0_c51, exnR0_c52, exnR0_c53, exnR0_c54, exnR0_c55, exnR0_c56, exnR0_c57, exnR0_c58, exnR0_c59, exnR0_c60, exnR0_c61, exnR0_c62, exnR0_c63;
  wire [52:0] D_c0;
  reg [52:0] D_c1, D_c2, D_c3, D_c4, D_c5, D_c6, D_c7, D_c8, D_c9, D_c10, D_c11, D_c12, D_c13, D_c14, D_c15, D_c16, D_c17, D_c18, D_c19, D_c20, D_c21, D_c22, D_c23, D_c24, D_c25, D_c26, D_c27, D_c28, D_c29, D_c30, D_c31, D_c32, D_c33, D_c34, D_c35, D_c36, D_c37, D_c38, D_c39, D_c40, D_c41, D_c42, D_c43, D_c44, D_c45, D_c46, D_c47, D_c48, D_c49, D_c50, D_c51, D_c52, D_c53, D_c54, D_c55, D_c56, D_c57, D_c58;
  wire [53:0] psX_c0;
  wire [55:0] betaw28_c0;
  reg [55:0] betaw28_c1, betaw28_c2;
  wire [8:0] sel28_c0;
  wire [2:0] q28_c0;
  reg [2:0] q28_c1, q28_c2;
  wire [2:0] q28_copy5_c0;
  reg [55:0] absq28D_c0, absq28D_c1, absq28D_c2;
  wire [55:0] w27_c2;
  wire [55:0] betaw27_c2;
  reg [55:0] betaw27_c3, betaw27_c4;
  wire [8:0] sel27_c2;
  wire [2:0] q27_c2;
  reg [2:0] q27_c3, q27_c4;
  wire [2:0] q27_copy6_c2;
  reg [55:0] absq27D_c2, absq27D_c3, absq27D_c4;
  wire [55:0] w26_c4;
  wire [55:0] betaw26_c4;
  reg [55:0] betaw26_c5, betaw26_c6;
  wire [8:0] sel26_c4;
  wire [2:0] q26_c4;
  reg [2:0] q26_c5, q26_c6;
  wire [2:0] q26_copy7_c4;
  reg [55:0] absq26D_c4, absq26D_c5, absq26D_c6;
  wire [55:0] w25_c6;
  wire [55:0] betaw25_c6;
  reg [55:0] betaw25_c7, betaw25_c8;
  wire [8:0] sel25_c6;
  wire [2:0] q25_c6;
  reg [2:0] q25_c7, q25_c8;
  wire [2:0] q25_copy8_c6;
  reg [55:0] absq25D_c6, absq25D_c7, absq25D_c8;
  wire [55:0] w24_c8;
  wire [55:0] betaw24_c8;
  reg [55:0] betaw24_c9, betaw24_c10;
  wire [8:0] sel24_c8;
  wire [2:0] q24_c9;
  reg [2:0] q24_c10;
  wire [2:0] q24_copy9_c8;
  reg [2:0] q24_copy9_c9;
  reg [55:0] absq24D_c9, absq24D_c10;
  wire [55:0] w23_c10;
  wire [55:0] betaw23_c10;
  reg [55:0] betaw23_c11, betaw23_c12;
  wire [8:0] sel23_c10;
  wire [2:0] q23_c11;
  reg [2:0] q23_c12;
  wire [2:0] q23_copy10_c10;
  reg [2:0] q23_copy10_c11;
  reg [55:0] absq23D_c11, absq23D_c12;
  wire [55:0] w22_c12;
  wire [55:0] betaw22_c12;
  reg [55:0] betaw22_c13, betaw22_c14, betaw22_c15;
  wire [8:0] sel22_c12;
  wire [2:0] q22_c13;
  reg [2:0] q22_c14, q22_c15;
  wire [2:0] q22_copy11_c12;
  reg [2:0] q22_copy11_c13;
  reg [55:0] absq22D_c13, absq22D_c14, absq22D_c15;
  wire [55:0] w21_c15;
  wire [55:0] betaw21_c15;
  reg [55:0] betaw21_c16, betaw21_c17;
  wire [8:0] sel21_c15;
  wire [2:0] q21_c15;
  reg [2:0] q21_c16, q21_c17;
  wire [2:0] q21_copy12_c15;
  reg [55:0] absq21D_c15, absq21D_c16, absq21D_c17;
  wire [55:0] w20_c17;
  wire [55:0] betaw20_c17;
  reg [55:0] betaw20_c18, betaw20_c19;
  wire [8:0] sel20_c17;
  wire [2:0] q20_c17;
  reg [2:0] q20_c18, q20_c19;
  wire [2:0] q20_copy13_c17;
  reg [55:0] absq20D_c17, absq20D_c18, absq20D_c19;
  wire [55:0] w19_c19;
  wire [55:0] betaw19_c19;
  reg [55:0] betaw19_c20, betaw19_c21;
  wire [8:0] sel19_c19;
  wire [2:0] q19_c19;
  reg [2:0] q19_c20, q19_c21;
  wire [2:0] q19_copy14_c19;
  reg [55:0] absq19D_c19, absq19D_c20, absq19D_c21;
  wire [55:0] w18_c21;
  wire [55:0] betaw18_c21;
  reg [55:0] betaw18_c22, betaw18_c23;
  wire [8:0] sel18_c21;
  wire [2:0] q18_c22;
  reg [2:0] q18_c23;
  wire [2:0] q18_copy15_c21;
  reg [2:0] q18_copy15_c22;
  reg [55:0] absq18D_c22, absq18D_c23;
  wire [55:0] w17_c23;
  wire [55:0] betaw17_c23;
  reg [55:0] betaw17_c24, betaw17_c25;
  wire [8:0] sel17_c23;
  wire [2:0] q17_c24;
  reg [2:0] q17_c25;
  wire [2:0] q17_copy16_c23;
  reg [2:0] q17_copy16_c24;
  reg [55:0] absq17D_c24, absq17D_c25;
  wire [55:0] w16_c25;
  wire [55:0] betaw16_c25;
  reg [55:0] betaw16_c26, betaw16_c27;
  wire [8:0] sel16_c25;
  wire [2:0] q16_c26;
  reg [2:0] q16_c27;
  wire [2:0] q16_copy17_c25;
  reg [2:0] q16_copy17_c26;
  reg [55:0] absq16D_c26, absq16D_c27;
  wire [55:0] w15_c27;
  wire [55:0] betaw15_c27;
  reg [55:0] betaw15_c28, betaw15_c29, betaw15_c30;
  wire [8:0] sel15_c27;
  wire [2:0] q15_c28;
  reg [2:0] q15_c29, q15_c30;
  wire [2:0] q15_copy18_c27;
  reg [2:0] q15_copy18_c28;
  reg [55:0] absq15D_c28, absq15D_c29, absq15D_c30;
  wire [55:0] w14_c30;
  wire [55:0] betaw14_c30;
  reg [55:0] betaw14_c31, betaw14_c32;
  wire [8:0] sel14_c30;
  wire [2:0] q14_c30;
  reg [2:0] q14_c31, q14_c32;
  wire [2:0] q14_copy19_c30;
  reg [55:0] absq14D_c30, absq14D_c31, absq14D_c32;
  wire [55:0] w13_c32;
  wire [55:0] betaw13_c32;
  reg [55:0] betaw13_c33, betaw13_c34;
  wire [8:0] sel13_c32;
  wire [2:0] q13_c32;
  reg [2:0] q13_c33, q13_c34;
  wire [2:0] q13_copy20_c32;
  reg [55:0] absq13D_c32, absq13D_c33, absq13D_c34;
  wire [55:0] w12_c34;
  wire [55:0] betaw12_c34;
  reg [55:0] betaw12_c35, betaw12_c36;
  wire [8:0] sel12_c34;
  wire [2:0] q12_c34;
  reg [2:0] q12_c35, q12_c36;
  wire [2:0] q12_copy21_c34;
  reg [55:0] absq12D_c34, absq12D_c35, absq12D_c36;
  wire [55:0] w11_c36;
  wire [55:0] betaw11_c36;
  reg [55:0] betaw11_c37, betaw11_c38;
  wire [8:0] sel11_c36;
  wire [2:0] q11_c37;
  reg [2:0] q11_c38;
  wire [2:0] q11_copy22_c36;
  reg [2:0] q11_copy22_c37;
  reg [55:0] absq11D_c37, absq11D_c38;
  wire [55:0] w10_c38;
  wire [55:0] betaw10_c38;
  reg [55:0] betaw10_c39, betaw10_c40;
  wire [8:0] sel10_c38;
  wire [2:0] q10_c39;
  reg [2:0] q10_c40;
  wire [2:0] q10_copy23_c38;
  reg [2:0] q10_copy23_c39;
  reg [55:0] absq10D_c39, absq10D_c40;
  wire [55:0] w9_c40;
  wire [55:0] betaw9_c40;
  reg [55:0] betaw9_c41, betaw9_c42;
  wire [8:0] sel9_c40;
  wire [2:0] q9_c41;
  reg [2:0] q9_c42;
  wire [2:0] q9_copy24_c40;
  reg [2:0] q9_copy24_c41;
  reg [55:0] absq9D_c41, absq9D_c42;
  wire [55:0] w8_c42;
  wire [55:0] betaw8_c42;
  reg [55:0] betaw8_c43, betaw8_c44, betaw8_c45;
  wire [8:0] sel8_c42;
  wire [2:0] q8_c43;
  reg [2:0] q8_c44, q8_c45;
  wire [2:0] q8_copy25_c42;
  reg [2:0] q8_copy25_c43;
  reg [55:0] absq8D_c43, absq8D_c44, absq8D_c45;
  wire [55:0] w7_c45;
  wire [55:0] betaw7_c45;
  reg [55:0] betaw7_c46, betaw7_c47;
  wire [8:0] sel7_c45;
  wire [2:0] q7_c45;
  reg [2:0] q7_c46, q7_c47;
  wire [2:0] q7_copy26_c45;
  reg [55:0] absq7D_c45, absq7D_c46, absq7D_c47;
  wire [55:0] w6_c47;
  wire [55:0] betaw6_c47;
  reg [55:0] betaw6_c48, betaw6_c49;
  wire [8:0] sel6_c47;
  wire [2:0] q6_c47;
  reg [2:0] q6_c48, q6_c49;
  wire [2:0] q6_copy27_c47;
  reg [55:0] absq6D_c47, absq6D_c48, absq6D_c49;
  wire [55:0] w5_c49;
  wire [55:0] betaw5_c49;
  reg [55:0] betaw5_c50, betaw5_c51;
  wire [8:0] sel5_c49;
  wire [2:0] q5_c49;
  reg [2:0] q5_c50, q5_c51;
  wire [2:0] q5_copy28_c49;
  reg [55:0] absq5D_c49, absq5D_c50, absq5D_c51;
  wire [55:0] w4_c51;
  wire [55:0] betaw4_c51;
  reg [55:0] betaw4_c52, betaw4_c53;
  wire [8:0] sel4_c51;
  wire [2:0] q4_c52;
  reg [2:0] q4_c53;
  wire [2:0] q4_copy29_c51;
  reg [2:0] q4_copy29_c52;
  reg [55:0] absq4D_c52, absq4D_c53;
  wire [55:0] w3_c53;
  wire [55:0] betaw3_c53;
  reg [55:0] betaw3_c54, betaw3_c55;
  wire [8:0] sel3_c53;
  wire [2:0] q3_c54;
  reg [2:0] q3_c55;
  wire [2:0] q3_copy30_c53;
  reg [2:0] q3_copy30_c54;
  reg [55:0] absq3D_c54, absq3D_c55;
  wire [55:0] w2_c55;
  wire [55:0] betaw2_c55;
  reg [55:0] betaw2_c56, betaw2_c57, betaw2_c58;
  wire [8:0] sel2_c55;
  wire [2:0] q2_c56;
  reg [2:0] q2_c57, q2_c58;
  wire [2:0] q2_copy31_c55;
  reg [2:0] q2_copy31_c56;
  reg [55:0] absq2D_c56, absq2D_c57, absq2D_c58;
  wire [55:0] w1_c58;
  wire [55:0] betaw1_c58;
  reg [55:0] betaw1_c59, betaw1_c60;
  wire [8:0] sel1_c58;
  wire [2:0] q1_c58;
  reg [2:0] q1_c59, q1_c60;
  wire [2:0] q1_copy32_c58;
  reg [55:0] absq1D_c58, absq1D_c59, absq1D_c60;
  wire [55:0] w0_c60;
  wire [53:0] wfinal_c60;
  wire qM0_c60;
  wire [1:0] qP28_c0;
  reg [1:0] qP28_c1, qP28_c2, qP28_c3, qP28_c4, qP28_c5, qP28_c6, qP28_c7, qP28_c8, qP28_c9, qP28_c10, qP28_c11, qP28_c12, qP28_c13, qP28_c14, qP28_c15, qP28_c16, qP28_c17, qP28_c18, qP28_c19, qP28_c20, qP28_c21, qP28_c22, qP28_c23, qP28_c24, qP28_c25, qP28_c26, qP28_c27, qP28_c28, qP28_c29, qP28_c30, qP28_c31, qP28_c32, qP28_c33, qP28_c34, qP28_c35, qP28_c36, qP28_c37, qP28_c38, qP28_c39, qP28_c40, qP28_c41, qP28_c42, qP28_c43, qP28_c44, qP28_c45, qP28_c46, qP28_c47, qP28_c48, qP28_c49, qP28_c50, qP28_c51, qP28_c52, qP28_c53, qP28_c54, qP28_c55, qP28_c56, qP28_c57, qP28_c58;
  wire [1:0] qM28_c0;
  reg [1:0] qM28_c1, qM28_c2, qM28_c3, qM28_c4, qM28_c5, qM28_c6, qM28_c7, qM28_c8, qM28_c9, qM28_c10, qM28_c11, qM28_c12, qM28_c13, qM28_c14, qM28_c15, qM28_c16, qM28_c17, qM28_c18, qM28_c19, qM28_c20, qM28_c21, qM28_c22, qM28_c23, qM28_c24, qM28_c25, qM28_c26, qM28_c27, qM28_c28, qM28_c29, qM28_c30, qM28_c31, qM28_c32, qM28_c33, qM28_c34, qM28_c35, qM28_c36, qM28_c37, qM28_c38, qM28_c39, qM28_c40, qM28_c41, qM28_c42, qM28_c43, qM28_c44, qM28_c45, qM28_c46, qM28_c47, qM28_c48, qM28_c49, qM28_c50, qM28_c51, qM28_c52, qM28_c53, qM28_c54, qM28_c55, qM28_c56, qM28_c57, qM28_c58, qM28_c59, qM28_c60;
  wire [1:0] qP27_c2;
  reg [1:0] qP27_c3, qP27_c4, qP27_c5, qP27_c6, qP27_c7, qP27_c8, qP27_c9, qP27_c10, qP27_c11, qP27_c12, qP27_c13, qP27_c14, qP27_c15, qP27_c16, qP27_c17, qP27_c18, qP27_c19, qP27_c20, qP27_c21, qP27_c22, qP27_c23, qP27_c24, qP27_c25, qP27_c26, qP27_c27, qP27_c28, qP27_c29, qP27_c30, qP27_c31, qP27_c32, qP27_c33, qP27_c34, qP27_c35, qP27_c36, qP27_c37, qP27_c38, qP27_c39, qP27_c40, qP27_c41, qP27_c42, qP27_c43, qP27_c44, qP27_c45, qP27_c46, qP27_c47, qP27_c48, qP27_c49, qP27_c50, qP27_c51, qP27_c52, qP27_c53, qP27_c54, qP27_c55, qP27_c56, qP27_c57, qP27_c58;
  wire [1:0] qM27_c2;
  reg [1:0] qM27_c3, qM27_c4, qM27_c5, qM27_c6, qM27_c7, qM27_c8, qM27_c9, qM27_c10, qM27_c11, qM27_c12, qM27_c13, qM27_c14, qM27_c15, qM27_c16, qM27_c17, qM27_c18, qM27_c19, qM27_c20, qM27_c21, qM27_c22, qM27_c23, qM27_c24, qM27_c25, qM27_c26, qM27_c27, qM27_c28, qM27_c29, qM27_c30, qM27_c31, qM27_c32, qM27_c33, qM27_c34, qM27_c35, qM27_c36, qM27_c37, qM27_c38, qM27_c39, qM27_c40, qM27_c41, qM27_c42, qM27_c43, qM27_c44, qM27_c45, qM27_c46, qM27_c47, qM27_c48, qM27_c49, qM27_c50, qM27_c51, qM27_c52, qM27_c53, qM27_c54, qM27_c55, qM27_c56, qM27_c57, qM27_c58, qM27_c59, qM27_c60;
  wire [1:0] qP26_c4;
  reg [1:0] qP26_c5, qP26_c6, qP26_c7, qP26_c8, qP26_c9, qP26_c10, qP26_c11, qP26_c12, qP26_c13, qP26_c14, qP26_c15, qP26_c16, qP26_c17, qP26_c18, qP26_c19, qP26_c20, qP26_c21, qP26_c22, qP26_c23, qP26_c24, qP26_c25, qP26_c26, qP26_c27, qP26_c28, qP26_c29, qP26_c30, qP26_c31, qP26_c32, qP26_c33, qP26_c34, qP26_c35, qP26_c36, qP26_c37, qP26_c38, qP26_c39, qP26_c40, qP26_c41, qP26_c42, qP26_c43, qP26_c44, qP26_c45, qP26_c46, qP26_c47, qP26_c48, qP26_c49, qP26_c50, qP26_c51, qP26_c52, qP26_c53, qP26_c54, qP26_c55, qP26_c56, qP26_c57, qP26_c58;
  wire [1:0] qM26_c4;
  reg [1:0] qM26_c5, qM26_c6, qM26_c7, qM26_c8, qM26_c9, qM26_c10, qM26_c11, qM26_c12, qM26_c13, qM26_c14, qM26_c15, qM26_c16, qM26_c17, qM26_c18, qM26_c19, qM26_c20, qM26_c21, qM26_c22, qM26_c23, qM26_c24, qM26_c25, qM26_c26, qM26_c27, qM26_c28, qM26_c29, qM26_c30, qM26_c31, qM26_c32, qM26_c33, qM26_c34, qM26_c35, qM26_c36, qM26_c37, qM26_c38, qM26_c39, qM26_c40, qM26_c41, qM26_c42, qM26_c43, qM26_c44, qM26_c45, qM26_c46, qM26_c47, qM26_c48, qM26_c49, qM26_c50, qM26_c51, qM26_c52, qM26_c53, qM26_c54, qM26_c55, qM26_c56, qM26_c57, qM26_c58, qM26_c59, qM26_c60;
  wire [1:0] qP25_c6;
  reg [1:0] qP25_c7, qP25_c8, qP25_c9, qP25_c10, qP25_c11, qP25_c12, qP25_c13, qP25_c14, qP25_c15, qP25_c16, qP25_c17, qP25_c18, qP25_c19, qP25_c20, qP25_c21, qP25_c22, qP25_c23, qP25_c24, qP25_c25, qP25_c26, qP25_c27, qP25_c28, qP25_c29, qP25_c30, qP25_c31, qP25_c32, qP25_c33, qP25_c34, qP25_c35, qP25_c36, qP25_c37, qP25_c38, qP25_c39, qP25_c40, qP25_c41, qP25_c42, qP25_c43, qP25_c44, qP25_c45, qP25_c46, qP25_c47, qP25_c48, qP25_c49, qP25_c50, qP25_c51, qP25_c52, qP25_c53, qP25_c54, qP25_c55, qP25_c56, qP25_c57, qP25_c58;
  wire [1:0] qM25_c6;
  reg [1:0] qM25_c7, qM25_c8, qM25_c9, qM25_c10, qM25_c11, qM25_c12, qM25_c13, qM25_c14, qM25_c15, qM25_c16, qM25_c17, qM25_c18, qM25_c19, qM25_c20, qM25_c21, qM25_c22, qM25_c23, qM25_c24, qM25_c25, qM25_c26, qM25_c27, qM25_c28, qM25_c29, qM25_c30, qM25_c31, qM25_c32, qM25_c33, qM25_c34, qM25_c35, qM25_c36, qM25_c37, qM25_c38, qM25_c39, qM25_c40, qM25_c41, qM25_c42, qM25_c43, qM25_c44, qM25_c45, qM25_c46, qM25_c47, qM25_c48, qM25_c49, qM25_c50, qM25_c51, qM25_c52, qM25_c53, qM25_c54, qM25_c55, qM25_c56, qM25_c57, qM25_c58, qM25_c59, qM25_c60;
  wire [1:0] qP24_c9;
  reg [1:0] qP24_c10, qP24_c11, qP24_c12, qP24_c13, qP24_c14, qP24_c15, qP24_c16, qP24_c17, qP24_c18, qP24_c19, qP24_c20, qP24_c21, qP24_c22, qP24_c23, qP24_c24, qP24_c25, qP24_c26, qP24_c27, qP24_c28, qP24_c29, qP24_c30, qP24_c31, qP24_c32, qP24_c33, qP24_c34, qP24_c35, qP24_c36, qP24_c37, qP24_c38, qP24_c39, qP24_c40, qP24_c41, qP24_c42, qP24_c43, qP24_c44, qP24_c45, qP24_c46, qP24_c47, qP24_c48, qP24_c49, qP24_c50, qP24_c51, qP24_c52, qP24_c53, qP24_c54, qP24_c55, qP24_c56, qP24_c57, qP24_c58;
  wire [1:0] qM24_c9;
  reg [1:0] qM24_c10, qM24_c11, qM24_c12, qM24_c13, qM24_c14, qM24_c15, qM24_c16, qM24_c17, qM24_c18, qM24_c19, qM24_c20, qM24_c21, qM24_c22, qM24_c23, qM24_c24, qM24_c25, qM24_c26, qM24_c27, qM24_c28, qM24_c29, qM24_c30, qM24_c31, qM24_c32, qM24_c33, qM24_c34, qM24_c35, qM24_c36, qM24_c37, qM24_c38, qM24_c39, qM24_c40, qM24_c41, qM24_c42, qM24_c43, qM24_c44, qM24_c45, qM24_c46, qM24_c47, qM24_c48, qM24_c49, qM24_c50, qM24_c51, qM24_c52, qM24_c53, qM24_c54, qM24_c55, qM24_c56, qM24_c57, qM24_c58, qM24_c59, qM24_c60;
  wire [1:0] qP23_c11;
  reg [1:0] qP23_c12, qP23_c13, qP23_c14, qP23_c15, qP23_c16, qP23_c17, qP23_c18, qP23_c19, qP23_c20, qP23_c21, qP23_c22, qP23_c23, qP23_c24, qP23_c25, qP23_c26, qP23_c27, qP23_c28, qP23_c29, qP23_c30, qP23_c31, qP23_c32, qP23_c33, qP23_c34, qP23_c35, qP23_c36, qP23_c37, qP23_c38, qP23_c39, qP23_c40, qP23_c41, qP23_c42, qP23_c43, qP23_c44, qP23_c45, qP23_c46, qP23_c47, qP23_c48, qP23_c49, qP23_c50, qP23_c51, qP23_c52, qP23_c53, qP23_c54, qP23_c55, qP23_c56, qP23_c57, qP23_c58;
  wire [1:0] qM23_c11;
  reg [1:0] qM23_c12, qM23_c13, qM23_c14, qM23_c15, qM23_c16, qM23_c17, qM23_c18, qM23_c19, qM23_c20, qM23_c21, qM23_c22, qM23_c23, qM23_c24, qM23_c25, qM23_c26, qM23_c27, qM23_c28, qM23_c29, qM23_c30, qM23_c31, qM23_c32, qM23_c33, qM23_c34, qM23_c35, qM23_c36, qM23_c37, qM23_c38, qM23_c39, qM23_c40, qM23_c41, qM23_c42, qM23_c43, qM23_c44, qM23_c45, qM23_c46, qM23_c47, qM23_c48, qM23_c49, qM23_c50, qM23_c51, qM23_c52, qM23_c53, qM23_c54, qM23_c55, qM23_c56, qM23_c57, qM23_c58, qM23_c59, qM23_c60;
  wire [1:0] qP22_c13;
  reg [1:0] qP22_c14, qP22_c15, qP22_c16, qP22_c17, qP22_c18, qP22_c19, qP22_c20, qP22_c21, qP22_c22, qP22_c23, qP22_c24, qP22_c25, qP22_c26, qP22_c27, qP22_c28, qP22_c29, qP22_c30, qP22_c31, qP22_c32, qP22_c33, qP22_c34, qP22_c35, qP22_c36, qP22_c37, qP22_c38, qP22_c39, qP22_c40, qP22_c41, qP22_c42, qP22_c43, qP22_c44, qP22_c45, qP22_c46, qP22_c47, qP22_c48, qP22_c49, qP22_c50, qP22_c51, qP22_c52, qP22_c53, qP22_c54, qP22_c55, qP22_c56, qP22_c57, qP22_c58;
  wire [1:0] qM22_c13;
  reg [1:0] qM22_c14, qM22_c15, qM22_c16, qM22_c17, qM22_c18, qM22_c19, qM22_c20, qM22_c21, qM22_c22, qM22_c23, qM22_c24, qM22_c25, qM22_c26, qM22_c27, qM22_c28, qM22_c29, qM22_c30, qM22_c31, qM22_c32, qM22_c33, qM22_c34, qM22_c35, qM22_c36, qM22_c37, qM22_c38, qM22_c39, qM22_c40, qM22_c41, qM22_c42, qM22_c43, qM22_c44, qM22_c45, qM22_c46, qM22_c47, qM22_c48, qM22_c49, qM22_c50, qM22_c51, qM22_c52, qM22_c53, qM22_c54, qM22_c55, qM22_c56, qM22_c57, qM22_c58, qM22_c59, qM22_c60;
  wire [1:0] qP21_c15;
  reg [1:0] qP21_c16, qP21_c17, qP21_c18, qP21_c19, qP21_c20, qP21_c21, qP21_c22, qP21_c23, qP21_c24, qP21_c25, qP21_c26, qP21_c27, qP21_c28, qP21_c29, qP21_c30, qP21_c31, qP21_c32, qP21_c33, qP21_c34, qP21_c35, qP21_c36, qP21_c37, qP21_c38, qP21_c39, qP21_c40, qP21_c41, qP21_c42, qP21_c43, qP21_c44, qP21_c45, qP21_c46, qP21_c47, qP21_c48, qP21_c49, qP21_c50, qP21_c51, qP21_c52, qP21_c53, qP21_c54, qP21_c55, qP21_c56, qP21_c57, qP21_c58;
  wire [1:0] qM21_c15;
  reg [1:0] qM21_c16, qM21_c17, qM21_c18, qM21_c19, qM21_c20, qM21_c21, qM21_c22, qM21_c23, qM21_c24, qM21_c25, qM21_c26, qM21_c27, qM21_c28, qM21_c29, qM21_c30, qM21_c31, qM21_c32, qM21_c33, qM21_c34, qM21_c35, qM21_c36, qM21_c37, qM21_c38, qM21_c39, qM21_c40, qM21_c41, qM21_c42, qM21_c43, qM21_c44, qM21_c45, qM21_c46, qM21_c47, qM21_c48, qM21_c49, qM21_c50, qM21_c51, qM21_c52, qM21_c53, qM21_c54, qM21_c55, qM21_c56, qM21_c57, qM21_c58, qM21_c59, qM21_c60;
  wire [1:0] qP20_c17;
  reg [1:0] qP20_c18, qP20_c19, qP20_c20, qP20_c21, qP20_c22, qP20_c23, qP20_c24, qP20_c25, qP20_c26, qP20_c27, qP20_c28, qP20_c29, qP20_c30, qP20_c31, qP20_c32, qP20_c33, qP20_c34, qP20_c35, qP20_c36, qP20_c37, qP20_c38, qP20_c39, qP20_c40, qP20_c41, qP20_c42, qP20_c43, qP20_c44, qP20_c45, qP20_c46, qP20_c47, qP20_c48, qP20_c49, qP20_c50, qP20_c51, qP20_c52, qP20_c53, qP20_c54, qP20_c55, qP20_c56, qP20_c57, qP20_c58;
  wire [1:0] qM20_c17;
  reg [1:0] qM20_c18, qM20_c19, qM20_c20, qM20_c21, qM20_c22, qM20_c23, qM20_c24, qM20_c25, qM20_c26, qM20_c27, qM20_c28, qM20_c29, qM20_c30, qM20_c31, qM20_c32, qM20_c33, qM20_c34, qM20_c35, qM20_c36, qM20_c37, qM20_c38, qM20_c39, qM20_c40, qM20_c41, qM20_c42, qM20_c43, qM20_c44, qM20_c45, qM20_c46, qM20_c47, qM20_c48, qM20_c49, qM20_c50, qM20_c51, qM20_c52, qM20_c53, qM20_c54, qM20_c55, qM20_c56, qM20_c57, qM20_c58, qM20_c59, qM20_c60;
  wire [1:0] qP19_c19;
  reg [1:0] qP19_c20, qP19_c21, qP19_c22, qP19_c23, qP19_c24, qP19_c25, qP19_c26, qP19_c27, qP19_c28, qP19_c29, qP19_c30, qP19_c31, qP19_c32, qP19_c33, qP19_c34, qP19_c35, qP19_c36, qP19_c37, qP19_c38, qP19_c39, qP19_c40, qP19_c41, qP19_c42, qP19_c43, qP19_c44, qP19_c45, qP19_c46, qP19_c47, qP19_c48, qP19_c49, qP19_c50, qP19_c51, qP19_c52, qP19_c53, qP19_c54, qP19_c55, qP19_c56, qP19_c57, qP19_c58;
  wire [1:0] qM19_c19;
  reg [1:0] qM19_c20, qM19_c21, qM19_c22, qM19_c23, qM19_c24, qM19_c25, qM19_c26, qM19_c27, qM19_c28, qM19_c29, qM19_c30, qM19_c31, qM19_c32, qM19_c33, qM19_c34, qM19_c35, qM19_c36, qM19_c37, qM19_c38, qM19_c39, qM19_c40, qM19_c41, qM19_c42, qM19_c43, qM19_c44, qM19_c45, qM19_c46, qM19_c47, qM19_c48, qM19_c49, qM19_c50, qM19_c51, qM19_c52, qM19_c53, qM19_c54, qM19_c55, qM19_c56, qM19_c57, qM19_c58, qM19_c59, qM19_c60;
  wire [1:0] qP18_c22;
  reg [1:0] qP18_c23, qP18_c24, qP18_c25, qP18_c26, qP18_c27, qP18_c28, qP18_c29, qP18_c30, qP18_c31, qP18_c32, qP18_c33, qP18_c34, qP18_c35, qP18_c36, qP18_c37, qP18_c38, qP18_c39, qP18_c40, qP18_c41, qP18_c42, qP18_c43, qP18_c44, qP18_c45, qP18_c46, qP18_c47, qP18_c48, qP18_c49, qP18_c50, qP18_c51, qP18_c52, qP18_c53, qP18_c54, qP18_c55, qP18_c56, qP18_c57, qP18_c58;
  wire [1:0] qM18_c22;
  reg [1:0] qM18_c23, qM18_c24, qM18_c25, qM18_c26, qM18_c27, qM18_c28, qM18_c29, qM18_c30, qM18_c31, qM18_c32, qM18_c33, qM18_c34, qM18_c35, qM18_c36, qM18_c37, qM18_c38, qM18_c39, qM18_c40, qM18_c41, qM18_c42, qM18_c43, qM18_c44, qM18_c45, qM18_c46, qM18_c47, qM18_c48, qM18_c49, qM18_c50, qM18_c51, qM18_c52, qM18_c53, qM18_c54, qM18_c55, qM18_c56, qM18_c57, qM18_c58, qM18_c59, qM18_c60;
  wire [1:0] qP17_c24;
  reg [1:0] qP17_c25, qP17_c26, qP17_c27, qP17_c28, qP17_c29, qP17_c30, qP17_c31, qP17_c32, qP17_c33, qP17_c34, qP17_c35, qP17_c36, qP17_c37, qP17_c38, qP17_c39, qP17_c40, qP17_c41, qP17_c42, qP17_c43, qP17_c44, qP17_c45, qP17_c46, qP17_c47, qP17_c48, qP17_c49, qP17_c50, qP17_c51, qP17_c52, qP17_c53, qP17_c54, qP17_c55, qP17_c56, qP17_c57, qP17_c58;
  wire [1:0] qM17_c24;
  reg [1:0] qM17_c25, qM17_c26, qM17_c27, qM17_c28, qM17_c29, qM17_c30, qM17_c31, qM17_c32, qM17_c33, qM17_c34, qM17_c35, qM17_c36, qM17_c37, qM17_c38, qM17_c39, qM17_c40, qM17_c41, qM17_c42, qM17_c43, qM17_c44, qM17_c45, qM17_c46, qM17_c47, qM17_c48, qM17_c49, qM17_c50, qM17_c51, qM17_c52, qM17_c53, qM17_c54, qM17_c55, qM17_c56, qM17_c57, qM17_c58, qM17_c59, qM17_c60;
  wire [1:0] qP16_c26;
  reg [1:0] qP16_c27, qP16_c28, qP16_c29, qP16_c30, qP16_c31, qP16_c32, qP16_c33, qP16_c34, qP16_c35, qP16_c36, qP16_c37, qP16_c38, qP16_c39, qP16_c40, qP16_c41, qP16_c42, qP16_c43, qP16_c44, qP16_c45, qP16_c46, qP16_c47, qP16_c48, qP16_c49, qP16_c50, qP16_c51, qP16_c52, qP16_c53, qP16_c54, qP16_c55, qP16_c56, qP16_c57, qP16_c58;
  wire [1:0] qM16_c26;
  reg [1:0] qM16_c27, qM16_c28, qM16_c29, qM16_c30, qM16_c31, qM16_c32, qM16_c33, qM16_c34, qM16_c35, qM16_c36, qM16_c37, qM16_c38, qM16_c39, qM16_c40, qM16_c41, qM16_c42, qM16_c43, qM16_c44, qM16_c45, qM16_c46, qM16_c47, qM16_c48, qM16_c49, qM16_c50, qM16_c51, qM16_c52, qM16_c53, qM16_c54, qM16_c55, qM16_c56, qM16_c57, qM16_c58, qM16_c59, qM16_c60;
  wire [1:0] qP15_c28;
  reg [1:0] qP15_c29, qP15_c30, qP15_c31, qP15_c32, qP15_c33, qP15_c34, qP15_c35, qP15_c36, qP15_c37, qP15_c38, qP15_c39, qP15_c40, qP15_c41, qP15_c42, qP15_c43, qP15_c44, qP15_c45, qP15_c46, qP15_c47, qP15_c48, qP15_c49, qP15_c50, qP15_c51, qP15_c52, qP15_c53, qP15_c54, qP15_c55, qP15_c56, qP15_c57, qP15_c58;
  wire [1:0] qM15_c28;
  reg [1:0] qM15_c29, qM15_c30, qM15_c31, qM15_c32, qM15_c33, qM15_c34, qM15_c35, qM15_c36, qM15_c37, qM15_c38, qM15_c39, qM15_c40, qM15_c41, qM15_c42, qM15_c43, qM15_c44, qM15_c45, qM15_c46, qM15_c47, qM15_c48, qM15_c49, qM15_c50, qM15_c51, qM15_c52, qM15_c53, qM15_c54, qM15_c55, qM15_c56, qM15_c57, qM15_c58, qM15_c59, qM15_c60;
  wire [1:0] qP14_c30;
  reg [1:0] qP14_c31, qP14_c32, qP14_c33, qP14_c34, qP14_c35, qP14_c36, qP14_c37, qP14_c38, qP14_c39, qP14_c40, qP14_c41, qP14_c42, qP14_c43, qP14_c44, qP14_c45, qP14_c46, qP14_c47, qP14_c48, qP14_c49, qP14_c50, qP14_c51, qP14_c52, qP14_c53, qP14_c54, qP14_c55, qP14_c56, qP14_c57, qP14_c58;
  wire [1:0] qM14_c30;
  reg [1:0] qM14_c31, qM14_c32, qM14_c33, qM14_c34, qM14_c35, qM14_c36, qM14_c37, qM14_c38, qM14_c39, qM14_c40, qM14_c41, qM14_c42, qM14_c43, qM14_c44, qM14_c45, qM14_c46, qM14_c47, qM14_c48, qM14_c49, qM14_c50, qM14_c51, qM14_c52, qM14_c53, qM14_c54, qM14_c55, qM14_c56, qM14_c57, qM14_c58, qM14_c59, qM14_c60;
  wire [1:0] qP13_c32;
  reg [1:0] qP13_c33, qP13_c34, qP13_c35, qP13_c36, qP13_c37, qP13_c38, qP13_c39, qP13_c40, qP13_c41, qP13_c42, qP13_c43, qP13_c44, qP13_c45, qP13_c46, qP13_c47, qP13_c48, qP13_c49, qP13_c50, qP13_c51, qP13_c52, qP13_c53, qP13_c54, qP13_c55, qP13_c56, qP13_c57, qP13_c58;
  wire [1:0] qM13_c32;
  reg [1:0] qM13_c33, qM13_c34, qM13_c35, qM13_c36, qM13_c37, qM13_c38, qM13_c39, qM13_c40, qM13_c41, qM13_c42, qM13_c43, qM13_c44, qM13_c45, qM13_c46, qM13_c47, qM13_c48, qM13_c49, qM13_c50, qM13_c51, qM13_c52, qM13_c53, qM13_c54, qM13_c55, qM13_c56, qM13_c57, qM13_c58, qM13_c59, qM13_c60;
  wire [1:0] qP12_c34;
  reg [1:0] qP12_c35, qP12_c36, qP12_c37, qP12_c38, qP12_c39, qP12_c40, qP12_c41, qP12_c42, qP12_c43, qP12_c44, qP12_c45, qP12_c46, qP12_c47, qP12_c48, qP12_c49, qP12_c50, qP12_c51, qP12_c52, qP12_c53, qP12_c54, qP12_c55, qP12_c56, qP12_c57, qP12_c58;
  wire [1:0] qM12_c34;
  reg [1:0] qM12_c35, qM12_c36, qM12_c37, qM12_c38, qM12_c39, qM12_c40, qM12_c41, qM12_c42, qM12_c43, qM12_c44, qM12_c45, qM12_c46, qM12_c47, qM12_c48, qM12_c49, qM12_c50, qM12_c51, qM12_c52, qM12_c53, qM12_c54, qM12_c55, qM12_c56, qM12_c57, qM12_c58, qM12_c59, qM12_c60;
  wire [1:0] qP11_c37;
  reg [1:0] qP11_c38, qP11_c39, qP11_c40, qP11_c41, qP11_c42, qP11_c43, qP11_c44, qP11_c45, qP11_c46, qP11_c47, qP11_c48, qP11_c49, qP11_c50, qP11_c51, qP11_c52, qP11_c53, qP11_c54, qP11_c55, qP11_c56, qP11_c57, qP11_c58;
  wire [1:0] qM11_c37;
  reg [1:0] qM11_c38, qM11_c39, qM11_c40, qM11_c41, qM11_c42, qM11_c43, qM11_c44, qM11_c45, qM11_c46, qM11_c47, qM11_c48, qM11_c49, qM11_c50, qM11_c51, qM11_c52, qM11_c53, qM11_c54, qM11_c55, qM11_c56, qM11_c57, qM11_c58, qM11_c59, qM11_c60;
  wire [1:0] qP10_c39;
  reg [1:0] qP10_c40, qP10_c41, qP10_c42, qP10_c43, qP10_c44, qP10_c45, qP10_c46, qP10_c47, qP10_c48, qP10_c49, qP10_c50, qP10_c51, qP10_c52, qP10_c53, qP10_c54, qP10_c55, qP10_c56, qP10_c57, qP10_c58;
  wire [1:0] qM10_c39;
  reg [1:0] qM10_c40, qM10_c41, qM10_c42, qM10_c43, qM10_c44, qM10_c45, qM10_c46, qM10_c47, qM10_c48, qM10_c49, qM10_c50, qM10_c51, qM10_c52, qM10_c53, qM10_c54, qM10_c55, qM10_c56, qM10_c57, qM10_c58, qM10_c59, qM10_c60;
  wire [1:0] qP9_c41;
  reg [1:0] qP9_c42, qP9_c43, qP9_c44, qP9_c45, qP9_c46, qP9_c47, qP9_c48, qP9_c49, qP9_c50, qP9_c51, qP9_c52, qP9_c53, qP9_c54, qP9_c55, qP9_c56, qP9_c57, qP9_c58;
  wire [1:0] qM9_c41;
  reg [1:0] qM9_c42, qM9_c43, qM9_c44, qM9_c45, qM9_c46, qM9_c47, qM9_c48, qM9_c49, qM9_c50, qM9_c51, qM9_c52, qM9_c53, qM9_c54, qM9_c55, qM9_c56, qM9_c57, qM9_c58, qM9_c59, qM9_c60;
  wire [1:0] qP8_c43;
  reg [1:0] qP8_c44, qP8_c45, qP8_c46, qP8_c47, qP8_c48, qP8_c49, qP8_c50, qP8_c51, qP8_c52, qP8_c53, qP8_c54, qP8_c55, qP8_c56, qP8_c57, qP8_c58;
  wire [1:0] qM8_c43;
  reg [1:0] qM8_c44, qM8_c45, qM8_c46, qM8_c47, qM8_c48, qM8_c49, qM8_c50, qM8_c51, qM8_c52, qM8_c53, qM8_c54, qM8_c55, qM8_c56, qM8_c57, qM8_c58, qM8_c59, qM8_c60;
  wire [1:0] qP7_c45;
  reg [1:0] qP7_c46, qP7_c47, qP7_c48, qP7_c49, qP7_c50, qP7_c51, qP7_c52, qP7_c53, qP7_c54, qP7_c55, qP7_c56, qP7_c57, qP7_c58;
  wire [1:0] qM7_c45;
  reg [1:0] qM7_c46, qM7_c47, qM7_c48, qM7_c49, qM7_c50, qM7_c51, qM7_c52, qM7_c53, qM7_c54, qM7_c55, qM7_c56, qM7_c57, qM7_c58, qM7_c59, qM7_c60;
  wire [1:0] qP6_c47;
  reg [1:0] qP6_c48, qP6_c49, qP6_c50, qP6_c51, qP6_c52, qP6_c53, qP6_c54, qP6_c55, qP6_c56, qP6_c57, qP6_c58;
  wire [1:0] qM6_c47;
  reg [1:0] qM6_c48, qM6_c49, qM6_c50, qM6_c51, qM6_c52, qM6_c53, qM6_c54, qM6_c55, qM6_c56, qM6_c57, qM6_c58, qM6_c59, qM6_c60;
  wire [1:0] qP5_c49;
  reg [1:0] qP5_c50, qP5_c51, qP5_c52, qP5_c53, qP5_c54, qP5_c55, qP5_c56, qP5_c57, qP5_c58;
  wire [1:0] qM5_c49;
  reg [1:0] qM5_c50, qM5_c51, qM5_c52, qM5_c53, qM5_c54, qM5_c55, qM5_c56, qM5_c57, qM5_c58, qM5_c59, qM5_c60;
  wire [1:0] qP4_c52;
  reg [1:0] qP4_c53, qP4_c54, qP4_c55, qP4_c56, qP4_c57, qP4_c58;
  wire [1:0] qM4_c52;
  reg [1:0] qM4_c53, qM4_c54, qM4_c55, qM4_c56, qM4_c57, qM4_c58, qM4_c59, qM4_c60;
  wire [1:0] qP3_c54;
  reg [1:0] qP3_c55, qP3_c56, qP3_c57, qP3_c58;
  wire [1:0] qM3_c54;
  reg [1:0] qM3_c55, qM3_c56, qM3_c57, qM3_c58, qM3_c59, qM3_c60;
  wire [1:0] qP2_c56;
  reg [1:0] qP2_c57, qP2_c58;
  wire [1:0] qM2_c56;
  reg [1:0] qM2_c57, qM2_c58, qM2_c59, qM2_c60;
  wire [1:0] qP1_c58;
  wire [1:0] qM1_c58;
  reg [1:0] qM1_c59, qM1_c60;
  wire [55:0] qP_c58;
  reg [55:0] qP_c59, qP_c60, qP_c61;
  wire [55:0] qM_c60;
  reg [55:0] qM_c61;
  wire [55:0] quotient_c61;
  wire [54:0] mR_c61;
  reg [54:0] mR_c62;
  wire [52:0] fRnorm_c61;
  reg [52:0] fRnorm_c62;
  wire round_c61;
  reg round_c62;
  wire [12:0] expR1_c62;
  wire [64:0] expfrac_c62;
  wire [64:0] expfracR_c62;
  reg [64:0] expfracR_c63;
  wire [1:0] exnR_c63;
  wire [1:0] exnRfinal_c63;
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
  assign w27_c2 = (q28_c2[2] == 1'b0) ? (betaw28_c2 - absq28D_c2) : (betaw28_c2 + absq28D_c2);
  assign betaw27_c2 = {w27_c2[53:0], 2'b00};  // multiplication by the radix
  assign sel27_c2 = {betaw27_c2[55:50], D_c2[51:49]};
  selFunction SelFunctionTable27 (
    .X(sel27_c2),
    .Y(q27_copy6_c2)
  );
  assign q27_c2 = q27_copy6_c2;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q27_c2)
      3'b001, 3'b111: absq27D_c2 = {3'b000, D_c2};
      3'b010, 3'b110: absq27D_c2 = {2'b00, D_c2, 1'b0};
      default: absq27D_c2 = 56'b0;
    endcase
  end
  assign w26_c4 = (q27_c4[2] == 1'b0) ? (betaw27_c4 - absq27D_c4) : (betaw27_c4 + absq27D_c4);
  assign betaw26_c4 = {w26_c4[53:0], 2'b00};  // multiplication by the radix
  assign sel26_c4 = {betaw26_c4[55:50], D_c4[51:49]};
  selFunction SelFunctionTable26 (
    .X(sel26_c4),
    .Y(q26_copy7_c4)
  );
  assign q26_c4 = q26_copy7_c4;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q26_c4)
      3'b001, 3'b111: absq26D_c4 = {3'b000, D_c4};
      3'b010, 3'b110: absq26D_c4 = {2'b00, D_c4, 1'b0};
      default: absq26D_c4 = 56'b0;
    endcase
  end
  assign w25_c6 = (q26_c6[2] == 1'b0) ? (betaw26_c6 - absq26D_c6) : (betaw26_c6 + absq26D_c6);
  assign betaw25_c6 = {w25_c6[53:0], 2'b00};  // multiplication by the radix
  assign sel25_c6 = {betaw25_c6[55:50], D_c6[51:49]};
  selFunction SelFunctionTable25 (
    .X(sel25_c6),
    .Y(q25_copy8_c6)
  );
  assign q25_c6 = q25_copy8_c6;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q25_c6)
      3'b001, 3'b111: absq25D_c6 = {3'b000, D_c6};
      3'b010, 3'b110: absq25D_c6 = {2'b00, D_c6, 1'b0};
      default: absq25D_c6 = 56'b0;
    endcase
  end
  assign w24_c8 = (q25_c8[2] == 1'b0) ? (betaw25_c8 - absq25D_c8) : (betaw25_c8 + absq25D_c8);
  assign betaw24_c8 = {w24_c8[53:0], 2'b00};  // multiplication by the radix
  assign sel24_c8 = {betaw24_c8[55:50], D_c8[51:49]};
  selFunction SelFunctionTable24 (
    .X(sel24_c8),
    .Y(q24_copy9_c8)
  );
  assign q24_c9 = q24_copy9_c9;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q24_c9)
      3'b001, 3'b111: absq24D_c9 = {3'b000, D_c9};
      3'b010, 3'b110: absq24D_c9 = {2'b00, D_c9, 1'b0};
      default: absq24D_c9 = 56'b0;
    endcase
  end
  assign w23_c10 = (q24_c10[2] == 1'b0) ? (betaw24_c10 - absq24D_c10) : (betaw24_c10 + absq24D_c10);
  assign betaw23_c10 = {w23_c10[53:0], 2'b00};  // multiplication by the radix
  assign sel23_c10 = {betaw23_c10[55:50], D_c10[51:49]};
  selFunction SelFunctionTable23 (
    .X(sel23_c10),
    .Y(q23_copy10_c10)
  );
  assign q23_c11 = q23_copy10_c11;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q23_c11)
      3'b001, 3'b111: absq23D_c11 = {3'b000, D_c11};
      3'b010, 3'b110: absq23D_c11 = {2'b00, D_c11, 1'b0};
      default: absq23D_c11 = 56'b0;
    endcase
  end
  assign w22_c12 = (q23_c12[2] == 1'b0) ? (betaw23_c12 - absq23D_c12) : (betaw23_c12 + absq23D_c12);
  assign betaw22_c12 = {w22_c12[53:0], 2'b00};  // multiplication by the radix
  assign sel22_c12 = {betaw22_c12[55:50], D_c12[51:49]};
  selFunction SelFunctionTable22 (
    .X(sel22_c12),
    .Y(q22_copy11_c12)
  );
  assign q22_c13 = q22_copy11_c13;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q22_c13)
      3'b001, 3'b111: absq22D_c13 = {3'b000, D_c13};
      3'b010, 3'b110: absq22D_c13 = {2'b00, D_c13, 1'b0};
      default: absq22D_c13 = 56'b0;
    endcase
  end
  assign w21_c15 = (q22_c15[2] == 1'b0) ? (betaw22_c15 - absq22D_c15) : (betaw22_c15 + absq22D_c15);
  assign betaw21_c15 = {w21_c15[53:0], 2'b00};  // multiplication by the radix
  assign sel21_c15 = {betaw21_c15[55:50], D_c15[51:49]};
  selFunction SelFunctionTable21 (
    .X(sel21_c15),
    .Y(q21_copy12_c15)
  );
  assign q21_c15 = q21_copy12_c15;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q21_c15)
      3'b001, 3'b111: absq21D_c15 = {3'b000, D_c15};
      3'b010, 3'b110: absq21D_c15 = {2'b00, D_c15, 1'b0};
      default: absq21D_c15 = 56'b0;
    endcase
  end
  assign w20_c17 = (q21_c17[2] == 1'b0) ? (betaw21_c17 - absq21D_c17) : (betaw21_c17 + absq21D_c17);
  assign betaw20_c17 = {w20_c17[53:0], 2'b00};  // multiplication by the radix
  assign sel20_c17 = {betaw20_c17[55:50], D_c17[51:49]};
  selFunction SelFunctionTable20 (
    .X(sel20_c17),
    .Y(q20_copy13_c17)
  );
  assign q20_c17 = q20_copy13_c17;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q20_c17)
      3'b001, 3'b111: absq20D_c17 = {3'b000, D_c17};
      3'b010, 3'b110: absq20D_c17 = {2'b00, D_c17, 1'b0};
      default: absq20D_c17 = 56'b0;
    endcase
  end
  assign w19_c19 = (q20_c19[2] == 1'b0) ? (betaw20_c19 - absq20D_c19) : (betaw20_c19 + absq20D_c19);
  assign betaw19_c19 = {w19_c19[53:0], 2'b00};  // multiplication by the radix
  assign sel19_c19 = {betaw19_c19[55:50], D_c19[51:49]};
  selFunction SelFunctionTable19 (
    .X(sel19_c19),
    .Y(q19_copy14_c19)
  );
  assign q19_c19 = q19_copy14_c19;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q19_c19)
      3'b001, 3'b111: absq19D_c19 = {3'b000, D_c19};
      3'b010, 3'b110: absq19D_c19 = {2'b00, D_c19, 1'b0};
      default: absq19D_c19 = 56'b0;
    endcase
  end
  assign w18_c21 = (q19_c21[2] == 1'b0) ? (betaw19_c21 - absq19D_c21) : (betaw19_c21 + absq19D_c21);
  assign betaw18_c21 = {w18_c21[53:0], 2'b00};  // multiplication by the radix
  assign sel18_c21 = {betaw18_c21[55:50], D_c21[51:49]};
  selFunction SelFunctionTable18 (
    .X(sel18_c21),
    .Y(q18_copy15_c21)
  );
  assign q18_c22 = q18_copy15_c22;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q18_c22)
      3'b001, 3'b111: absq18D_c22 = {3'b000, D_c22};
      3'b010, 3'b110: absq18D_c22 = {2'b00, D_c22, 1'b0};
      default: absq18D_c22 = 56'b0;
    endcase
  end
  assign w17_c23 = (q18_c23[2] == 1'b0) ? (betaw18_c23 - absq18D_c23) : (betaw18_c23 + absq18D_c23);
  assign betaw17_c23 = {w17_c23[53:0], 2'b00};  // multiplication by the radix
  assign sel17_c23 = {betaw17_c23[55:50], D_c23[51:49]};
  selFunction SelFunctionTable17 (
    .X(sel17_c23),
    .Y(q17_copy16_c23)
  );
  assign q17_c24 = q17_copy16_c24;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q17_c24)
      3'b001, 3'b111: absq17D_c24 = {3'b000, D_c24};
      3'b010, 3'b110: absq17D_c24 = {2'b00, D_c24, 1'b0};
      default: absq17D_c24 = 56'b0;
    endcase
  end
  assign w16_c25 = (q17_c25[2] == 1'b0) ? (betaw17_c25 - absq17D_c25) : (betaw17_c25 + absq17D_c25);
  assign betaw16_c25 = {w16_c25[53:0], 2'b00};  // multiplication by the radix
  assign sel16_c25 = {betaw16_c25[55:50], D_c25[51:49]};
  selFunction SelFunctionTable16 (
    .X(sel16_c25),
    .Y(q16_copy17_c25)
  );
  assign q16_c26 = q16_copy17_c26;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q16_c26)
      3'b001, 3'b111: absq16D_c26 = {3'b000, D_c26};
      3'b010, 3'b110: absq16D_c26 = {2'b00, D_c26, 1'b0};
      default: absq16D_c26 = 56'b0;
    endcase
  end
  assign w15_c27 = (q16_c27[2] == 1'b0) ? (betaw16_c27 - absq16D_c27) : (betaw16_c27 + absq16D_c27);
  assign betaw15_c27 = {w15_c27[53:0], 2'b00};  // multiplication by the radix
  assign sel15_c27 = {betaw15_c27[55:50], D_c27[51:49]};
  selFunction SelFunctionTable15 (
    .X(sel15_c27),
    .Y(q15_copy18_c27)
  );
  assign q15_c28 = q15_copy18_c28;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q15_c28)
      3'b001, 3'b111: absq15D_c28 = {3'b000, D_c28};
      3'b010, 3'b110: absq15D_c28 = {2'b00, D_c28, 1'b0};
      default: absq15D_c28 = 56'b0;
    endcase
  end
  assign w14_c30 = (q15_c30[2] == 1'b0) ? (betaw15_c30 - absq15D_c30) : (betaw15_c30 + absq15D_c30);
  assign betaw14_c30 = {w14_c30[53:0], 2'b00};  // multiplication by the radix
  assign sel14_c30 = {betaw14_c30[55:50], D_c30[51:49]};
  selFunction SelFunctionTable14 (
    .X(sel14_c30),
    .Y(q14_copy19_c30)
  );
  assign q14_c30 = q14_copy19_c30;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q14_c30)
      3'b001, 3'b111: absq14D_c30 = {3'b000, D_c30};
      3'b010, 3'b110: absq14D_c30 = {2'b00, D_c30, 1'b0};
      default: absq14D_c30 = 56'b0;
    endcase
  end
  assign w13_c32 = (q14_c32[2] == 1'b0) ? (betaw14_c32 - absq14D_c32) : (betaw14_c32 + absq14D_c32);
  assign betaw13_c32 = {w13_c32[53:0], 2'b00};  // multiplication by the radix
  assign sel13_c32 = {betaw13_c32[55:50], D_c32[51:49]};
  selFunction SelFunctionTable13 (
    .X(sel13_c32),
    .Y(q13_copy20_c32)
  );
  assign q13_c32 = q13_copy20_c32;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q13_c32)
      3'b001, 3'b111: absq13D_c32 = {3'b000, D_c32};
      3'b010, 3'b110: absq13D_c32 = {2'b00, D_c32, 1'b0};
      default: absq13D_c32 = 56'b0;
    endcase
  end
  assign w12_c34 = (q13_c34[2] == 1'b0) ? (betaw13_c34 - absq13D_c34) : (betaw13_c34 + absq13D_c34);
  assign betaw12_c34 = {w12_c34[53:0], 2'b00};  // multiplication by the radix
  assign sel12_c34 = {betaw12_c34[55:50], D_c34[51:49]};
  selFunction SelFunctionTable12 (
    .X(sel12_c34),
    .Y(q12_copy21_c34)
  );
  assign q12_c34 = q12_copy21_c34;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q12_c34)
      3'b001, 3'b111: absq12D_c34 = {3'b000, D_c34};
      3'b010, 3'b110: absq12D_c34 = {2'b00, D_c34, 1'b0};
      default: absq12D_c34 = 56'b0;
    endcase
  end
  assign w11_c36 = (q12_c36[2] == 1'b0) ? (betaw12_c36 - absq12D_c36) : (betaw12_c36 + absq12D_c36);
  assign betaw11_c36 = {w11_c36[53:0], 2'b00};  // multiplication by the radix
  assign sel11_c36 = {betaw11_c36[55:50], D_c36[51:49]};
  selFunction SelFunctionTable11 (
    .X(sel11_c36),
    .Y(q11_copy22_c36)
  );
  assign q11_c37 = q11_copy22_c37;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q11_c37)
      3'b001, 3'b111: absq11D_c37 = {3'b000, D_c37};
      3'b010, 3'b110: absq11D_c37 = {2'b00, D_c37, 1'b0};
      default: absq11D_c37 = 56'b0;
    endcase
  end
  assign w10_c38 = (q11_c38[2] == 1'b0) ? (betaw11_c38 - absq11D_c38) : (betaw11_c38 + absq11D_c38);
  assign betaw10_c38 = {w10_c38[53:0], 2'b00};  // multiplication by the radix
  assign sel10_c38 = {betaw10_c38[55:50], D_c38[51:49]};
  selFunction SelFunctionTable10 (
    .X(sel10_c38),
    .Y(q10_copy23_c38)
  );
  assign q10_c39 = q10_copy23_c39;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q10_c39)
      3'b001, 3'b111: absq10D_c39 = {3'b000, D_c39};
      3'b010, 3'b110: absq10D_c39 = {2'b00, D_c39, 1'b0};
      default: absq10D_c39 = 56'b0;
    endcase
  end
  assign w9_c40 = (q10_c40[2] == 1'b0) ? (betaw10_c40 - absq10D_c40) : (betaw10_c40 + absq10D_c40);
  assign betaw9_c40 = {w9_c40[53:0], 2'b00};  // multiplication by the radix
  assign sel9_c40 = {betaw9_c40[55:50], D_c40[51:49]};
  selFunction SelFunctionTable9 (
    .X(sel9_c40),
    .Y(q9_copy24_c40)
  );
  assign q9_c41 = q9_copy24_c41;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q9_c41)
      3'b001, 3'b111: absq9D_c41 = {3'b000, D_c41};
      3'b010, 3'b110: absq9D_c41 = {2'b00, D_c41, 1'b0};
      default: absq9D_c41 = 56'b0;
    endcase
  end
  assign w8_c42 = (q9_c42[2] == 1'b0) ? (betaw9_c42 - absq9D_c42) : (betaw9_c42 + absq9D_c42);
  assign betaw8_c42 = {w8_c42[53:0], 2'b00};  // multiplication by the radix
  assign sel8_c42 = {betaw8_c42[55:50], D_c42[51:49]};
  selFunction SelFunctionTable8 (
    .X(sel8_c42),
    .Y(q8_copy25_c42)
  );
  assign q8_c43 = q8_copy25_c43;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q8_c43)
      3'b001, 3'b111: absq8D_c43 = {3'b000, D_c43};
      3'b010, 3'b110: absq8D_c43 = {2'b00, D_c43, 1'b0};
      default: absq8D_c43 = 56'b0;
    endcase
  end
  assign w7_c45 = (q8_c45[2] == 1'b0) ? (betaw8_c45 - absq8D_c45) : (betaw8_c45 + absq8D_c45);
  assign betaw7_c45 = {w7_c45[53:0], 2'b00};  // multiplication by the radix
  assign sel7_c45 = {betaw7_c45[55:50], D_c45[51:49]};
  selFunction SelFunctionTable7 (
    .X(sel7_c45),
    .Y(q7_copy26_c45)
  );
  assign q7_c45 = q7_copy26_c45;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q7_c45)
      3'b001, 3'b111: absq7D_c45 = {3'b000, D_c45};
      3'b010, 3'b110: absq7D_c45 = {2'b00, D_c45, 1'b0};
      default: absq7D_c45 = 56'b0;
    endcase
  end
  assign w6_c47 = (q7_c47[2] == 1'b0) ? (betaw7_c47 - absq7D_c47) : (betaw7_c47 + absq7D_c47);
  assign betaw6_c47 = {w6_c47[53:0], 2'b00};  // multiplication by the radix
  assign sel6_c47 = {betaw6_c47[55:50], D_c47[51:49]};
  selFunction SelFunctionTable6 (
    .X(sel6_c47),
    .Y(q6_copy27_c47)
  );
  assign q6_c47 = q6_copy27_c47;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q6_c47)
      3'b001, 3'b111: absq6D_c47 = {3'b000, D_c47};
      3'b010, 3'b110: absq6D_c47 = {2'b00, D_c47, 1'b0};
      default: absq6D_c47 = 56'b0;
    endcase
  end
  assign w5_c49 = (q6_c49[2] == 1'b0) ? (betaw6_c49 - absq6D_c49) : (betaw6_c49 + absq6D_c49);
  assign betaw5_c49 = {w5_c49[53:0], 2'b00};  // multiplication by the radix
  assign sel5_c49 = {betaw5_c49[55:50], D_c49[51:49]};
  selFunction SelFunctionTable5 (
    .X(sel5_c49),
    .Y(q5_copy28_c49)
  );
  assign q5_c49 = q5_copy28_c49;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q5_c49)
      3'b001, 3'b111: absq5D_c49 = {3'b000, D_c49};
      3'b010, 3'b110: absq5D_c49 = {2'b00, D_c49, 1'b0};
      default: absq5D_c49 = 56'b0;
    endcase
  end
  assign w4_c51 = (q5_c51[2] == 1'b0) ? (betaw5_c51 - absq5D_c51) : (betaw5_c51 + absq5D_c51);
  assign betaw4_c51 = {w4_c51[53:0], 2'b00};  // multiplication by the radix
  assign sel4_c51 = {betaw4_c51[55:50], D_c51[51:49]};
  selFunction SelFunctionTable4 (
    .X(sel4_c51),
    .Y(q4_copy29_c51)
  );
  assign q4_c52 = q4_copy29_c52;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q4_c52)
      3'b001, 3'b111: absq4D_c52 = {3'b000, D_c52};
      3'b010, 3'b110: absq4D_c52 = {2'b00, D_c52, 1'b0};
      default: absq4D_c52 = 56'b0;
    endcase
  end
  assign w3_c53 = (q4_c53[2] == 1'b0) ? (betaw4_c53 - absq4D_c53) : (betaw4_c53 + absq4D_c53);
  assign betaw3_c53 = {w3_c53[53:0], 2'b00};  // multiplication by the radix
  assign sel3_c53 = {betaw3_c53[55:50], D_c53[51:49]};
  selFunction SelFunctionTable3 (
    .X(sel3_c53),
    .Y(q3_copy30_c53)
  );
  assign q3_c54 = q3_copy30_c54;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q3_c54)
      3'b001, 3'b111: absq3D_c54 = {3'b000, D_c54};
      3'b010, 3'b110: absq3D_c54 = {2'b00, D_c54, 1'b0};
      default: absq3D_c54 = 56'b0;
    endcase
  end
  assign w2_c55 = (q3_c55[2] == 1'b0) ? (betaw3_c55 - absq3D_c55) : (betaw3_c55 + absq3D_c55);
  assign betaw2_c55 = {w2_c55[53:0], 2'b00};  // multiplication by the radix
  assign sel2_c55 = {betaw2_c55[55:50], D_c55[51:49]};
  selFunction SelFunctionTable2 (
    .X(sel2_c55),
    .Y(q2_copy31_c55)
  );
  assign q2_c56 = q2_copy31_c56;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q2_c56)
      3'b001, 3'b111: absq2D_c56 = {3'b000, D_c56};
      3'b010, 3'b110: absq2D_c56 = {2'b00, D_c56, 1'b0};
      default: absq2D_c56 = 56'b0;
    endcase
  end
  assign w1_c58 = (q2_c58[2] == 1'b0) ? (betaw2_c58 - absq2D_c58) : (betaw2_c58 + absq2D_c58);
  assign betaw1_c58 = {w1_c58[53:0], 2'b00};  // multiplication by the radix
  assign sel1_c58 = {betaw1_c58[55:50], D_c58[51:49]};
  selFunction SelFunctionTable1 (
    .X(sel1_c58),
    .Y(q1_copy32_c58)
  );
  assign q1_c58 = q1_copy32_c58;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q1_c58)
      3'b001, 3'b111: absq1D_c58 = {3'b000, D_c58};
      3'b010, 3'b110: absq1D_c58 = {2'b00, D_c58, 1'b0};
      default: absq1D_c58 = 56'b0;
    endcase
  end
  assign w0_c60 = (q1_c60[2] == 1'b0) ? (betaw1_c60 - absq1D_c60) : (betaw1_c60 + absq1D_c60);
  assign wfinal_c60 = w0_c60[53:0];
  assign qM0_c60 = wfinal_c60[53];  // rounding bit is the sign of the remainder
  assign qP28_c0 = q28_c0[1:0];
  assign qM28_c0 = {q28_c0[2], 1'b0};
  assign qP27_c2 = q27_c2[1:0];
  assign qM27_c2 = {q27_c2[2], 1'b0};
  assign qP26_c4 = q26_c4[1:0];
  assign qM26_c4 = {q26_c4[2], 1'b0};
  assign qP25_c6 = q25_c6[1:0];
  assign qM25_c6 = {q25_c6[2], 1'b0};
  assign qP24_c9 = q24_c9[1:0];
  assign qM24_c9 = {q24_c9[2], 1'b0};
  assign qP23_c11 = q23_c11[1:0];
  assign qM23_c11 = {q23_c11[2], 1'b0};
  assign qP22_c13 = q22_c13[1:0];
  assign qM22_c13 = {q22_c13[2], 1'b0};
  assign qP21_c15 = q21_c15[1:0];
  assign qM21_c15 = {q21_c15[2], 1'b0};
  assign qP20_c17 = q20_c17[1:0];
  assign qM20_c17 = {q20_c17[2], 1'b0};
  assign qP19_c19 = q19_c19[1:0];
  assign qM19_c19 = {q19_c19[2], 1'b0};
  assign qP18_c22 = q18_c22[1:0];
  assign qM18_c22 = {q18_c22[2], 1'b0};
  assign qP17_c24 = q17_c24[1:0];
  assign qM17_c24 = {q17_c24[2], 1'b0};
  assign qP16_c26 = q16_c26[1:0];
  assign qM16_c26 = {q16_c26[2], 1'b0};
  assign qP15_c28 = q15_c28[1:0];
  assign qM15_c28 = {q15_c28[2], 1'b0};
  assign qP14_c30 = q14_c30[1:0];
  assign qM14_c30 = {q14_c30[2], 1'b0};
  assign qP13_c32 = q13_c32[1:0];
  assign qM13_c32 = {q13_c32[2], 1'b0};
  assign qP12_c34 = q12_c34[1:0];
  assign qM12_c34 = {q12_c34[2], 1'b0};
  assign qP11_c37 = q11_c37[1:0];
  assign qM11_c37 = {q11_c37[2], 1'b0};
  assign qP10_c39 = q10_c39[1:0];
  assign qM10_c39 = {q10_c39[2], 1'b0};
  assign qP9_c41 = q9_c41[1:0];
  assign qM9_c41 = {q9_c41[2], 1'b0};
  assign qP8_c43 = q8_c43[1:0];
  assign qM8_c43 = {q8_c43[2], 1'b0};
  assign qP7_c45 = q7_c45[1:0];
  assign qM7_c45 = {q7_c45[2], 1'b0};
  assign qP6_c47 = q6_c47[1:0];
  assign qM6_c47 = {q6_c47[2], 1'b0};
  assign qP5_c49 = q5_c49[1:0];
  assign qM5_c49 = {q5_c49[2], 1'b0};
  assign qP4_c52 = q4_c52[1:0];
  assign qM4_c52 = {q4_c52[2], 1'b0};
  assign qP3_c54 = q3_c54[1:0];
  assign qM3_c54 = {q3_c54[2], 1'b0};
  assign qP2_c56 = q2_c56[1:0];
  assign qM2_c56 = {q2_c56[2], 1'b0};
  assign qP1_c58 = q1_c58[1:0];
  assign qM1_c58 = {q1_c58[2], 1'b0};
  assign qP_c58 = {qP28_c58, qP27_c58, qP26_c58, qP25_c58, qP24_c58, qP23_c58, qP22_c58, qP21_c58, qP20_c58, qP19_c58, qP18_c58, qP17_c58, qP16_c58, qP15_c58, qP14_c58, qP13_c58, qP12_c58, qP11_c58, qP10_c58, qP9_c58, qP8_c58, qP7_c58, qP6_c58, qP5_c58, qP4_c58, qP3_c58, qP2_c58, qP1_c58};
  assign qM_c60 = {qM28_c60[0], qM27_c60, qM26_c60, qM25_c60, qM24_c60, qM23_c60, qM22_c60, qM21_c60, qM20_c60, qM19_c60, qM18_c60, qM17_c60, qM16_c60, qM15_c60, qM14_c60, qM13_c60, qM12_c60, qM11_c60, qM10_c60, qM9_c60, qM8_c60, qM7_c60, qM6_c60, qM5_c60, qM4_c60, qM3_c60, qM2_c60, qM1_c60, qM0_c60};
  assign quotient_c61 = qP_c61 - qM_c61;
  // We need a mR in (0, -wf-2) format: 1+wF fraction bits, 1 round bit, and 1 guard bit for the normalisation,
  // quotient is the truncation of the exact quotient to at least 2^(-wF-2) bits
  // now discarding its possible known MSB zeroes, and dropping the possible extra LSB bit (due to radix 4)
  assign mR_c61 = quotient_c61[54:0];
  // normalisation
  assign fRnorm_c61 = (mR_c61[54] == 1'b1) ? mR_c61[53:1] : mR_c61[52:0];  // now fRnorm is a (-1, -wF-1) fraction
  assign round_c61 = fRnorm_c61[0];
  assign expR1_c62 = expR0_c62 + ({3'b000, {9{1'b1}}, mR_c62[54]});  // add back bias
  // final rounding
  assign expfrac_c62 = {expR1_c62, fRnorm_c62[52:1]};
  assign expfracR_c62 = expfrac_c62 + ({64'b0, round_c62});
  assign exnR_c63 = (expfracR_c63[64] == 1'b1) ? 2'b00 : (expfracR_c63[64:63] == 2'b01) ? 2'b10 : 2'b01;  // 00, normal case
  assign exnRfinal_c63 = (exnR0_c63 == 2'b01) ? exnR_c63 : exnR0_c63;
  assign R = {exnRfinal_c63, sR_c63, expfracR_c63[62:0]};

  always @(posedge clk) begin
    if (ce_1) begin
      expR0_c1 <= expR0_c0;
      sR_c1 <= sR_c0;
      exnR0_c1 <= exnR0_c0;
      D_c1 <= D_c0;
      betaw28_c1 <= betaw28_c0;
      q28_c1 <= q28_c0;
      absq28D_c1 <= absq28D_c0;
      qP28_c1 <= qP28_c0;
      qM28_c1 <= qM28_c0;
    end
    if (ce_2) begin
      expR0_c2 <= expR0_c1;
      sR_c2 <= sR_c1;
      exnR0_c2 <= exnR0_c1;
      D_c2 <= D_c1;
      betaw28_c2 <= betaw28_c1;
      q28_c2 <= q28_c1;
      absq28D_c2 <= absq28D_c1;
      qP28_c2 <= qP28_c1;
      qM28_c2 <= qM28_c1;
    end
    if (ce_3) begin
      expR0_c3 <= expR0_c2;
      sR_c3 <= sR_c2;
      exnR0_c3 <= exnR0_c2;
      D_c3 <= D_c2;
      betaw27_c3 <= betaw27_c2;
      q27_c3 <= q27_c2;
      absq27D_c3 <= absq27D_c2;
      qP28_c3 <= qP28_c2;
      qM28_c3 <= qM28_c2;
      qP27_c3 <= qP27_c2;
      qM27_c3 <= qM27_c2;
    end
    if (ce_4) begin
      expR0_c4 <= expR0_c3;
      sR_c4 <= sR_c3;
      exnR0_c4 <= exnR0_c3;
      D_c4 <= D_c3;
      betaw27_c4 <= betaw27_c3;
      q27_c4 <= q27_c3;
      absq27D_c4 <= absq27D_c3;
      qP28_c4 <= qP28_c3;
      qM28_c4 <= qM28_c3;
      qP27_c4 <= qP27_c3;
      qM27_c4 <= qM27_c3;
    end
    if (ce_5) begin
      expR0_c5 <= expR0_c4;
      sR_c5 <= sR_c4;
      exnR0_c5 <= exnR0_c4;
      D_c5 <= D_c4;
      betaw26_c5 <= betaw26_c4;
      q26_c5 <= q26_c4;
      absq26D_c5 <= absq26D_c4;
      qP28_c5 <= qP28_c4;
      qM28_c5 <= qM28_c4;
      qP27_c5 <= qP27_c4;
      qM27_c5 <= qM27_c4;
      qP26_c5 <= qP26_c4;
      qM26_c5 <= qM26_c4;
    end
    if (ce_6) begin
      expR0_c6 <= expR0_c5;
      sR_c6 <= sR_c5;
      exnR0_c6 <= exnR0_c5;
      D_c6 <= D_c5;
      betaw26_c6 <= betaw26_c5;
      q26_c6 <= q26_c5;
      absq26D_c6 <= absq26D_c5;
      qP28_c6 <= qP28_c5;
      qM28_c6 <= qM28_c5;
      qP27_c6 <= qP27_c5;
      qM27_c6 <= qM27_c5;
      qP26_c6 <= qP26_c5;
      qM26_c6 <= qM26_c5;
    end
    if (ce_7) begin
      expR0_c7 <= expR0_c6;
      sR_c7 <= sR_c6;
      exnR0_c7 <= exnR0_c6;
      D_c7 <= D_c6;
      betaw25_c7 <= betaw25_c6;
      q25_c7 <= q25_c6;
      absq25D_c7 <= absq25D_c6;
      qP28_c7 <= qP28_c6;
      qM28_c7 <= qM28_c6;
      qP27_c7 <= qP27_c6;
      qM27_c7 <= qM27_c6;
      qP26_c7 <= qP26_c6;
      qM26_c7 <= qM26_c6;
      qP25_c7 <= qP25_c6;
      qM25_c7 <= qM25_c6;
    end
    if (ce_8) begin
      expR0_c8 <= expR0_c7;
      sR_c8 <= sR_c7;
      exnR0_c8 <= exnR0_c7;
      D_c8 <= D_c7;
      betaw25_c8 <= betaw25_c7;
      q25_c8 <= q25_c7;
      absq25D_c8 <= absq25D_c7;
      qP28_c8 <= qP28_c7;
      qM28_c8 <= qM28_c7;
      qP27_c8 <= qP27_c7;
      qM27_c8 <= qM27_c7;
      qP26_c8 <= qP26_c7;
      qM26_c8 <= qM26_c7;
      qP25_c8 <= qP25_c7;
      qM25_c8 <= qM25_c7;
    end
    if (ce_9) begin
      expR0_c9 <= expR0_c8;
      sR_c9 <= sR_c8;
      exnR0_c9 <= exnR0_c8;
      D_c9 <= D_c8;
      betaw24_c9 <= betaw24_c8;
      q24_copy9_c9 <= q24_copy9_c8;
      qP28_c9 <= qP28_c8;
      qM28_c9 <= qM28_c8;
      qP27_c9 <= qP27_c8;
      qM27_c9 <= qM27_c8;
      qP26_c9 <= qP26_c8;
      qM26_c9 <= qM26_c8;
      qP25_c9 <= qP25_c8;
      qM25_c9 <= qM25_c8;
    end
    if (ce_10) begin
      expR0_c10 <= expR0_c9;
      sR_c10 <= sR_c9;
      exnR0_c10 <= exnR0_c9;
      D_c10 <= D_c9;
      betaw24_c10 <= betaw24_c9;
      q24_c10 <= q24_c9;
      absq24D_c10 <= absq24D_c9;
      qP28_c10 <= qP28_c9;
      qM28_c10 <= qM28_c9;
      qP27_c10 <= qP27_c9;
      qM27_c10 <= qM27_c9;
      qP26_c10 <= qP26_c9;
      qM26_c10 <= qM26_c9;
      qP25_c10 <= qP25_c9;
      qM25_c10 <= qM25_c9;
      qP24_c10 <= qP24_c9;
      qM24_c10 <= qM24_c9;
    end
    if (ce_11) begin
      expR0_c11 <= expR0_c10;
      sR_c11 <= sR_c10;
      exnR0_c11 <= exnR0_c10;
      D_c11 <= D_c10;
      betaw23_c11 <= betaw23_c10;
      q23_copy10_c11 <= q23_copy10_c10;
      qP28_c11 <= qP28_c10;
      qM28_c11 <= qM28_c10;
      qP27_c11 <= qP27_c10;
      qM27_c11 <= qM27_c10;
      qP26_c11 <= qP26_c10;
      qM26_c11 <= qM26_c10;
      qP25_c11 <= qP25_c10;
      qM25_c11 <= qM25_c10;
      qP24_c11 <= qP24_c10;
      qM24_c11 <= qM24_c10;
    end
    if (ce_12) begin
      expR0_c12 <= expR0_c11;
      sR_c12 <= sR_c11;
      exnR0_c12 <= exnR0_c11;
      D_c12 <= D_c11;
      betaw23_c12 <= betaw23_c11;
      q23_c12 <= q23_c11;
      absq23D_c12 <= absq23D_c11;
      qP28_c12 <= qP28_c11;
      qM28_c12 <= qM28_c11;
      qP27_c12 <= qP27_c11;
      qM27_c12 <= qM27_c11;
      qP26_c12 <= qP26_c11;
      qM26_c12 <= qM26_c11;
      qP25_c12 <= qP25_c11;
      qM25_c12 <= qM25_c11;
      qP24_c12 <= qP24_c11;
      qM24_c12 <= qM24_c11;
      qP23_c12 <= qP23_c11;
      qM23_c12 <= qM23_c11;
    end
    if (ce_13) begin
      expR0_c13 <= expR0_c12;
      sR_c13 <= sR_c12;
      exnR0_c13 <= exnR0_c12;
      D_c13 <= D_c12;
      betaw22_c13 <= betaw22_c12;
      q22_copy11_c13 <= q22_copy11_c12;
      qP28_c13 <= qP28_c12;
      qM28_c13 <= qM28_c12;
      qP27_c13 <= qP27_c12;
      qM27_c13 <= qM27_c12;
      qP26_c13 <= qP26_c12;
      qM26_c13 <= qM26_c12;
      qP25_c13 <= qP25_c12;
      qM25_c13 <= qM25_c12;
      qP24_c13 <= qP24_c12;
      qM24_c13 <= qM24_c12;
      qP23_c13 <= qP23_c12;
      qM23_c13 <= qM23_c12;
    end
    if (ce_14) begin
      expR0_c14 <= expR0_c13;
      sR_c14 <= sR_c13;
      exnR0_c14 <= exnR0_c13;
      D_c14 <= D_c13;
      betaw22_c14 <= betaw22_c13;
      q22_c14 <= q22_c13;
      absq22D_c14 <= absq22D_c13;
      qP28_c14 <= qP28_c13;
      qM28_c14 <= qM28_c13;
      qP27_c14 <= qP27_c13;
      qM27_c14 <= qM27_c13;
      qP26_c14 <= qP26_c13;
      qM26_c14 <= qM26_c13;
      qP25_c14 <= qP25_c13;
      qM25_c14 <= qM25_c13;
      qP24_c14 <= qP24_c13;
      qM24_c14 <= qM24_c13;
      qP23_c14 <= qP23_c13;
      qM23_c14 <= qM23_c13;
      qP22_c14 <= qP22_c13;
      qM22_c14 <= qM22_c13;
    end
    if (ce_15) begin
      expR0_c15 <= expR0_c14;
      sR_c15 <= sR_c14;
      exnR0_c15 <= exnR0_c14;
      D_c15 <= D_c14;
      betaw22_c15 <= betaw22_c14;
      q22_c15 <= q22_c14;
      absq22D_c15 <= absq22D_c14;
      qP28_c15 <= qP28_c14;
      qM28_c15 <= qM28_c14;
      qP27_c15 <= qP27_c14;
      qM27_c15 <= qM27_c14;
      qP26_c15 <= qP26_c14;
      qM26_c15 <= qM26_c14;
      qP25_c15 <= qP25_c14;
      qM25_c15 <= qM25_c14;
      qP24_c15 <= qP24_c14;
      qM24_c15 <= qM24_c14;
      qP23_c15 <= qP23_c14;
      qM23_c15 <= qM23_c14;
      qP22_c15 <= qP22_c14;
      qM22_c15 <= qM22_c14;
    end
    if (ce_16) begin
      expR0_c16 <= expR0_c15;
      sR_c16 <= sR_c15;
      exnR0_c16 <= exnR0_c15;
      D_c16 <= D_c15;
      betaw21_c16 <= betaw21_c15;
      q21_c16 <= q21_c15;
      absq21D_c16 <= absq21D_c15;
      qP28_c16 <= qP28_c15;
      qM28_c16 <= qM28_c15;
      qP27_c16 <= qP27_c15;
      qM27_c16 <= qM27_c15;
      qP26_c16 <= qP26_c15;
      qM26_c16 <= qM26_c15;
      qP25_c16 <= qP25_c15;
      qM25_c16 <= qM25_c15;
      qP24_c16 <= qP24_c15;
      qM24_c16 <= qM24_c15;
      qP23_c16 <= qP23_c15;
      qM23_c16 <= qM23_c15;
      qP22_c16 <= qP22_c15;
      qM22_c16 <= qM22_c15;
      qP21_c16 <= qP21_c15;
      qM21_c16 <= qM21_c15;
    end
    if (ce_17) begin
      expR0_c17 <= expR0_c16;
      sR_c17 <= sR_c16;
      exnR0_c17 <= exnR0_c16;
      D_c17 <= D_c16;
      betaw21_c17 <= betaw21_c16;
      q21_c17 <= q21_c16;
      absq21D_c17 <= absq21D_c16;
      qP28_c17 <= qP28_c16;
      qM28_c17 <= qM28_c16;
      qP27_c17 <= qP27_c16;
      qM27_c17 <= qM27_c16;
      qP26_c17 <= qP26_c16;
      qM26_c17 <= qM26_c16;
      qP25_c17 <= qP25_c16;
      qM25_c17 <= qM25_c16;
      qP24_c17 <= qP24_c16;
      qM24_c17 <= qM24_c16;
      qP23_c17 <= qP23_c16;
      qM23_c17 <= qM23_c16;
      qP22_c17 <= qP22_c16;
      qM22_c17 <= qM22_c16;
      qP21_c17 <= qP21_c16;
      qM21_c17 <= qM21_c16;
    end
    if (ce_18) begin
      expR0_c18 <= expR0_c17;
      sR_c18 <= sR_c17;
      exnR0_c18 <= exnR0_c17;
      D_c18 <= D_c17;
      betaw20_c18 <= betaw20_c17;
      q20_c18 <= q20_c17;
      absq20D_c18 <= absq20D_c17;
      qP28_c18 <= qP28_c17;
      qM28_c18 <= qM28_c17;
      qP27_c18 <= qP27_c17;
      qM27_c18 <= qM27_c17;
      qP26_c18 <= qP26_c17;
      qM26_c18 <= qM26_c17;
      qP25_c18 <= qP25_c17;
      qM25_c18 <= qM25_c17;
      qP24_c18 <= qP24_c17;
      qM24_c18 <= qM24_c17;
      qP23_c18 <= qP23_c17;
      qM23_c18 <= qM23_c17;
      qP22_c18 <= qP22_c17;
      qM22_c18 <= qM22_c17;
      qP21_c18 <= qP21_c17;
      qM21_c18 <= qM21_c17;
      qP20_c18 <= qP20_c17;
      qM20_c18 <= qM20_c17;
    end
    if (ce_19) begin
      expR0_c19 <= expR0_c18;
      sR_c19 <= sR_c18;
      exnR0_c19 <= exnR0_c18;
      D_c19 <= D_c18;
      betaw20_c19 <= betaw20_c18;
      q20_c19 <= q20_c18;
      absq20D_c19 <= absq20D_c18;
      qP28_c19 <= qP28_c18;
      qM28_c19 <= qM28_c18;
      qP27_c19 <= qP27_c18;
      qM27_c19 <= qM27_c18;
      qP26_c19 <= qP26_c18;
      qM26_c19 <= qM26_c18;
      qP25_c19 <= qP25_c18;
      qM25_c19 <= qM25_c18;
      qP24_c19 <= qP24_c18;
      qM24_c19 <= qM24_c18;
      qP23_c19 <= qP23_c18;
      qM23_c19 <= qM23_c18;
      qP22_c19 <= qP22_c18;
      qM22_c19 <= qM22_c18;
      qP21_c19 <= qP21_c18;
      qM21_c19 <= qM21_c18;
      qP20_c19 <= qP20_c18;
      qM20_c19 <= qM20_c18;
    end
    if (ce_20) begin
      expR0_c20 <= expR0_c19;
      sR_c20 <= sR_c19;
      exnR0_c20 <= exnR0_c19;
      D_c20 <= D_c19;
      betaw19_c20 <= betaw19_c19;
      q19_c20 <= q19_c19;
      absq19D_c20 <= absq19D_c19;
      qP28_c20 <= qP28_c19;
      qM28_c20 <= qM28_c19;
      qP27_c20 <= qP27_c19;
      qM27_c20 <= qM27_c19;
      qP26_c20 <= qP26_c19;
      qM26_c20 <= qM26_c19;
      qP25_c20 <= qP25_c19;
      qM25_c20 <= qM25_c19;
      qP24_c20 <= qP24_c19;
      qM24_c20 <= qM24_c19;
      qP23_c20 <= qP23_c19;
      qM23_c20 <= qM23_c19;
      qP22_c20 <= qP22_c19;
      qM22_c20 <= qM22_c19;
      qP21_c20 <= qP21_c19;
      qM21_c20 <= qM21_c19;
      qP20_c20 <= qP20_c19;
      qM20_c20 <= qM20_c19;
      qP19_c20 <= qP19_c19;
      qM19_c20 <= qM19_c19;
    end
    if (ce_21) begin
      expR0_c21 <= expR0_c20;
      sR_c21 <= sR_c20;
      exnR0_c21 <= exnR0_c20;
      D_c21 <= D_c20;
      betaw19_c21 <= betaw19_c20;
      q19_c21 <= q19_c20;
      absq19D_c21 <= absq19D_c20;
      qP28_c21 <= qP28_c20;
      qM28_c21 <= qM28_c20;
      qP27_c21 <= qP27_c20;
      qM27_c21 <= qM27_c20;
      qP26_c21 <= qP26_c20;
      qM26_c21 <= qM26_c20;
      qP25_c21 <= qP25_c20;
      qM25_c21 <= qM25_c20;
      qP24_c21 <= qP24_c20;
      qM24_c21 <= qM24_c20;
      qP23_c21 <= qP23_c20;
      qM23_c21 <= qM23_c20;
      qP22_c21 <= qP22_c20;
      qM22_c21 <= qM22_c20;
      qP21_c21 <= qP21_c20;
      qM21_c21 <= qM21_c20;
      qP20_c21 <= qP20_c20;
      qM20_c21 <= qM20_c20;
      qP19_c21 <= qP19_c20;
      qM19_c21 <= qM19_c20;
    end
    if (ce_22) begin
      expR0_c22 <= expR0_c21;
      sR_c22 <= sR_c21;
      exnR0_c22 <= exnR0_c21;
      D_c22 <= D_c21;
      betaw18_c22 <= betaw18_c21;
      q18_copy15_c22 <= q18_copy15_c21;
      qP28_c22 <= qP28_c21;
      qM28_c22 <= qM28_c21;
      qP27_c22 <= qP27_c21;
      qM27_c22 <= qM27_c21;
      qP26_c22 <= qP26_c21;
      qM26_c22 <= qM26_c21;
      qP25_c22 <= qP25_c21;
      qM25_c22 <= qM25_c21;
      qP24_c22 <= qP24_c21;
      qM24_c22 <= qM24_c21;
      qP23_c22 <= qP23_c21;
      qM23_c22 <= qM23_c21;
      qP22_c22 <= qP22_c21;
      qM22_c22 <= qM22_c21;
      qP21_c22 <= qP21_c21;
      qM21_c22 <= qM21_c21;
      qP20_c22 <= qP20_c21;
      qM20_c22 <= qM20_c21;
      qP19_c22 <= qP19_c21;
      qM19_c22 <= qM19_c21;
    end
    if (ce_23) begin
      expR0_c23 <= expR0_c22;
      sR_c23 <= sR_c22;
      exnR0_c23 <= exnR0_c22;
      D_c23 <= D_c22;
      betaw18_c23 <= betaw18_c22;
      q18_c23 <= q18_c22;
      absq18D_c23 <= absq18D_c22;
      qP28_c23 <= qP28_c22;
      qM28_c23 <= qM28_c22;
      qP27_c23 <= qP27_c22;
      qM27_c23 <= qM27_c22;
      qP26_c23 <= qP26_c22;
      qM26_c23 <= qM26_c22;
      qP25_c23 <= qP25_c22;
      qM25_c23 <= qM25_c22;
      qP24_c23 <= qP24_c22;
      qM24_c23 <= qM24_c22;
      qP23_c23 <= qP23_c22;
      qM23_c23 <= qM23_c22;
      qP22_c23 <= qP22_c22;
      qM22_c23 <= qM22_c22;
      qP21_c23 <= qP21_c22;
      qM21_c23 <= qM21_c22;
      qP20_c23 <= qP20_c22;
      qM20_c23 <= qM20_c22;
      qP19_c23 <= qP19_c22;
      qM19_c23 <= qM19_c22;
      qP18_c23 <= qP18_c22;
      qM18_c23 <= qM18_c22;
    end
    if (ce_24) begin
      expR0_c24 <= expR0_c23;
      sR_c24 <= sR_c23;
      exnR0_c24 <= exnR0_c23;
      D_c24 <= D_c23;
      betaw17_c24 <= betaw17_c23;
      q17_copy16_c24 <= q17_copy16_c23;
      qP28_c24 <= qP28_c23;
      qM28_c24 <= qM28_c23;
      qP27_c24 <= qP27_c23;
      qM27_c24 <= qM27_c23;
      qP26_c24 <= qP26_c23;
      qM26_c24 <= qM26_c23;
      qP25_c24 <= qP25_c23;
      qM25_c24 <= qM25_c23;
      qP24_c24 <= qP24_c23;
      qM24_c24 <= qM24_c23;
      qP23_c24 <= qP23_c23;
      qM23_c24 <= qM23_c23;
      qP22_c24 <= qP22_c23;
      qM22_c24 <= qM22_c23;
      qP21_c24 <= qP21_c23;
      qM21_c24 <= qM21_c23;
      qP20_c24 <= qP20_c23;
      qM20_c24 <= qM20_c23;
      qP19_c24 <= qP19_c23;
      qM19_c24 <= qM19_c23;
      qP18_c24 <= qP18_c23;
      qM18_c24 <= qM18_c23;
    end
    if (ce_25) begin
      expR0_c25 <= expR0_c24;
      sR_c25 <= sR_c24;
      exnR0_c25 <= exnR0_c24;
      D_c25 <= D_c24;
      betaw17_c25 <= betaw17_c24;
      q17_c25 <= q17_c24;
      absq17D_c25 <= absq17D_c24;
      qP28_c25 <= qP28_c24;
      qM28_c25 <= qM28_c24;
      qP27_c25 <= qP27_c24;
      qM27_c25 <= qM27_c24;
      qP26_c25 <= qP26_c24;
      qM26_c25 <= qM26_c24;
      qP25_c25 <= qP25_c24;
      qM25_c25 <= qM25_c24;
      qP24_c25 <= qP24_c24;
      qM24_c25 <= qM24_c24;
      qP23_c25 <= qP23_c24;
      qM23_c25 <= qM23_c24;
      qP22_c25 <= qP22_c24;
      qM22_c25 <= qM22_c24;
      qP21_c25 <= qP21_c24;
      qM21_c25 <= qM21_c24;
      qP20_c25 <= qP20_c24;
      qM20_c25 <= qM20_c24;
      qP19_c25 <= qP19_c24;
      qM19_c25 <= qM19_c24;
      qP18_c25 <= qP18_c24;
      qM18_c25 <= qM18_c24;
      qP17_c25 <= qP17_c24;
      qM17_c25 <= qM17_c24;
    end
    if (ce_26) begin
      expR0_c26 <= expR0_c25;
      sR_c26 <= sR_c25;
      exnR0_c26 <= exnR0_c25;
      D_c26 <= D_c25;
      betaw16_c26 <= betaw16_c25;
      q16_copy17_c26 <= q16_copy17_c25;
      qP28_c26 <= qP28_c25;
      qM28_c26 <= qM28_c25;
      qP27_c26 <= qP27_c25;
      qM27_c26 <= qM27_c25;
      qP26_c26 <= qP26_c25;
      qM26_c26 <= qM26_c25;
      qP25_c26 <= qP25_c25;
      qM25_c26 <= qM25_c25;
      qP24_c26 <= qP24_c25;
      qM24_c26 <= qM24_c25;
      qP23_c26 <= qP23_c25;
      qM23_c26 <= qM23_c25;
      qP22_c26 <= qP22_c25;
      qM22_c26 <= qM22_c25;
      qP21_c26 <= qP21_c25;
      qM21_c26 <= qM21_c25;
      qP20_c26 <= qP20_c25;
      qM20_c26 <= qM20_c25;
      qP19_c26 <= qP19_c25;
      qM19_c26 <= qM19_c25;
      qP18_c26 <= qP18_c25;
      qM18_c26 <= qM18_c25;
      qP17_c26 <= qP17_c25;
      qM17_c26 <= qM17_c25;
    end
    if (ce_27) begin
      expR0_c27 <= expR0_c26;
      sR_c27 <= sR_c26;
      exnR0_c27 <= exnR0_c26;
      D_c27 <= D_c26;
      betaw16_c27 <= betaw16_c26;
      q16_c27 <= q16_c26;
      absq16D_c27 <= absq16D_c26;
      qP28_c27 <= qP28_c26;
      qM28_c27 <= qM28_c26;
      qP27_c27 <= qP27_c26;
      qM27_c27 <= qM27_c26;
      qP26_c27 <= qP26_c26;
      qM26_c27 <= qM26_c26;
      qP25_c27 <= qP25_c26;
      qM25_c27 <= qM25_c26;
      qP24_c27 <= qP24_c26;
      qM24_c27 <= qM24_c26;
      qP23_c27 <= qP23_c26;
      qM23_c27 <= qM23_c26;
      qP22_c27 <= qP22_c26;
      qM22_c27 <= qM22_c26;
      qP21_c27 <= qP21_c26;
      qM21_c27 <= qM21_c26;
      qP20_c27 <= qP20_c26;
      qM20_c27 <= qM20_c26;
      qP19_c27 <= qP19_c26;
      qM19_c27 <= qM19_c26;
      qP18_c27 <= qP18_c26;
      qM18_c27 <= qM18_c26;
      qP17_c27 <= qP17_c26;
      qM17_c27 <= qM17_c26;
      qP16_c27 <= qP16_c26;
      qM16_c27 <= qM16_c26;
    end
    if (ce_28) begin
      expR0_c28 <= expR0_c27;
      sR_c28 <= sR_c27;
      exnR0_c28 <= exnR0_c27;
      D_c28 <= D_c27;
      betaw15_c28 <= betaw15_c27;
      q15_copy18_c28 <= q15_copy18_c27;
      qP28_c28 <= qP28_c27;
      qM28_c28 <= qM28_c27;
      qP27_c28 <= qP27_c27;
      qM27_c28 <= qM27_c27;
      qP26_c28 <= qP26_c27;
      qM26_c28 <= qM26_c27;
      qP25_c28 <= qP25_c27;
      qM25_c28 <= qM25_c27;
      qP24_c28 <= qP24_c27;
      qM24_c28 <= qM24_c27;
      qP23_c28 <= qP23_c27;
      qM23_c28 <= qM23_c27;
      qP22_c28 <= qP22_c27;
      qM22_c28 <= qM22_c27;
      qP21_c28 <= qP21_c27;
      qM21_c28 <= qM21_c27;
      qP20_c28 <= qP20_c27;
      qM20_c28 <= qM20_c27;
      qP19_c28 <= qP19_c27;
      qM19_c28 <= qM19_c27;
      qP18_c28 <= qP18_c27;
      qM18_c28 <= qM18_c27;
      qP17_c28 <= qP17_c27;
      qM17_c28 <= qM17_c27;
      qP16_c28 <= qP16_c27;
      qM16_c28 <= qM16_c27;
    end
    if (ce_29) begin
      expR0_c29 <= expR0_c28;
      sR_c29 <= sR_c28;
      exnR0_c29 <= exnR0_c28;
      D_c29 <= D_c28;
      betaw15_c29 <= betaw15_c28;
      q15_c29 <= q15_c28;
      absq15D_c29 <= absq15D_c28;
      qP28_c29 <= qP28_c28;
      qM28_c29 <= qM28_c28;
      qP27_c29 <= qP27_c28;
      qM27_c29 <= qM27_c28;
      qP26_c29 <= qP26_c28;
      qM26_c29 <= qM26_c28;
      qP25_c29 <= qP25_c28;
      qM25_c29 <= qM25_c28;
      qP24_c29 <= qP24_c28;
      qM24_c29 <= qM24_c28;
      qP23_c29 <= qP23_c28;
      qM23_c29 <= qM23_c28;
      qP22_c29 <= qP22_c28;
      qM22_c29 <= qM22_c28;
      qP21_c29 <= qP21_c28;
      qM21_c29 <= qM21_c28;
      qP20_c29 <= qP20_c28;
      qM20_c29 <= qM20_c28;
      qP19_c29 <= qP19_c28;
      qM19_c29 <= qM19_c28;
      qP18_c29 <= qP18_c28;
      qM18_c29 <= qM18_c28;
      qP17_c29 <= qP17_c28;
      qM17_c29 <= qM17_c28;
      qP16_c29 <= qP16_c28;
      qM16_c29 <= qM16_c28;
      qP15_c29 <= qP15_c28;
      qM15_c29 <= qM15_c28;
    end
    if (ce_30) begin
      expR0_c30 <= expR0_c29;
      sR_c30 <= sR_c29;
      exnR0_c30 <= exnR0_c29;
      D_c30 <= D_c29;
      betaw15_c30 <= betaw15_c29;
      q15_c30 <= q15_c29;
      absq15D_c30 <= absq15D_c29;
      qP28_c30 <= qP28_c29;
      qM28_c30 <= qM28_c29;
      qP27_c30 <= qP27_c29;
      qM27_c30 <= qM27_c29;
      qP26_c30 <= qP26_c29;
      qM26_c30 <= qM26_c29;
      qP25_c30 <= qP25_c29;
      qM25_c30 <= qM25_c29;
      qP24_c30 <= qP24_c29;
      qM24_c30 <= qM24_c29;
      qP23_c30 <= qP23_c29;
      qM23_c30 <= qM23_c29;
      qP22_c30 <= qP22_c29;
      qM22_c30 <= qM22_c29;
      qP21_c30 <= qP21_c29;
      qM21_c30 <= qM21_c29;
      qP20_c30 <= qP20_c29;
      qM20_c30 <= qM20_c29;
      qP19_c30 <= qP19_c29;
      qM19_c30 <= qM19_c29;
      qP18_c30 <= qP18_c29;
      qM18_c30 <= qM18_c29;
      qP17_c30 <= qP17_c29;
      qM17_c30 <= qM17_c29;
      qP16_c30 <= qP16_c29;
      qM16_c30 <= qM16_c29;
      qP15_c30 <= qP15_c29;
      qM15_c30 <= qM15_c29;
    end
    if (ce_31) begin
      expR0_c31 <= expR0_c30;
      sR_c31 <= sR_c30;
      exnR0_c31 <= exnR0_c30;
      D_c31 <= D_c30;
      betaw14_c31 <= betaw14_c30;
      q14_c31 <= q14_c30;
      absq14D_c31 <= absq14D_c30;
      qP28_c31 <= qP28_c30;
      qM28_c31 <= qM28_c30;
      qP27_c31 <= qP27_c30;
      qM27_c31 <= qM27_c30;
      qP26_c31 <= qP26_c30;
      qM26_c31 <= qM26_c30;
      qP25_c31 <= qP25_c30;
      qM25_c31 <= qM25_c30;
      qP24_c31 <= qP24_c30;
      qM24_c31 <= qM24_c30;
      qP23_c31 <= qP23_c30;
      qM23_c31 <= qM23_c30;
      qP22_c31 <= qP22_c30;
      qM22_c31 <= qM22_c30;
      qP21_c31 <= qP21_c30;
      qM21_c31 <= qM21_c30;
      qP20_c31 <= qP20_c30;
      qM20_c31 <= qM20_c30;
      qP19_c31 <= qP19_c30;
      qM19_c31 <= qM19_c30;
      qP18_c31 <= qP18_c30;
      qM18_c31 <= qM18_c30;
      qP17_c31 <= qP17_c30;
      qM17_c31 <= qM17_c30;
      qP16_c31 <= qP16_c30;
      qM16_c31 <= qM16_c30;
      qP15_c31 <= qP15_c30;
      qM15_c31 <= qM15_c30;
      qP14_c31 <= qP14_c30;
      qM14_c31 <= qM14_c30;
    end
    if (ce_32) begin
      expR0_c32 <= expR0_c31;
      sR_c32 <= sR_c31;
      exnR0_c32 <= exnR0_c31;
      D_c32 <= D_c31;
      betaw14_c32 <= betaw14_c31;
      q14_c32 <= q14_c31;
      absq14D_c32 <= absq14D_c31;
      qP28_c32 <= qP28_c31;
      qM28_c32 <= qM28_c31;
      qP27_c32 <= qP27_c31;
      qM27_c32 <= qM27_c31;
      qP26_c32 <= qP26_c31;
      qM26_c32 <= qM26_c31;
      qP25_c32 <= qP25_c31;
      qM25_c32 <= qM25_c31;
      qP24_c32 <= qP24_c31;
      qM24_c32 <= qM24_c31;
      qP23_c32 <= qP23_c31;
      qM23_c32 <= qM23_c31;
      qP22_c32 <= qP22_c31;
      qM22_c32 <= qM22_c31;
      qP21_c32 <= qP21_c31;
      qM21_c32 <= qM21_c31;
      qP20_c32 <= qP20_c31;
      qM20_c32 <= qM20_c31;
      qP19_c32 <= qP19_c31;
      qM19_c32 <= qM19_c31;
      qP18_c32 <= qP18_c31;
      qM18_c32 <= qM18_c31;
      qP17_c32 <= qP17_c31;
      qM17_c32 <= qM17_c31;
      qP16_c32 <= qP16_c31;
      qM16_c32 <= qM16_c31;
      qP15_c32 <= qP15_c31;
      qM15_c32 <= qM15_c31;
      qP14_c32 <= qP14_c31;
      qM14_c32 <= qM14_c31;
    end
    if (ce_33) begin
      expR0_c33 <= expR0_c32;
      sR_c33 <= sR_c32;
      exnR0_c33 <= exnR0_c32;
      D_c33 <= D_c32;
      betaw13_c33 <= betaw13_c32;
      q13_c33 <= q13_c32;
      absq13D_c33 <= absq13D_c32;
      qP28_c33 <= qP28_c32;
      qM28_c33 <= qM28_c32;
      qP27_c33 <= qP27_c32;
      qM27_c33 <= qM27_c32;
      qP26_c33 <= qP26_c32;
      qM26_c33 <= qM26_c32;
      qP25_c33 <= qP25_c32;
      qM25_c33 <= qM25_c32;
      qP24_c33 <= qP24_c32;
      qM24_c33 <= qM24_c32;
      qP23_c33 <= qP23_c32;
      qM23_c33 <= qM23_c32;
      qP22_c33 <= qP22_c32;
      qM22_c33 <= qM22_c32;
      qP21_c33 <= qP21_c32;
      qM21_c33 <= qM21_c32;
      qP20_c33 <= qP20_c32;
      qM20_c33 <= qM20_c32;
      qP19_c33 <= qP19_c32;
      qM19_c33 <= qM19_c32;
      qP18_c33 <= qP18_c32;
      qM18_c33 <= qM18_c32;
      qP17_c33 <= qP17_c32;
      qM17_c33 <= qM17_c32;
      qP16_c33 <= qP16_c32;
      qM16_c33 <= qM16_c32;
      qP15_c33 <= qP15_c32;
      qM15_c33 <= qM15_c32;
      qP14_c33 <= qP14_c32;
      qM14_c33 <= qM14_c32;
      qP13_c33 <= qP13_c32;
      qM13_c33 <= qM13_c32;
    end
    if (ce_34) begin
      expR0_c34 <= expR0_c33;
      sR_c34 <= sR_c33;
      exnR0_c34 <= exnR0_c33;
      D_c34 <= D_c33;
      betaw13_c34 <= betaw13_c33;
      q13_c34 <= q13_c33;
      absq13D_c34 <= absq13D_c33;
      qP28_c34 <= qP28_c33;
      qM28_c34 <= qM28_c33;
      qP27_c34 <= qP27_c33;
      qM27_c34 <= qM27_c33;
      qP26_c34 <= qP26_c33;
      qM26_c34 <= qM26_c33;
      qP25_c34 <= qP25_c33;
      qM25_c34 <= qM25_c33;
      qP24_c34 <= qP24_c33;
      qM24_c34 <= qM24_c33;
      qP23_c34 <= qP23_c33;
      qM23_c34 <= qM23_c33;
      qP22_c34 <= qP22_c33;
      qM22_c34 <= qM22_c33;
      qP21_c34 <= qP21_c33;
      qM21_c34 <= qM21_c33;
      qP20_c34 <= qP20_c33;
      qM20_c34 <= qM20_c33;
      qP19_c34 <= qP19_c33;
      qM19_c34 <= qM19_c33;
      qP18_c34 <= qP18_c33;
      qM18_c34 <= qM18_c33;
      qP17_c34 <= qP17_c33;
      qM17_c34 <= qM17_c33;
      qP16_c34 <= qP16_c33;
      qM16_c34 <= qM16_c33;
      qP15_c34 <= qP15_c33;
      qM15_c34 <= qM15_c33;
      qP14_c34 <= qP14_c33;
      qM14_c34 <= qM14_c33;
      qP13_c34 <= qP13_c33;
      qM13_c34 <= qM13_c33;
    end
    if (ce_35) begin
      expR0_c35 <= expR0_c34;
      sR_c35 <= sR_c34;
      exnR0_c35 <= exnR0_c34;
      D_c35 <= D_c34;
      betaw12_c35 <= betaw12_c34;
      q12_c35 <= q12_c34;
      absq12D_c35 <= absq12D_c34;
      qP28_c35 <= qP28_c34;
      qM28_c35 <= qM28_c34;
      qP27_c35 <= qP27_c34;
      qM27_c35 <= qM27_c34;
      qP26_c35 <= qP26_c34;
      qM26_c35 <= qM26_c34;
      qP25_c35 <= qP25_c34;
      qM25_c35 <= qM25_c34;
      qP24_c35 <= qP24_c34;
      qM24_c35 <= qM24_c34;
      qP23_c35 <= qP23_c34;
      qM23_c35 <= qM23_c34;
      qP22_c35 <= qP22_c34;
      qM22_c35 <= qM22_c34;
      qP21_c35 <= qP21_c34;
      qM21_c35 <= qM21_c34;
      qP20_c35 <= qP20_c34;
      qM20_c35 <= qM20_c34;
      qP19_c35 <= qP19_c34;
      qM19_c35 <= qM19_c34;
      qP18_c35 <= qP18_c34;
      qM18_c35 <= qM18_c34;
      qP17_c35 <= qP17_c34;
      qM17_c35 <= qM17_c34;
      qP16_c35 <= qP16_c34;
      qM16_c35 <= qM16_c34;
      qP15_c35 <= qP15_c34;
      qM15_c35 <= qM15_c34;
      qP14_c35 <= qP14_c34;
      qM14_c35 <= qM14_c34;
      qP13_c35 <= qP13_c34;
      qM13_c35 <= qM13_c34;
      qP12_c35 <= qP12_c34;
      qM12_c35 <= qM12_c34;
    end
    if (ce_36) begin
      expR0_c36 <= expR0_c35;
      sR_c36 <= sR_c35;
      exnR0_c36 <= exnR0_c35;
      D_c36 <= D_c35;
      betaw12_c36 <= betaw12_c35;
      q12_c36 <= q12_c35;
      absq12D_c36 <= absq12D_c35;
      qP28_c36 <= qP28_c35;
      qM28_c36 <= qM28_c35;
      qP27_c36 <= qP27_c35;
      qM27_c36 <= qM27_c35;
      qP26_c36 <= qP26_c35;
      qM26_c36 <= qM26_c35;
      qP25_c36 <= qP25_c35;
      qM25_c36 <= qM25_c35;
      qP24_c36 <= qP24_c35;
      qM24_c36 <= qM24_c35;
      qP23_c36 <= qP23_c35;
      qM23_c36 <= qM23_c35;
      qP22_c36 <= qP22_c35;
      qM22_c36 <= qM22_c35;
      qP21_c36 <= qP21_c35;
      qM21_c36 <= qM21_c35;
      qP20_c36 <= qP20_c35;
      qM20_c36 <= qM20_c35;
      qP19_c36 <= qP19_c35;
      qM19_c36 <= qM19_c35;
      qP18_c36 <= qP18_c35;
      qM18_c36 <= qM18_c35;
      qP17_c36 <= qP17_c35;
      qM17_c36 <= qM17_c35;
      qP16_c36 <= qP16_c35;
      qM16_c36 <= qM16_c35;
      qP15_c36 <= qP15_c35;
      qM15_c36 <= qM15_c35;
      qP14_c36 <= qP14_c35;
      qM14_c36 <= qM14_c35;
      qP13_c36 <= qP13_c35;
      qM13_c36 <= qM13_c35;
      qP12_c36 <= qP12_c35;
      qM12_c36 <= qM12_c35;
    end
    if (ce_37) begin
      expR0_c37 <= expR0_c36;
      sR_c37 <= sR_c36;
      exnR0_c37 <= exnR0_c36;
      D_c37 <= D_c36;
      betaw11_c37 <= betaw11_c36;
      q11_copy22_c37 <= q11_copy22_c36;
      qP28_c37 <= qP28_c36;
      qM28_c37 <= qM28_c36;
      qP27_c37 <= qP27_c36;
      qM27_c37 <= qM27_c36;
      qP26_c37 <= qP26_c36;
      qM26_c37 <= qM26_c36;
      qP25_c37 <= qP25_c36;
      qM25_c37 <= qM25_c36;
      qP24_c37 <= qP24_c36;
      qM24_c37 <= qM24_c36;
      qP23_c37 <= qP23_c36;
      qM23_c37 <= qM23_c36;
      qP22_c37 <= qP22_c36;
      qM22_c37 <= qM22_c36;
      qP21_c37 <= qP21_c36;
      qM21_c37 <= qM21_c36;
      qP20_c37 <= qP20_c36;
      qM20_c37 <= qM20_c36;
      qP19_c37 <= qP19_c36;
      qM19_c37 <= qM19_c36;
      qP18_c37 <= qP18_c36;
      qM18_c37 <= qM18_c36;
      qP17_c37 <= qP17_c36;
      qM17_c37 <= qM17_c36;
      qP16_c37 <= qP16_c36;
      qM16_c37 <= qM16_c36;
      qP15_c37 <= qP15_c36;
      qM15_c37 <= qM15_c36;
      qP14_c37 <= qP14_c36;
      qM14_c37 <= qM14_c36;
      qP13_c37 <= qP13_c36;
      qM13_c37 <= qM13_c36;
      qP12_c37 <= qP12_c36;
      qM12_c37 <= qM12_c36;
    end
    if (ce_38) begin
      expR0_c38 <= expR0_c37;
      sR_c38 <= sR_c37;
      exnR0_c38 <= exnR0_c37;
      D_c38 <= D_c37;
      betaw11_c38 <= betaw11_c37;
      q11_c38 <= q11_c37;
      absq11D_c38 <= absq11D_c37;
      qP28_c38 <= qP28_c37;
      qM28_c38 <= qM28_c37;
      qP27_c38 <= qP27_c37;
      qM27_c38 <= qM27_c37;
      qP26_c38 <= qP26_c37;
      qM26_c38 <= qM26_c37;
      qP25_c38 <= qP25_c37;
      qM25_c38 <= qM25_c37;
      qP24_c38 <= qP24_c37;
      qM24_c38 <= qM24_c37;
      qP23_c38 <= qP23_c37;
      qM23_c38 <= qM23_c37;
      qP22_c38 <= qP22_c37;
      qM22_c38 <= qM22_c37;
      qP21_c38 <= qP21_c37;
      qM21_c38 <= qM21_c37;
      qP20_c38 <= qP20_c37;
      qM20_c38 <= qM20_c37;
      qP19_c38 <= qP19_c37;
      qM19_c38 <= qM19_c37;
      qP18_c38 <= qP18_c37;
      qM18_c38 <= qM18_c37;
      qP17_c38 <= qP17_c37;
      qM17_c38 <= qM17_c37;
      qP16_c38 <= qP16_c37;
      qM16_c38 <= qM16_c37;
      qP15_c38 <= qP15_c37;
      qM15_c38 <= qM15_c37;
      qP14_c38 <= qP14_c37;
      qM14_c38 <= qM14_c37;
      qP13_c38 <= qP13_c37;
      qM13_c38 <= qM13_c37;
      qP12_c38 <= qP12_c37;
      qM12_c38 <= qM12_c37;
      qP11_c38 <= qP11_c37;
      qM11_c38 <= qM11_c37;
    end
    if (ce_39) begin
      expR0_c39 <= expR0_c38;
      sR_c39 <= sR_c38;
      exnR0_c39 <= exnR0_c38;
      D_c39 <= D_c38;
      betaw10_c39 <= betaw10_c38;
      q10_copy23_c39 <= q10_copy23_c38;
      qP28_c39 <= qP28_c38;
      qM28_c39 <= qM28_c38;
      qP27_c39 <= qP27_c38;
      qM27_c39 <= qM27_c38;
      qP26_c39 <= qP26_c38;
      qM26_c39 <= qM26_c38;
      qP25_c39 <= qP25_c38;
      qM25_c39 <= qM25_c38;
      qP24_c39 <= qP24_c38;
      qM24_c39 <= qM24_c38;
      qP23_c39 <= qP23_c38;
      qM23_c39 <= qM23_c38;
      qP22_c39 <= qP22_c38;
      qM22_c39 <= qM22_c38;
      qP21_c39 <= qP21_c38;
      qM21_c39 <= qM21_c38;
      qP20_c39 <= qP20_c38;
      qM20_c39 <= qM20_c38;
      qP19_c39 <= qP19_c38;
      qM19_c39 <= qM19_c38;
      qP18_c39 <= qP18_c38;
      qM18_c39 <= qM18_c38;
      qP17_c39 <= qP17_c38;
      qM17_c39 <= qM17_c38;
      qP16_c39 <= qP16_c38;
      qM16_c39 <= qM16_c38;
      qP15_c39 <= qP15_c38;
      qM15_c39 <= qM15_c38;
      qP14_c39 <= qP14_c38;
      qM14_c39 <= qM14_c38;
      qP13_c39 <= qP13_c38;
      qM13_c39 <= qM13_c38;
      qP12_c39 <= qP12_c38;
      qM12_c39 <= qM12_c38;
      qP11_c39 <= qP11_c38;
      qM11_c39 <= qM11_c38;
    end
    if (ce_40) begin
      expR0_c40 <= expR0_c39;
      sR_c40 <= sR_c39;
      exnR0_c40 <= exnR0_c39;
      D_c40 <= D_c39;
      betaw10_c40 <= betaw10_c39;
      q10_c40 <= q10_c39;
      absq10D_c40 <= absq10D_c39;
      qP28_c40 <= qP28_c39;
      qM28_c40 <= qM28_c39;
      qP27_c40 <= qP27_c39;
      qM27_c40 <= qM27_c39;
      qP26_c40 <= qP26_c39;
      qM26_c40 <= qM26_c39;
      qP25_c40 <= qP25_c39;
      qM25_c40 <= qM25_c39;
      qP24_c40 <= qP24_c39;
      qM24_c40 <= qM24_c39;
      qP23_c40 <= qP23_c39;
      qM23_c40 <= qM23_c39;
      qP22_c40 <= qP22_c39;
      qM22_c40 <= qM22_c39;
      qP21_c40 <= qP21_c39;
      qM21_c40 <= qM21_c39;
      qP20_c40 <= qP20_c39;
      qM20_c40 <= qM20_c39;
      qP19_c40 <= qP19_c39;
      qM19_c40 <= qM19_c39;
      qP18_c40 <= qP18_c39;
      qM18_c40 <= qM18_c39;
      qP17_c40 <= qP17_c39;
      qM17_c40 <= qM17_c39;
      qP16_c40 <= qP16_c39;
      qM16_c40 <= qM16_c39;
      qP15_c40 <= qP15_c39;
      qM15_c40 <= qM15_c39;
      qP14_c40 <= qP14_c39;
      qM14_c40 <= qM14_c39;
      qP13_c40 <= qP13_c39;
      qM13_c40 <= qM13_c39;
      qP12_c40 <= qP12_c39;
      qM12_c40 <= qM12_c39;
      qP11_c40 <= qP11_c39;
      qM11_c40 <= qM11_c39;
      qP10_c40 <= qP10_c39;
      qM10_c40 <= qM10_c39;
    end
    if (ce_41) begin
      expR0_c41 <= expR0_c40;
      sR_c41 <= sR_c40;
      exnR0_c41 <= exnR0_c40;
      D_c41 <= D_c40;
      betaw9_c41 <= betaw9_c40;
      q9_copy24_c41 <= q9_copy24_c40;
      qP28_c41 <= qP28_c40;
      qM28_c41 <= qM28_c40;
      qP27_c41 <= qP27_c40;
      qM27_c41 <= qM27_c40;
      qP26_c41 <= qP26_c40;
      qM26_c41 <= qM26_c40;
      qP25_c41 <= qP25_c40;
      qM25_c41 <= qM25_c40;
      qP24_c41 <= qP24_c40;
      qM24_c41 <= qM24_c40;
      qP23_c41 <= qP23_c40;
      qM23_c41 <= qM23_c40;
      qP22_c41 <= qP22_c40;
      qM22_c41 <= qM22_c40;
      qP21_c41 <= qP21_c40;
      qM21_c41 <= qM21_c40;
      qP20_c41 <= qP20_c40;
      qM20_c41 <= qM20_c40;
      qP19_c41 <= qP19_c40;
      qM19_c41 <= qM19_c40;
      qP18_c41 <= qP18_c40;
      qM18_c41 <= qM18_c40;
      qP17_c41 <= qP17_c40;
      qM17_c41 <= qM17_c40;
      qP16_c41 <= qP16_c40;
      qM16_c41 <= qM16_c40;
      qP15_c41 <= qP15_c40;
      qM15_c41 <= qM15_c40;
      qP14_c41 <= qP14_c40;
      qM14_c41 <= qM14_c40;
      qP13_c41 <= qP13_c40;
      qM13_c41 <= qM13_c40;
      qP12_c41 <= qP12_c40;
      qM12_c41 <= qM12_c40;
      qP11_c41 <= qP11_c40;
      qM11_c41 <= qM11_c40;
      qP10_c41 <= qP10_c40;
      qM10_c41 <= qM10_c40;
    end
    if (ce_42) begin
      expR0_c42 <= expR0_c41;
      sR_c42 <= sR_c41;
      exnR0_c42 <= exnR0_c41;
      D_c42 <= D_c41;
      betaw9_c42 <= betaw9_c41;
      q9_c42 <= q9_c41;
      absq9D_c42 <= absq9D_c41;
      qP28_c42 <= qP28_c41;
      qM28_c42 <= qM28_c41;
      qP27_c42 <= qP27_c41;
      qM27_c42 <= qM27_c41;
      qP26_c42 <= qP26_c41;
      qM26_c42 <= qM26_c41;
      qP25_c42 <= qP25_c41;
      qM25_c42 <= qM25_c41;
      qP24_c42 <= qP24_c41;
      qM24_c42 <= qM24_c41;
      qP23_c42 <= qP23_c41;
      qM23_c42 <= qM23_c41;
      qP22_c42 <= qP22_c41;
      qM22_c42 <= qM22_c41;
      qP21_c42 <= qP21_c41;
      qM21_c42 <= qM21_c41;
      qP20_c42 <= qP20_c41;
      qM20_c42 <= qM20_c41;
      qP19_c42 <= qP19_c41;
      qM19_c42 <= qM19_c41;
      qP18_c42 <= qP18_c41;
      qM18_c42 <= qM18_c41;
      qP17_c42 <= qP17_c41;
      qM17_c42 <= qM17_c41;
      qP16_c42 <= qP16_c41;
      qM16_c42 <= qM16_c41;
      qP15_c42 <= qP15_c41;
      qM15_c42 <= qM15_c41;
      qP14_c42 <= qP14_c41;
      qM14_c42 <= qM14_c41;
      qP13_c42 <= qP13_c41;
      qM13_c42 <= qM13_c41;
      qP12_c42 <= qP12_c41;
      qM12_c42 <= qM12_c41;
      qP11_c42 <= qP11_c41;
      qM11_c42 <= qM11_c41;
      qP10_c42 <= qP10_c41;
      qM10_c42 <= qM10_c41;
      qP9_c42 <= qP9_c41;
      qM9_c42 <= qM9_c41;
    end
    if (ce_43) begin
      expR0_c43 <= expR0_c42;
      sR_c43 <= sR_c42;
      exnR0_c43 <= exnR0_c42;
      D_c43 <= D_c42;
      betaw8_c43 <= betaw8_c42;
      q8_copy25_c43 <= q8_copy25_c42;
      qP28_c43 <= qP28_c42;
      qM28_c43 <= qM28_c42;
      qP27_c43 <= qP27_c42;
      qM27_c43 <= qM27_c42;
      qP26_c43 <= qP26_c42;
      qM26_c43 <= qM26_c42;
      qP25_c43 <= qP25_c42;
      qM25_c43 <= qM25_c42;
      qP24_c43 <= qP24_c42;
      qM24_c43 <= qM24_c42;
      qP23_c43 <= qP23_c42;
      qM23_c43 <= qM23_c42;
      qP22_c43 <= qP22_c42;
      qM22_c43 <= qM22_c42;
      qP21_c43 <= qP21_c42;
      qM21_c43 <= qM21_c42;
      qP20_c43 <= qP20_c42;
      qM20_c43 <= qM20_c42;
      qP19_c43 <= qP19_c42;
      qM19_c43 <= qM19_c42;
      qP18_c43 <= qP18_c42;
      qM18_c43 <= qM18_c42;
      qP17_c43 <= qP17_c42;
      qM17_c43 <= qM17_c42;
      qP16_c43 <= qP16_c42;
      qM16_c43 <= qM16_c42;
      qP15_c43 <= qP15_c42;
      qM15_c43 <= qM15_c42;
      qP14_c43 <= qP14_c42;
      qM14_c43 <= qM14_c42;
      qP13_c43 <= qP13_c42;
      qM13_c43 <= qM13_c42;
      qP12_c43 <= qP12_c42;
      qM12_c43 <= qM12_c42;
      qP11_c43 <= qP11_c42;
      qM11_c43 <= qM11_c42;
      qP10_c43 <= qP10_c42;
      qM10_c43 <= qM10_c42;
      qP9_c43 <= qP9_c42;
      qM9_c43 <= qM9_c42;
    end
    if (ce_44) begin
      expR0_c44 <= expR0_c43;
      sR_c44 <= sR_c43;
      exnR0_c44 <= exnR0_c43;
      D_c44 <= D_c43;
      betaw8_c44 <= betaw8_c43;
      q8_c44 <= q8_c43;
      absq8D_c44 <= absq8D_c43;
      qP28_c44 <= qP28_c43;
      qM28_c44 <= qM28_c43;
      qP27_c44 <= qP27_c43;
      qM27_c44 <= qM27_c43;
      qP26_c44 <= qP26_c43;
      qM26_c44 <= qM26_c43;
      qP25_c44 <= qP25_c43;
      qM25_c44 <= qM25_c43;
      qP24_c44 <= qP24_c43;
      qM24_c44 <= qM24_c43;
      qP23_c44 <= qP23_c43;
      qM23_c44 <= qM23_c43;
      qP22_c44 <= qP22_c43;
      qM22_c44 <= qM22_c43;
      qP21_c44 <= qP21_c43;
      qM21_c44 <= qM21_c43;
      qP20_c44 <= qP20_c43;
      qM20_c44 <= qM20_c43;
      qP19_c44 <= qP19_c43;
      qM19_c44 <= qM19_c43;
      qP18_c44 <= qP18_c43;
      qM18_c44 <= qM18_c43;
      qP17_c44 <= qP17_c43;
      qM17_c44 <= qM17_c43;
      qP16_c44 <= qP16_c43;
      qM16_c44 <= qM16_c43;
      qP15_c44 <= qP15_c43;
      qM15_c44 <= qM15_c43;
      qP14_c44 <= qP14_c43;
      qM14_c44 <= qM14_c43;
      qP13_c44 <= qP13_c43;
      qM13_c44 <= qM13_c43;
      qP12_c44 <= qP12_c43;
      qM12_c44 <= qM12_c43;
      qP11_c44 <= qP11_c43;
      qM11_c44 <= qM11_c43;
      qP10_c44 <= qP10_c43;
      qM10_c44 <= qM10_c43;
      qP9_c44 <= qP9_c43;
      qM9_c44 <= qM9_c43;
      qP8_c44 <= qP8_c43;
      qM8_c44 <= qM8_c43;
    end
    if (ce_45) begin
      expR0_c45 <= expR0_c44;
      sR_c45 <= sR_c44;
      exnR0_c45 <= exnR0_c44;
      D_c45 <= D_c44;
      betaw8_c45 <= betaw8_c44;
      q8_c45 <= q8_c44;
      absq8D_c45 <= absq8D_c44;
      qP28_c45 <= qP28_c44;
      qM28_c45 <= qM28_c44;
      qP27_c45 <= qP27_c44;
      qM27_c45 <= qM27_c44;
      qP26_c45 <= qP26_c44;
      qM26_c45 <= qM26_c44;
      qP25_c45 <= qP25_c44;
      qM25_c45 <= qM25_c44;
      qP24_c45 <= qP24_c44;
      qM24_c45 <= qM24_c44;
      qP23_c45 <= qP23_c44;
      qM23_c45 <= qM23_c44;
      qP22_c45 <= qP22_c44;
      qM22_c45 <= qM22_c44;
      qP21_c45 <= qP21_c44;
      qM21_c45 <= qM21_c44;
      qP20_c45 <= qP20_c44;
      qM20_c45 <= qM20_c44;
      qP19_c45 <= qP19_c44;
      qM19_c45 <= qM19_c44;
      qP18_c45 <= qP18_c44;
      qM18_c45 <= qM18_c44;
      qP17_c45 <= qP17_c44;
      qM17_c45 <= qM17_c44;
      qP16_c45 <= qP16_c44;
      qM16_c45 <= qM16_c44;
      qP15_c45 <= qP15_c44;
      qM15_c45 <= qM15_c44;
      qP14_c45 <= qP14_c44;
      qM14_c45 <= qM14_c44;
      qP13_c45 <= qP13_c44;
      qM13_c45 <= qM13_c44;
      qP12_c45 <= qP12_c44;
      qM12_c45 <= qM12_c44;
      qP11_c45 <= qP11_c44;
      qM11_c45 <= qM11_c44;
      qP10_c45 <= qP10_c44;
      qM10_c45 <= qM10_c44;
      qP9_c45 <= qP9_c44;
      qM9_c45 <= qM9_c44;
      qP8_c45 <= qP8_c44;
      qM8_c45 <= qM8_c44;
    end
    if (ce_46) begin
      expR0_c46 <= expR0_c45;
      sR_c46 <= sR_c45;
      exnR0_c46 <= exnR0_c45;
      D_c46 <= D_c45;
      betaw7_c46 <= betaw7_c45;
      q7_c46 <= q7_c45;
      absq7D_c46 <= absq7D_c45;
      qP28_c46 <= qP28_c45;
      qM28_c46 <= qM28_c45;
      qP27_c46 <= qP27_c45;
      qM27_c46 <= qM27_c45;
      qP26_c46 <= qP26_c45;
      qM26_c46 <= qM26_c45;
      qP25_c46 <= qP25_c45;
      qM25_c46 <= qM25_c45;
      qP24_c46 <= qP24_c45;
      qM24_c46 <= qM24_c45;
      qP23_c46 <= qP23_c45;
      qM23_c46 <= qM23_c45;
      qP22_c46 <= qP22_c45;
      qM22_c46 <= qM22_c45;
      qP21_c46 <= qP21_c45;
      qM21_c46 <= qM21_c45;
      qP20_c46 <= qP20_c45;
      qM20_c46 <= qM20_c45;
      qP19_c46 <= qP19_c45;
      qM19_c46 <= qM19_c45;
      qP18_c46 <= qP18_c45;
      qM18_c46 <= qM18_c45;
      qP17_c46 <= qP17_c45;
      qM17_c46 <= qM17_c45;
      qP16_c46 <= qP16_c45;
      qM16_c46 <= qM16_c45;
      qP15_c46 <= qP15_c45;
      qM15_c46 <= qM15_c45;
      qP14_c46 <= qP14_c45;
      qM14_c46 <= qM14_c45;
      qP13_c46 <= qP13_c45;
      qM13_c46 <= qM13_c45;
      qP12_c46 <= qP12_c45;
      qM12_c46 <= qM12_c45;
      qP11_c46 <= qP11_c45;
      qM11_c46 <= qM11_c45;
      qP10_c46 <= qP10_c45;
      qM10_c46 <= qM10_c45;
      qP9_c46 <= qP9_c45;
      qM9_c46 <= qM9_c45;
      qP8_c46 <= qP8_c45;
      qM8_c46 <= qM8_c45;
      qP7_c46 <= qP7_c45;
      qM7_c46 <= qM7_c45;
    end
    if (ce_47) begin
      expR0_c47 <= expR0_c46;
      sR_c47 <= sR_c46;
      exnR0_c47 <= exnR0_c46;
      D_c47 <= D_c46;
      betaw7_c47 <= betaw7_c46;
      q7_c47 <= q7_c46;
      absq7D_c47 <= absq7D_c46;
      qP28_c47 <= qP28_c46;
      qM28_c47 <= qM28_c46;
      qP27_c47 <= qP27_c46;
      qM27_c47 <= qM27_c46;
      qP26_c47 <= qP26_c46;
      qM26_c47 <= qM26_c46;
      qP25_c47 <= qP25_c46;
      qM25_c47 <= qM25_c46;
      qP24_c47 <= qP24_c46;
      qM24_c47 <= qM24_c46;
      qP23_c47 <= qP23_c46;
      qM23_c47 <= qM23_c46;
      qP22_c47 <= qP22_c46;
      qM22_c47 <= qM22_c46;
      qP21_c47 <= qP21_c46;
      qM21_c47 <= qM21_c46;
      qP20_c47 <= qP20_c46;
      qM20_c47 <= qM20_c46;
      qP19_c47 <= qP19_c46;
      qM19_c47 <= qM19_c46;
      qP18_c47 <= qP18_c46;
      qM18_c47 <= qM18_c46;
      qP17_c47 <= qP17_c46;
      qM17_c47 <= qM17_c46;
      qP16_c47 <= qP16_c46;
      qM16_c47 <= qM16_c46;
      qP15_c47 <= qP15_c46;
      qM15_c47 <= qM15_c46;
      qP14_c47 <= qP14_c46;
      qM14_c47 <= qM14_c46;
      qP13_c47 <= qP13_c46;
      qM13_c47 <= qM13_c46;
      qP12_c47 <= qP12_c46;
      qM12_c47 <= qM12_c46;
      qP11_c47 <= qP11_c46;
      qM11_c47 <= qM11_c46;
      qP10_c47 <= qP10_c46;
      qM10_c47 <= qM10_c46;
      qP9_c47 <= qP9_c46;
      qM9_c47 <= qM9_c46;
      qP8_c47 <= qP8_c46;
      qM8_c47 <= qM8_c46;
      qP7_c47 <= qP7_c46;
      qM7_c47 <= qM7_c46;
    end
    if (ce_48) begin
      expR0_c48 <= expR0_c47;
      sR_c48 <= sR_c47;
      exnR0_c48 <= exnR0_c47;
      D_c48 <= D_c47;
      betaw6_c48 <= betaw6_c47;
      q6_c48 <= q6_c47;
      absq6D_c48 <= absq6D_c47;
      qP28_c48 <= qP28_c47;
      qM28_c48 <= qM28_c47;
      qP27_c48 <= qP27_c47;
      qM27_c48 <= qM27_c47;
      qP26_c48 <= qP26_c47;
      qM26_c48 <= qM26_c47;
      qP25_c48 <= qP25_c47;
      qM25_c48 <= qM25_c47;
      qP24_c48 <= qP24_c47;
      qM24_c48 <= qM24_c47;
      qP23_c48 <= qP23_c47;
      qM23_c48 <= qM23_c47;
      qP22_c48 <= qP22_c47;
      qM22_c48 <= qM22_c47;
      qP21_c48 <= qP21_c47;
      qM21_c48 <= qM21_c47;
      qP20_c48 <= qP20_c47;
      qM20_c48 <= qM20_c47;
      qP19_c48 <= qP19_c47;
      qM19_c48 <= qM19_c47;
      qP18_c48 <= qP18_c47;
      qM18_c48 <= qM18_c47;
      qP17_c48 <= qP17_c47;
      qM17_c48 <= qM17_c47;
      qP16_c48 <= qP16_c47;
      qM16_c48 <= qM16_c47;
      qP15_c48 <= qP15_c47;
      qM15_c48 <= qM15_c47;
      qP14_c48 <= qP14_c47;
      qM14_c48 <= qM14_c47;
      qP13_c48 <= qP13_c47;
      qM13_c48 <= qM13_c47;
      qP12_c48 <= qP12_c47;
      qM12_c48 <= qM12_c47;
      qP11_c48 <= qP11_c47;
      qM11_c48 <= qM11_c47;
      qP10_c48 <= qP10_c47;
      qM10_c48 <= qM10_c47;
      qP9_c48 <= qP9_c47;
      qM9_c48 <= qM9_c47;
      qP8_c48 <= qP8_c47;
      qM8_c48 <= qM8_c47;
      qP7_c48 <= qP7_c47;
      qM7_c48 <= qM7_c47;
      qP6_c48 <= qP6_c47;
      qM6_c48 <= qM6_c47;
    end
    if (ce_49) begin
      expR0_c49 <= expR0_c48;
      sR_c49 <= sR_c48;
      exnR0_c49 <= exnR0_c48;
      D_c49 <= D_c48;
      betaw6_c49 <= betaw6_c48;
      q6_c49 <= q6_c48;
      absq6D_c49 <= absq6D_c48;
      qP28_c49 <= qP28_c48;
      qM28_c49 <= qM28_c48;
      qP27_c49 <= qP27_c48;
      qM27_c49 <= qM27_c48;
      qP26_c49 <= qP26_c48;
      qM26_c49 <= qM26_c48;
      qP25_c49 <= qP25_c48;
      qM25_c49 <= qM25_c48;
      qP24_c49 <= qP24_c48;
      qM24_c49 <= qM24_c48;
      qP23_c49 <= qP23_c48;
      qM23_c49 <= qM23_c48;
      qP22_c49 <= qP22_c48;
      qM22_c49 <= qM22_c48;
      qP21_c49 <= qP21_c48;
      qM21_c49 <= qM21_c48;
      qP20_c49 <= qP20_c48;
      qM20_c49 <= qM20_c48;
      qP19_c49 <= qP19_c48;
      qM19_c49 <= qM19_c48;
      qP18_c49 <= qP18_c48;
      qM18_c49 <= qM18_c48;
      qP17_c49 <= qP17_c48;
      qM17_c49 <= qM17_c48;
      qP16_c49 <= qP16_c48;
      qM16_c49 <= qM16_c48;
      qP15_c49 <= qP15_c48;
      qM15_c49 <= qM15_c48;
      qP14_c49 <= qP14_c48;
      qM14_c49 <= qM14_c48;
      qP13_c49 <= qP13_c48;
      qM13_c49 <= qM13_c48;
      qP12_c49 <= qP12_c48;
      qM12_c49 <= qM12_c48;
      qP11_c49 <= qP11_c48;
      qM11_c49 <= qM11_c48;
      qP10_c49 <= qP10_c48;
      qM10_c49 <= qM10_c48;
      qP9_c49 <= qP9_c48;
      qM9_c49 <= qM9_c48;
      qP8_c49 <= qP8_c48;
      qM8_c49 <= qM8_c48;
      qP7_c49 <= qP7_c48;
      qM7_c49 <= qM7_c48;
      qP6_c49 <= qP6_c48;
      qM6_c49 <= qM6_c48;
    end
    if (ce_50) begin
      expR0_c50 <= expR0_c49;
      sR_c50 <= sR_c49;
      exnR0_c50 <= exnR0_c49;
      D_c50 <= D_c49;
      betaw5_c50 <= betaw5_c49;
      q5_c50 <= q5_c49;
      absq5D_c50 <= absq5D_c49;
      qP28_c50 <= qP28_c49;
      qM28_c50 <= qM28_c49;
      qP27_c50 <= qP27_c49;
      qM27_c50 <= qM27_c49;
      qP26_c50 <= qP26_c49;
      qM26_c50 <= qM26_c49;
      qP25_c50 <= qP25_c49;
      qM25_c50 <= qM25_c49;
      qP24_c50 <= qP24_c49;
      qM24_c50 <= qM24_c49;
      qP23_c50 <= qP23_c49;
      qM23_c50 <= qM23_c49;
      qP22_c50 <= qP22_c49;
      qM22_c50 <= qM22_c49;
      qP21_c50 <= qP21_c49;
      qM21_c50 <= qM21_c49;
      qP20_c50 <= qP20_c49;
      qM20_c50 <= qM20_c49;
      qP19_c50 <= qP19_c49;
      qM19_c50 <= qM19_c49;
      qP18_c50 <= qP18_c49;
      qM18_c50 <= qM18_c49;
      qP17_c50 <= qP17_c49;
      qM17_c50 <= qM17_c49;
      qP16_c50 <= qP16_c49;
      qM16_c50 <= qM16_c49;
      qP15_c50 <= qP15_c49;
      qM15_c50 <= qM15_c49;
      qP14_c50 <= qP14_c49;
      qM14_c50 <= qM14_c49;
      qP13_c50 <= qP13_c49;
      qM13_c50 <= qM13_c49;
      qP12_c50 <= qP12_c49;
      qM12_c50 <= qM12_c49;
      qP11_c50 <= qP11_c49;
      qM11_c50 <= qM11_c49;
      qP10_c50 <= qP10_c49;
      qM10_c50 <= qM10_c49;
      qP9_c50 <= qP9_c49;
      qM9_c50 <= qM9_c49;
      qP8_c50 <= qP8_c49;
      qM8_c50 <= qM8_c49;
      qP7_c50 <= qP7_c49;
      qM7_c50 <= qM7_c49;
      qP6_c50 <= qP6_c49;
      qM6_c50 <= qM6_c49;
      qP5_c50 <= qP5_c49;
      qM5_c50 <= qM5_c49;
    end
    if (ce_51) begin
      expR0_c51 <= expR0_c50;
      sR_c51 <= sR_c50;
      exnR0_c51 <= exnR0_c50;
      D_c51 <= D_c50;
      betaw5_c51 <= betaw5_c50;
      q5_c51 <= q5_c50;
      absq5D_c51 <= absq5D_c50;
      qP28_c51 <= qP28_c50;
      qM28_c51 <= qM28_c50;
      qP27_c51 <= qP27_c50;
      qM27_c51 <= qM27_c50;
      qP26_c51 <= qP26_c50;
      qM26_c51 <= qM26_c50;
      qP25_c51 <= qP25_c50;
      qM25_c51 <= qM25_c50;
      qP24_c51 <= qP24_c50;
      qM24_c51 <= qM24_c50;
      qP23_c51 <= qP23_c50;
      qM23_c51 <= qM23_c50;
      qP22_c51 <= qP22_c50;
      qM22_c51 <= qM22_c50;
      qP21_c51 <= qP21_c50;
      qM21_c51 <= qM21_c50;
      qP20_c51 <= qP20_c50;
      qM20_c51 <= qM20_c50;
      qP19_c51 <= qP19_c50;
      qM19_c51 <= qM19_c50;
      qP18_c51 <= qP18_c50;
      qM18_c51 <= qM18_c50;
      qP17_c51 <= qP17_c50;
      qM17_c51 <= qM17_c50;
      qP16_c51 <= qP16_c50;
      qM16_c51 <= qM16_c50;
      qP15_c51 <= qP15_c50;
      qM15_c51 <= qM15_c50;
      qP14_c51 <= qP14_c50;
      qM14_c51 <= qM14_c50;
      qP13_c51 <= qP13_c50;
      qM13_c51 <= qM13_c50;
      qP12_c51 <= qP12_c50;
      qM12_c51 <= qM12_c50;
      qP11_c51 <= qP11_c50;
      qM11_c51 <= qM11_c50;
      qP10_c51 <= qP10_c50;
      qM10_c51 <= qM10_c50;
      qP9_c51 <= qP9_c50;
      qM9_c51 <= qM9_c50;
      qP8_c51 <= qP8_c50;
      qM8_c51 <= qM8_c50;
      qP7_c51 <= qP7_c50;
      qM7_c51 <= qM7_c50;
      qP6_c51 <= qP6_c50;
      qM6_c51 <= qM6_c50;
      qP5_c51 <= qP5_c50;
      qM5_c51 <= qM5_c50;
    end
    if (ce_52) begin
      expR0_c52 <= expR0_c51;
      sR_c52 <= sR_c51;
      exnR0_c52 <= exnR0_c51;
      D_c52 <= D_c51;
      betaw4_c52 <= betaw4_c51;
      q4_copy29_c52 <= q4_copy29_c51;
      qP28_c52 <= qP28_c51;
      qM28_c52 <= qM28_c51;
      qP27_c52 <= qP27_c51;
      qM27_c52 <= qM27_c51;
      qP26_c52 <= qP26_c51;
      qM26_c52 <= qM26_c51;
      qP25_c52 <= qP25_c51;
      qM25_c52 <= qM25_c51;
      qP24_c52 <= qP24_c51;
      qM24_c52 <= qM24_c51;
      qP23_c52 <= qP23_c51;
      qM23_c52 <= qM23_c51;
      qP22_c52 <= qP22_c51;
      qM22_c52 <= qM22_c51;
      qP21_c52 <= qP21_c51;
      qM21_c52 <= qM21_c51;
      qP20_c52 <= qP20_c51;
      qM20_c52 <= qM20_c51;
      qP19_c52 <= qP19_c51;
      qM19_c52 <= qM19_c51;
      qP18_c52 <= qP18_c51;
      qM18_c52 <= qM18_c51;
      qP17_c52 <= qP17_c51;
      qM17_c52 <= qM17_c51;
      qP16_c52 <= qP16_c51;
      qM16_c52 <= qM16_c51;
      qP15_c52 <= qP15_c51;
      qM15_c52 <= qM15_c51;
      qP14_c52 <= qP14_c51;
      qM14_c52 <= qM14_c51;
      qP13_c52 <= qP13_c51;
      qM13_c52 <= qM13_c51;
      qP12_c52 <= qP12_c51;
      qM12_c52 <= qM12_c51;
      qP11_c52 <= qP11_c51;
      qM11_c52 <= qM11_c51;
      qP10_c52 <= qP10_c51;
      qM10_c52 <= qM10_c51;
      qP9_c52 <= qP9_c51;
      qM9_c52 <= qM9_c51;
      qP8_c52 <= qP8_c51;
      qM8_c52 <= qM8_c51;
      qP7_c52 <= qP7_c51;
      qM7_c52 <= qM7_c51;
      qP6_c52 <= qP6_c51;
      qM6_c52 <= qM6_c51;
      qP5_c52 <= qP5_c51;
      qM5_c52 <= qM5_c51;
    end
    if (ce_53) begin
      expR0_c53 <= expR0_c52;
      sR_c53 <= sR_c52;
      exnR0_c53 <= exnR0_c52;
      D_c53 <= D_c52;
      betaw4_c53 <= betaw4_c52;
      q4_c53 <= q4_c52;
      absq4D_c53 <= absq4D_c52;
      qP28_c53 <= qP28_c52;
      qM28_c53 <= qM28_c52;
      qP27_c53 <= qP27_c52;
      qM27_c53 <= qM27_c52;
      qP26_c53 <= qP26_c52;
      qM26_c53 <= qM26_c52;
      qP25_c53 <= qP25_c52;
      qM25_c53 <= qM25_c52;
      qP24_c53 <= qP24_c52;
      qM24_c53 <= qM24_c52;
      qP23_c53 <= qP23_c52;
      qM23_c53 <= qM23_c52;
      qP22_c53 <= qP22_c52;
      qM22_c53 <= qM22_c52;
      qP21_c53 <= qP21_c52;
      qM21_c53 <= qM21_c52;
      qP20_c53 <= qP20_c52;
      qM20_c53 <= qM20_c52;
      qP19_c53 <= qP19_c52;
      qM19_c53 <= qM19_c52;
      qP18_c53 <= qP18_c52;
      qM18_c53 <= qM18_c52;
      qP17_c53 <= qP17_c52;
      qM17_c53 <= qM17_c52;
      qP16_c53 <= qP16_c52;
      qM16_c53 <= qM16_c52;
      qP15_c53 <= qP15_c52;
      qM15_c53 <= qM15_c52;
      qP14_c53 <= qP14_c52;
      qM14_c53 <= qM14_c52;
      qP13_c53 <= qP13_c52;
      qM13_c53 <= qM13_c52;
      qP12_c53 <= qP12_c52;
      qM12_c53 <= qM12_c52;
      qP11_c53 <= qP11_c52;
      qM11_c53 <= qM11_c52;
      qP10_c53 <= qP10_c52;
      qM10_c53 <= qM10_c52;
      qP9_c53 <= qP9_c52;
      qM9_c53 <= qM9_c52;
      qP8_c53 <= qP8_c52;
      qM8_c53 <= qM8_c52;
      qP7_c53 <= qP7_c52;
      qM7_c53 <= qM7_c52;
      qP6_c53 <= qP6_c52;
      qM6_c53 <= qM6_c52;
      qP5_c53 <= qP5_c52;
      qM5_c53 <= qM5_c52;
      qP4_c53 <= qP4_c52;
      qM4_c53 <= qM4_c52;
    end
    if (ce_54) begin
      expR0_c54 <= expR0_c53;
      sR_c54 <= sR_c53;
      exnR0_c54 <= exnR0_c53;
      D_c54 <= D_c53;
      betaw3_c54 <= betaw3_c53;
      q3_copy30_c54 <= q3_copy30_c53;
      qP28_c54 <= qP28_c53;
      qM28_c54 <= qM28_c53;
      qP27_c54 <= qP27_c53;
      qM27_c54 <= qM27_c53;
      qP26_c54 <= qP26_c53;
      qM26_c54 <= qM26_c53;
      qP25_c54 <= qP25_c53;
      qM25_c54 <= qM25_c53;
      qP24_c54 <= qP24_c53;
      qM24_c54 <= qM24_c53;
      qP23_c54 <= qP23_c53;
      qM23_c54 <= qM23_c53;
      qP22_c54 <= qP22_c53;
      qM22_c54 <= qM22_c53;
      qP21_c54 <= qP21_c53;
      qM21_c54 <= qM21_c53;
      qP20_c54 <= qP20_c53;
      qM20_c54 <= qM20_c53;
      qP19_c54 <= qP19_c53;
      qM19_c54 <= qM19_c53;
      qP18_c54 <= qP18_c53;
      qM18_c54 <= qM18_c53;
      qP17_c54 <= qP17_c53;
      qM17_c54 <= qM17_c53;
      qP16_c54 <= qP16_c53;
      qM16_c54 <= qM16_c53;
      qP15_c54 <= qP15_c53;
      qM15_c54 <= qM15_c53;
      qP14_c54 <= qP14_c53;
      qM14_c54 <= qM14_c53;
      qP13_c54 <= qP13_c53;
      qM13_c54 <= qM13_c53;
      qP12_c54 <= qP12_c53;
      qM12_c54 <= qM12_c53;
      qP11_c54 <= qP11_c53;
      qM11_c54 <= qM11_c53;
      qP10_c54 <= qP10_c53;
      qM10_c54 <= qM10_c53;
      qP9_c54 <= qP9_c53;
      qM9_c54 <= qM9_c53;
      qP8_c54 <= qP8_c53;
      qM8_c54 <= qM8_c53;
      qP7_c54 <= qP7_c53;
      qM7_c54 <= qM7_c53;
      qP6_c54 <= qP6_c53;
      qM6_c54 <= qM6_c53;
      qP5_c54 <= qP5_c53;
      qM5_c54 <= qM5_c53;
      qP4_c54 <= qP4_c53;
      qM4_c54 <= qM4_c53;
    end
    if (ce_55) begin
      expR0_c55 <= expR0_c54;
      sR_c55 <= sR_c54;
      exnR0_c55 <= exnR0_c54;
      D_c55 <= D_c54;
      betaw3_c55 <= betaw3_c54;
      q3_c55 <= q3_c54;
      absq3D_c55 <= absq3D_c54;
      qP28_c55 <= qP28_c54;
      qM28_c55 <= qM28_c54;
      qP27_c55 <= qP27_c54;
      qM27_c55 <= qM27_c54;
      qP26_c55 <= qP26_c54;
      qM26_c55 <= qM26_c54;
      qP25_c55 <= qP25_c54;
      qM25_c55 <= qM25_c54;
      qP24_c55 <= qP24_c54;
      qM24_c55 <= qM24_c54;
      qP23_c55 <= qP23_c54;
      qM23_c55 <= qM23_c54;
      qP22_c55 <= qP22_c54;
      qM22_c55 <= qM22_c54;
      qP21_c55 <= qP21_c54;
      qM21_c55 <= qM21_c54;
      qP20_c55 <= qP20_c54;
      qM20_c55 <= qM20_c54;
      qP19_c55 <= qP19_c54;
      qM19_c55 <= qM19_c54;
      qP18_c55 <= qP18_c54;
      qM18_c55 <= qM18_c54;
      qP17_c55 <= qP17_c54;
      qM17_c55 <= qM17_c54;
      qP16_c55 <= qP16_c54;
      qM16_c55 <= qM16_c54;
      qP15_c55 <= qP15_c54;
      qM15_c55 <= qM15_c54;
      qP14_c55 <= qP14_c54;
      qM14_c55 <= qM14_c54;
      qP13_c55 <= qP13_c54;
      qM13_c55 <= qM13_c54;
      qP12_c55 <= qP12_c54;
      qM12_c55 <= qM12_c54;
      qP11_c55 <= qP11_c54;
      qM11_c55 <= qM11_c54;
      qP10_c55 <= qP10_c54;
      qM10_c55 <= qM10_c54;
      qP9_c55 <= qP9_c54;
      qM9_c55 <= qM9_c54;
      qP8_c55 <= qP8_c54;
      qM8_c55 <= qM8_c54;
      qP7_c55 <= qP7_c54;
      qM7_c55 <= qM7_c54;
      qP6_c55 <= qP6_c54;
      qM6_c55 <= qM6_c54;
      qP5_c55 <= qP5_c54;
      qM5_c55 <= qM5_c54;
      qP4_c55 <= qP4_c54;
      qM4_c55 <= qM4_c54;
      qP3_c55 <= qP3_c54;
      qM3_c55 <= qM3_c54;
    end
    if (ce_56) begin
      expR0_c56 <= expR0_c55;
      sR_c56 <= sR_c55;
      exnR0_c56 <= exnR0_c55;
      D_c56 <= D_c55;
      betaw2_c56 <= betaw2_c55;
      q2_copy31_c56 <= q2_copy31_c55;
      qP28_c56 <= qP28_c55;
      qM28_c56 <= qM28_c55;
      qP27_c56 <= qP27_c55;
      qM27_c56 <= qM27_c55;
      qP26_c56 <= qP26_c55;
      qM26_c56 <= qM26_c55;
      qP25_c56 <= qP25_c55;
      qM25_c56 <= qM25_c55;
      qP24_c56 <= qP24_c55;
      qM24_c56 <= qM24_c55;
      qP23_c56 <= qP23_c55;
      qM23_c56 <= qM23_c55;
      qP22_c56 <= qP22_c55;
      qM22_c56 <= qM22_c55;
      qP21_c56 <= qP21_c55;
      qM21_c56 <= qM21_c55;
      qP20_c56 <= qP20_c55;
      qM20_c56 <= qM20_c55;
      qP19_c56 <= qP19_c55;
      qM19_c56 <= qM19_c55;
      qP18_c56 <= qP18_c55;
      qM18_c56 <= qM18_c55;
      qP17_c56 <= qP17_c55;
      qM17_c56 <= qM17_c55;
      qP16_c56 <= qP16_c55;
      qM16_c56 <= qM16_c55;
      qP15_c56 <= qP15_c55;
      qM15_c56 <= qM15_c55;
      qP14_c56 <= qP14_c55;
      qM14_c56 <= qM14_c55;
      qP13_c56 <= qP13_c55;
      qM13_c56 <= qM13_c55;
      qP12_c56 <= qP12_c55;
      qM12_c56 <= qM12_c55;
      qP11_c56 <= qP11_c55;
      qM11_c56 <= qM11_c55;
      qP10_c56 <= qP10_c55;
      qM10_c56 <= qM10_c55;
      qP9_c56 <= qP9_c55;
      qM9_c56 <= qM9_c55;
      qP8_c56 <= qP8_c55;
      qM8_c56 <= qM8_c55;
      qP7_c56 <= qP7_c55;
      qM7_c56 <= qM7_c55;
      qP6_c56 <= qP6_c55;
      qM6_c56 <= qM6_c55;
      qP5_c56 <= qP5_c55;
      qM5_c56 <= qM5_c55;
      qP4_c56 <= qP4_c55;
      qM4_c56 <= qM4_c55;
      qP3_c56 <= qP3_c55;
      qM3_c56 <= qM3_c55;
    end
    if (ce_57) begin
      expR0_c57 <= expR0_c56;
      sR_c57 <= sR_c56;
      exnR0_c57 <= exnR0_c56;
      D_c57 <= D_c56;
      betaw2_c57 <= betaw2_c56;
      q2_c57 <= q2_c56;
      absq2D_c57 <= absq2D_c56;
      qP28_c57 <= qP28_c56;
      qM28_c57 <= qM28_c56;
      qP27_c57 <= qP27_c56;
      qM27_c57 <= qM27_c56;
      qP26_c57 <= qP26_c56;
      qM26_c57 <= qM26_c56;
      qP25_c57 <= qP25_c56;
      qM25_c57 <= qM25_c56;
      qP24_c57 <= qP24_c56;
      qM24_c57 <= qM24_c56;
      qP23_c57 <= qP23_c56;
      qM23_c57 <= qM23_c56;
      qP22_c57 <= qP22_c56;
      qM22_c57 <= qM22_c56;
      qP21_c57 <= qP21_c56;
      qM21_c57 <= qM21_c56;
      qP20_c57 <= qP20_c56;
      qM20_c57 <= qM20_c56;
      qP19_c57 <= qP19_c56;
      qM19_c57 <= qM19_c56;
      qP18_c57 <= qP18_c56;
      qM18_c57 <= qM18_c56;
      qP17_c57 <= qP17_c56;
      qM17_c57 <= qM17_c56;
      qP16_c57 <= qP16_c56;
      qM16_c57 <= qM16_c56;
      qP15_c57 <= qP15_c56;
      qM15_c57 <= qM15_c56;
      qP14_c57 <= qP14_c56;
      qM14_c57 <= qM14_c56;
      qP13_c57 <= qP13_c56;
      qM13_c57 <= qM13_c56;
      qP12_c57 <= qP12_c56;
      qM12_c57 <= qM12_c56;
      qP11_c57 <= qP11_c56;
      qM11_c57 <= qM11_c56;
      qP10_c57 <= qP10_c56;
      qM10_c57 <= qM10_c56;
      qP9_c57 <= qP9_c56;
      qM9_c57 <= qM9_c56;
      qP8_c57 <= qP8_c56;
      qM8_c57 <= qM8_c56;
      qP7_c57 <= qP7_c56;
      qM7_c57 <= qM7_c56;
      qP6_c57 <= qP6_c56;
      qM6_c57 <= qM6_c56;
      qP5_c57 <= qP5_c56;
      qM5_c57 <= qM5_c56;
      qP4_c57 <= qP4_c56;
      qM4_c57 <= qM4_c56;
      qP3_c57 <= qP3_c56;
      qM3_c57 <= qM3_c56;
      qP2_c57 <= qP2_c56;
      qM2_c57 <= qM2_c56;
    end
    if (ce_58) begin
      expR0_c58 <= expR0_c57;
      sR_c58 <= sR_c57;
      exnR0_c58 <= exnR0_c57;
      D_c58 <= D_c57;
      betaw2_c58 <= betaw2_c57;
      q2_c58 <= q2_c57;
      absq2D_c58 <= absq2D_c57;
      qP28_c58 <= qP28_c57;
      qM28_c58 <= qM28_c57;
      qP27_c58 <= qP27_c57;
      qM27_c58 <= qM27_c57;
      qP26_c58 <= qP26_c57;
      qM26_c58 <= qM26_c57;
      qP25_c58 <= qP25_c57;
      qM25_c58 <= qM25_c57;
      qP24_c58 <= qP24_c57;
      qM24_c58 <= qM24_c57;
      qP23_c58 <= qP23_c57;
      qM23_c58 <= qM23_c57;
      qP22_c58 <= qP22_c57;
      qM22_c58 <= qM22_c57;
      qP21_c58 <= qP21_c57;
      qM21_c58 <= qM21_c57;
      qP20_c58 <= qP20_c57;
      qM20_c58 <= qM20_c57;
      qP19_c58 <= qP19_c57;
      qM19_c58 <= qM19_c57;
      qP18_c58 <= qP18_c57;
      qM18_c58 <= qM18_c57;
      qP17_c58 <= qP17_c57;
      qM17_c58 <= qM17_c57;
      qP16_c58 <= qP16_c57;
      qM16_c58 <= qM16_c57;
      qP15_c58 <= qP15_c57;
      qM15_c58 <= qM15_c57;
      qP14_c58 <= qP14_c57;
      qM14_c58 <= qM14_c57;
      qP13_c58 <= qP13_c57;
      qM13_c58 <= qM13_c57;
      qP12_c58 <= qP12_c57;
      qM12_c58 <= qM12_c57;
      qP11_c58 <= qP11_c57;
      qM11_c58 <= qM11_c57;
      qP10_c58 <= qP10_c57;
      qM10_c58 <= qM10_c57;
      qP9_c58 <= qP9_c57;
      qM9_c58 <= qM9_c57;
      qP8_c58 <= qP8_c57;
      qM8_c58 <= qM8_c57;
      qP7_c58 <= qP7_c57;
      qM7_c58 <= qM7_c57;
      qP6_c58 <= qP6_c57;
      qM6_c58 <= qM6_c57;
      qP5_c58 <= qP5_c57;
      qM5_c58 <= qM5_c57;
      qP4_c58 <= qP4_c57;
      qM4_c58 <= qM4_c57;
      qP3_c58 <= qP3_c57;
      qM3_c58 <= qM3_c57;
      qP2_c58 <= qP2_c57;
      qM2_c58 <= qM2_c57;
    end
    if (ce_59) begin
      expR0_c59 <= expR0_c58;
      sR_c59 <= sR_c58;
      exnR0_c59 <= exnR0_c58;
      betaw1_c59 <= betaw1_c58;
      q1_c59 <= q1_c58;
      absq1D_c59 <= absq1D_c58;
      qM28_c59 <= qM28_c58;
      qM27_c59 <= qM27_c58;
      qM26_c59 <= qM26_c58;
      qM25_c59 <= qM25_c58;
      qM24_c59 <= qM24_c58;
      qM23_c59 <= qM23_c58;
      qM22_c59 <= qM22_c58;
      qM21_c59 <= qM21_c58;
      qM20_c59 <= qM20_c58;
      qM19_c59 <= qM19_c58;
      qM18_c59 <= qM18_c58;
      qM17_c59 <= qM17_c58;
      qM16_c59 <= qM16_c58;
      qM15_c59 <= qM15_c58;
      qM14_c59 <= qM14_c58;
      qM13_c59 <= qM13_c58;
      qM12_c59 <= qM12_c58;
      qM11_c59 <= qM11_c58;
      qM10_c59 <= qM10_c58;
      qM9_c59 <= qM9_c58;
      qM8_c59 <= qM8_c58;
      qM7_c59 <= qM7_c58;
      qM6_c59 <= qM6_c58;
      qM5_c59 <= qM5_c58;
      qM4_c59 <= qM4_c58;
      qM3_c59 <= qM3_c58;
      qM2_c59 <= qM2_c58;
      qM1_c59 <= qM1_c58;
      qP_c59 <= qP_c58;
    end
    if (ce_60) begin
      expR0_c60 <= expR0_c59;
      sR_c60 <= sR_c59;
      exnR0_c60 <= exnR0_c59;
      betaw1_c60 <= betaw1_c59;
      q1_c60 <= q1_c59;
      absq1D_c60 <= absq1D_c59;
      qM28_c60 <= qM28_c59;
      qM27_c60 <= qM27_c59;
      qM26_c60 <= qM26_c59;
      qM25_c60 <= qM25_c59;
      qM24_c60 <= qM24_c59;
      qM23_c60 <= qM23_c59;
      qM22_c60 <= qM22_c59;
      qM21_c60 <= qM21_c59;
      qM20_c60 <= qM20_c59;
      qM19_c60 <= qM19_c59;
      qM18_c60 <= qM18_c59;
      qM17_c60 <= qM17_c59;
      qM16_c60 <= qM16_c59;
      qM15_c60 <= qM15_c59;
      qM14_c60 <= qM14_c59;
      qM13_c60 <= qM13_c59;
      qM12_c60 <= qM12_c59;
      qM11_c60 <= qM11_c59;
      qM10_c60 <= qM10_c59;
      qM9_c60 <= qM9_c59;
      qM8_c60 <= qM8_c59;
      qM7_c60 <= qM7_c59;
      qM6_c60 <= qM6_c59;
      qM5_c60 <= qM5_c59;
      qM4_c60 <= qM4_c59;
      qM3_c60 <= qM3_c59;
      qM2_c60 <= qM2_c59;
      qM1_c60 <= qM1_c59;
      qP_c60 <= qP_c59;
    end
    if (ce_61) begin
      expR0_c61 <= expR0_c60;
      sR_c61 <= sR_c60;
      exnR0_c61 <= exnR0_c60;
      qP_c61 <= qP_c60;
      qM_c61 <= qM_c60;
    end
    if (ce_62) begin
      expR0_c62 <= expR0_c61;
      sR_c62 <= sR_c61;
      exnR0_c62 <= exnR0_c61;
      mR_c62 <= mR_c61;
      fRnorm_c62 <= fRnorm_c61;
      round_c62 <= round_c61;
    end
    if (ce_63) begin
      sR_c63 <= sR_c62;
      exnR0_c63 <= exnR0_c62;
      expfracR_c63 <= expfracR_c62;
    end
  end
endmodule
