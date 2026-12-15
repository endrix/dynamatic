`timescale 1ns/1ps
// FloPoCo's double-precision divider of the VHDL route, 36 stages
// (FloatingPointDivider_64_4_398000 and the entities it instantiates,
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
// digits. Pipeline depth 36 cycles (FloPoCo's target: Kintex7 at 500 MHz).
// FloPoCo operator by Maxime Christ, Florent de Dinechin (2015).
module FloatingPointDivider_64_4_398000 (
  input clk, input ce_1, input ce_2, input ce_3, input ce_4, input ce_5, input ce_6, input ce_7, input ce_8, input ce_9, input ce_10, input ce_11, input ce_12, input ce_13, input ce_14, input ce_15, input ce_16, input ce_17, input ce_18, input ce_19, input ce_20, input ce_21, input ce_22, input ce_23, input ce_24, input ce_25, input ce_26, input ce_27, input ce_28, input ce_29, input ce_30, input ce_31, input ce_32, input ce_33, input ce_34, input ce_35, input ce_36,
  input [65:0] X,
  input [65:0] Y,
  output [65:0] R
);
  wire [52:0] fX_c0;
  wire [52:0] fY_c0;
  wire [12:0] expR0_c0;
  reg [12:0] expR0_c1, expR0_c2, expR0_c3, expR0_c4, expR0_c5, expR0_c6, expR0_c7, expR0_c8, expR0_c9, expR0_c10, expR0_c11, expR0_c12, expR0_c13, expR0_c14, expR0_c15, expR0_c16, expR0_c17, expR0_c18, expR0_c19, expR0_c20, expR0_c21, expR0_c22, expR0_c23, expR0_c24, expR0_c25, expR0_c26, expR0_c27, expR0_c28, expR0_c29, expR0_c30, expR0_c31, expR0_c32, expR0_c33, expR0_c34, expR0_c35, expR0_c36;
  wire sR_c0;
  reg sR_c1, sR_c2, sR_c3, sR_c4, sR_c5, sR_c6, sR_c7, sR_c8, sR_c9, sR_c10, sR_c11, sR_c12, sR_c13, sR_c14, sR_c15, sR_c16, sR_c17, sR_c18, sR_c19, sR_c20, sR_c21, sR_c22, sR_c23, sR_c24, sR_c25, sR_c26, sR_c27, sR_c28, sR_c29, sR_c30, sR_c31, sR_c32, sR_c33, sR_c34, sR_c35, sR_c36;
  wire [3:0] exnXY_c0;
  reg [1:0] exnR0_c0, exnR0_c1, exnR0_c2, exnR0_c3, exnR0_c4, exnR0_c5, exnR0_c6, exnR0_c7, exnR0_c8, exnR0_c9, exnR0_c10, exnR0_c11, exnR0_c12, exnR0_c13, exnR0_c14, exnR0_c15, exnR0_c16, exnR0_c17, exnR0_c18, exnR0_c19, exnR0_c20, exnR0_c21, exnR0_c22, exnR0_c23, exnR0_c24, exnR0_c25, exnR0_c26, exnR0_c27, exnR0_c28, exnR0_c29, exnR0_c30, exnR0_c31, exnR0_c32, exnR0_c33, exnR0_c34, exnR0_c35, exnR0_c36;
  wire [52:0] D_c0;
  reg [52:0] D_c1, D_c2, D_c3, D_c4, D_c5, D_c6, D_c7, D_c8, D_c9, D_c10, D_c11, D_c12, D_c13, D_c14, D_c15, D_c16, D_c17, D_c18, D_c19, D_c20, D_c21, D_c22, D_c23, D_c24, D_c25, D_c26, D_c27, D_c28, D_c29, D_c30, D_c31, D_c32, D_c33;
  wire [53:0] psX_c0;
  wire [55:0] betaw28_c0;
  reg [55:0] betaw28_c1;
  wire [8:0] sel28_c0;
  wire [2:0] q28_c0;
  reg [2:0] q28_c1;
  wire [2:0] q28_copy5_c0;
  reg [55:0] absq28D_c0, absq28D_c1;
  wire [55:0] w27_c1;
  wire [55:0] betaw27_c1;
  reg [55:0] betaw27_c2;
  wire [8:0] sel27_c1;
  wire [2:0] q27_c1;
  reg [2:0] q27_c2;
  wire [2:0] q27_copy6_c1;
  reg [55:0] absq27D_c1, absq27D_c2;
  wire [55:0] w26_c2;
  wire [55:0] betaw26_c2;
  reg [55:0] betaw26_c3;
  wire [8:0] sel26_c2;
  wire [2:0] q26_c2;
  reg [2:0] q26_c3;
  wire [2:0] q26_copy7_c2;
  reg [55:0] absq26D_c2, absq26D_c3;
  wire [55:0] w25_c3;
  wire [55:0] betaw25_c3;
  reg [55:0] betaw25_c4;
  wire [8:0] sel25_c3;
  wire [2:0] q25_c4;
  wire [2:0] q25_copy8_c3;
  reg [2:0] q25_copy8_c4;
  reg [55:0] absq25D_c4;
  wire [55:0] w24_c4;
  wire [55:0] betaw24_c4;
  reg [55:0] betaw24_c5, betaw24_c6;
  wire [8:0] sel24_c4;
  wire [2:0] q24_c5;
  reg [2:0] q24_c6;
  wire [2:0] q24_copy9_c4;
  reg [2:0] q24_copy9_c5;
  reg [55:0] absq24D_c5, absq24D_c6;
  wire [55:0] w23_c6;
  wire [55:0] betaw23_c6;
  reg [55:0] betaw23_c7;
  wire [8:0] sel23_c6;
  wire [2:0] q23_c6;
  reg [2:0] q23_c7;
  wire [2:0] q23_copy10_c6;
  reg [55:0] absq23D_c6, absq23D_c7;
  wire [55:0] w22_c7;
  wire [55:0] betaw22_c7;
  reg [55:0] betaw22_c8;
  wire [8:0] sel22_c7;
  wire [2:0] q22_c7;
  reg [2:0] q22_c8;
  wire [2:0] q22_copy11_c7;
  reg [55:0] absq22D_c7, absq22D_c8;
  wire [55:0] w21_c8;
  wire [55:0] betaw21_c8;
  reg [55:0] betaw21_c9;
  wire [8:0] sel21_c8;
  wire [2:0] q21_c9;
  wire [2:0] q21_copy12_c8;
  reg [2:0] q21_copy12_c9;
  reg [55:0] absq21D_c9;
  wire [55:0] w20_c9;
  wire [55:0] betaw20_c9;
  reg [55:0] betaw20_c10, betaw20_c11;
  wire [8:0] sel20_c9;
  wire [2:0] q20_c10;
  reg [2:0] q20_c11;
  wire [2:0] q20_copy13_c9;
  reg [2:0] q20_copy13_c10;
  reg [55:0] absq20D_c10, absq20D_c11;
  wire [55:0] w19_c11;
  wire [55:0] betaw19_c11;
  reg [55:0] betaw19_c12;
  wire [8:0] sel19_c11;
  wire [2:0] q19_c11;
  reg [2:0] q19_c12;
  wire [2:0] q19_copy14_c11;
  reg [55:0] absq19D_c11, absq19D_c12;
  wire [55:0] w18_c12;
  wire [55:0] betaw18_c12;
  reg [55:0] betaw18_c13;
  wire [8:0] sel18_c12;
  wire [2:0] q18_c12;
  reg [2:0] q18_c13;
  wire [2:0] q18_copy15_c12;
  reg [55:0] absq18D_c12, absq18D_c13;
  wire [55:0] w17_c13;
  wire [55:0] betaw17_c13;
  reg [55:0] betaw17_c14;
  wire [8:0] sel17_c13;
  wire [2:0] q17_c14;
  wire [2:0] q17_copy16_c13;
  reg [2:0] q17_copy16_c14;
  reg [55:0] absq17D_c14;
  wire [55:0] w16_c14;
  wire [55:0] betaw16_c14;
  reg [55:0] betaw16_c15, betaw16_c16;
  wire [8:0] sel16_c14;
  wire [2:0] q16_c15;
  reg [2:0] q16_c16;
  wire [2:0] q16_copy17_c14;
  reg [2:0] q16_copy17_c15;
  reg [55:0] absq16D_c15, absq16D_c16;
  wire [55:0] w15_c16;
  wire [55:0] betaw15_c16;
  reg [55:0] betaw15_c17;
  wire [8:0] sel15_c16;
  wire [2:0] q15_c16;
  reg [2:0] q15_c17;
  wire [2:0] q15_copy18_c16;
  reg [55:0] absq15D_c16, absq15D_c17;
  wire [55:0] w14_c17;
  wire [55:0] betaw14_c17;
  reg [55:0] betaw14_c18;
  wire [8:0] sel14_c17;
  wire [2:0] q14_c17;
  reg [2:0] q14_c18;
  wire [2:0] q14_copy19_c17;
  reg [55:0] absq14D_c17, absq14D_c18;
  wire [55:0] w13_c18;
  wire [55:0] betaw13_c18;
  reg [55:0] betaw13_c19;
  wire [8:0] sel13_c18;
  wire [2:0] q13_c18;
  reg [2:0] q13_c19;
  wire [2:0] q13_copy20_c18;
  reg [55:0] absq13D_c18, absq13D_c19;
  wire [55:0] w12_c19;
  wire [55:0] betaw12_c19;
  reg [55:0] betaw12_c20, betaw12_c21;
  wire [8:0] sel12_c19;
  wire [2:0] q12_c20;
  reg [2:0] q12_c21;
  wire [2:0] q12_copy21_c19;
  reg [2:0] q12_copy21_c20;
  reg [55:0] absq12D_c20, absq12D_c21;
  wire [55:0] w11_c21;
  wire [55:0] betaw11_c21;
  reg [55:0] betaw11_c22;
  wire [8:0] sel11_c21;
  wire [2:0] q11_c21;
  reg [2:0] q11_c22;
  wire [2:0] q11_copy22_c21;
  reg [55:0] absq11D_c21, absq11D_c22;
  wire [55:0] w10_c22;
  wire [55:0] betaw10_c22;
  reg [55:0] betaw10_c23;
  wire [8:0] sel10_c22;
  wire [2:0] q10_c22;
  reg [2:0] q10_c23;
  wire [2:0] q10_copy23_c22;
  reg [55:0] absq10D_c22, absq10D_c23;
  wire [55:0] w9_c23;
  wire [55:0] betaw9_c23;
  reg [55:0] betaw9_c24;
  wire [8:0] sel9_c23;
  wire [2:0] q9_c23;
  reg [2:0] q9_c24;
  wire [2:0] q9_copy24_c23;
  reg [55:0] absq9D_c23, absq9D_c24;
  wire [55:0] w8_c24;
  wire [55:0] betaw8_c24;
  reg [55:0] betaw8_c25, betaw8_c26;
  wire [8:0] sel8_c24;
  wire [2:0] q8_c25;
  reg [2:0] q8_c26;
  wire [2:0] q8_copy25_c24;
  reg [2:0] q8_copy25_c25;
  reg [55:0] absq8D_c25, absq8D_c26;
  wire [55:0] w7_c26;
  wire [55:0] betaw7_c26;
  reg [55:0] betaw7_c27;
  wire [8:0] sel7_c26;
  wire [2:0] q7_c26;
  reg [2:0] q7_c27;
  wire [2:0] q7_copy26_c26;
  reg [55:0] absq7D_c26, absq7D_c27;
  wire [55:0] w6_c27;
  wire [55:0] betaw6_c27;
  reg [55:0] betaw6_c28;
  wire [8:0] sel6_c27;
  wire [2:0] q6_c27;
  reg [2:0] q6_c28;
  wire [2:0] q6_copy27_c27;
  reg [55:0] absq6D_c27, absq6D_c28;
  wire [55:0] w5_c28;
  wire [55:0] betaw5_c28;
  reg [55:0] betaw5_c29;
  wire [8:0] sel5_c28;
  wire [2:0] q5_c28;
  reg [2:0] q5_c29;
  wire [2:0] q5_copy28_c28;
  reg [55:0] absq5D_c28, absq5D_c29;
  wire [55:0] w4_c29;
  wire [55:0] betaw4_c29;
  reg [55:0] betaw4_c30, betaw4_c31;
  wire [8:0] sel4_c29;
  wire [2:0] q4_c30;
  reg [2:0] q4_c31;
  wire [2:0] q4_copy29_c29;
  reg [2:0] q4_copy29_c30;
  reg [55:0] absq4D_c30, absq4D_c31;
  wire [55:0] w3_c31;
  wire [55:0] betaw3_c31;
  reg [55:0] betaw3_c32;
  wire [8:0] sel3_c31;
  wire [2:0] q3_c31;
  reg [2:0] q3_c32;
  wire [2:0] q3_copy30_c31;
  reg [55:0] absq3D_c31, absq3D_c32;
  wire [55:0] w2_c32;
  wire [55:0] betaw2_c32;
  reg [55:0] betaw2_c33;
  wire [8:0] sel2_c32;
  wire [2:0] q2_c32;
  reg [2:0] q2_c33;
  wire [2:0] q2_copy31_c32;
  reg [55:0] absq2D_c32, absq2D_c33;
  wire [55:0] w1_c33;
  wire [55:0] betaw1_c33;
  reg [55:0] betaw1_c34;
  wire [8:0] sel1_c33;
  wire [2:0] q1_c33;
  reg [2:0] q1_c34;
  wire [2:0] q1_copy32_c33;
  reg [55:0] absq1D_c33, absq1D_c34;
  wire [55:0] w0_c34;
  wire [53:0] wfinal_c34;
  wire qM0_c34;
  wire [1:0] qP28_c0;
  reg [1:0] qP28_c1, qP28_c2, qP28_c3, qP28_c4, qP28_c5, qP28_c6, qP28_c7, qP28_c8, qP28_c9, qP28_c10, qP28_c11, qP28_c12, qP28_c13, qP28_c14, qP28_c15, qP28_c16, qP28_c17, qP28_c18, qP28_c19, qP28_c20, qP28_c21, qP28_c22, qP28_c23, qP28_c24, qP28_c25, qP28_c26, qP28_c27, qP28_c28, qP28_c29, qP28_c30, qP28_c31, qP28_c32, qP28_c33;
  wire [1:0] qM28_c0;
  reg [1:0] qM28_c1, qM28_c2, qM28_c3, qM28_c4, qM28_c5, qM28_c6, qM28_c7, qM28_c8, qM28_c9, qM28_c10, qM28_c11, qM28_c12, qM28_c13, qM28_c14, qM28_c15, qM28_c16, qM28_c17, qM28_c18, qM28_c19, qM28_c20, qM28_c21, qM28_c22, qM28_c23, qM28_c24, qM28_c25, qM28_c26, qM28_c27, qM28_c28, qM28_c29, qM28_c30, qM28_c31, qM28_c32, qM28_c33, qM28_c34;
  wire [1:0] qP27_c1;
  reg [1:0] qP27_c2, qP27_c3, qP27_c4, qP27_c5, qP27_c6, qP27_c7, qP27_c8, qP27_c9, qP27_c10, qP27_c11, qP27_c12, qP27_c13, qP27_c14, qP27_c15, qP27_c16, qP27_c17, qP27_c18, qP27_c19, qP27_c20, qP27_c21, qP27_c22, qP27_c23, qP27_c24, qP27_c25, qP27_c26, qP27_c27, qP27_c28, qP27_c29, qP27_c30, qP27_c31, qP27_c32, qP27_c33;
  wire [1:0] qM27_c1;
  reg [1:0] qM27_c2, qM27_c3, qM27_c4, qM27_c5, qM27_c6, qM27_c7, qM27_c8, qM27_c9, qM27_c10, qM27_c11, qM27_c12, qM27_c13, qM27_c14, qM27_c15, qM27_c16, qM27_c17, qM27_c18, qM27_c19, qM27_c20, qM27_c21, qM27_c22, qM27_c23, qM27_c24, qM27_c25, qM27_c26, qM27_c27, qM27_c28, qM27_c29, qM27_c30, qM27_c31, qM27_c32, qM27_c33, qM27_c34;
  wire [1:0] qP26_c2;
  reg [1:0] qP26_c3, qP26_c4, qP26_c5, qP26_c6, qP26_c7, qP26_c8, qP26_c9, qP26_c10, qP26_c11, qP26_c12, qP26_c13, qP26_c14, qP26_c15, qP26_c16, qP26_c17, qP26_c18, qP26_c19, qP26_c20, qP26_c21, qP26_c22, qP26_c23, qP26_c24, qP26_c25, qP26_c26, qP26_c27, qP26_c28, qP26_c29, qP26_c30, qP26_c31, qP26_c32, qP26_c33;
  wire [1:0] qM26_c2;
  reg [1:0] qM26_c3, qM26_c4, qM26_c5, qM26_c6, qM26_c7, qM26_c8, qM26_c9, qM26_c10, qM26_c11, qM26_c12, qM26_c13, qM26_c14, qM26_c15, qM26_c16, qM26_c17, qM26_c18, qM26_c19, qM26_c20, qM26_c21, qM26_c22, qM26_c23, qM26_c24, qM26_c25, qM26_c26, qM26_c27, qM26_c28, qM26_c29, qM26_c30, qM26_c31, qM26_c32, qM26_c33, qM26_c34;
  wire [1:0] qP25_c4;
  reg [1:0] qP25_c5, qP25_c6, qP25_c7, qP25_c8, qP25_c9, qP25_c10, qP25_c11, qP25_c12, qP25_c13, qP25_c14, qP25_c15, qP25_c16, qP25_c17, qP25_c18, qP25_c19, qP25_c20, qP25_c21, qP25_c22, qP25_c23, qP25_c24, qP25_c25, qP25_c26, qP25_c27, qP25_c28, qP25_c29, qP25_c30, qP25_c31, qP25_c32, qP25_c33;
  wire [1:0] qM25_c4;
  reg [1:0] qM25_c5, qM25_c6, qM25_c7, qM25_c8, qM25_c9, qM25_c10, qM25_c11, qM25_c12, qM25_c13, qM25_c14, qM25_c15, qM25_c16, qM25_c17, qM25_c18, qM25_c19, qM25_c20, qM25_c21, qM25_c22, qM25_c23, qM25_c24, qM25_c25, qM25_c26, qM25_c27, qM25_c28, qM25_c29, qM25_c30, qM25_c31, qM25_c32, qM25_c33, qM25_c34;
  wire [1:0] qP24_c5;
  reg [1:0] qP24_c6, qP24_c7, qP24_c8, qP24_c9, qP24_c10, qP24_c11, qP24_c12, qP24_c13, qP24_c14, qP24_c15, qP24_c16, qP24_c17, qP24_c18, qP24_c19, qP24_c20, qP24_c21, qP24_c22, qP24_c23, qP24_c24, qP24_c25, qP24_c26, qP24_c27, qP24_c28, qP24_c29, qP24_c30, qP24_c31, qP24_c32, qP24_c33;
  wire [1:0] qM24_c5;
  reg [1:0] qM24_c6, qM24_c7, qM24_c8, qM24_c9, qM24_c10, qM24_c11, qM24_c12, qM24_c13, qM24_c14, qM24_c15, qM24_c16, qM24_c17, qM24_c18, qM24_c19, qM24_c20, qM24_c21, qM24_c22, qM24_c23, qM24_c24, qM24_c25, qM24_c26, qM24_c27, qM24_c28, qM24_c29, qM24_c30, qM24_c31, qM24_c32, qM24_c33, qM24_c34;
  wire [1:0] qP23_c6;
  reg [1:0] qP23_c7, qP23_c8, qP23_c9, qP23_c10, qP23_c11, qP23_c12, qP23_c13, qP23_c14, qP23_c15, qP23_c16, qP23_c17, qP23_c18, qP23_c19, qP23_c20, qP23_c21, qP23_c22, qP23_c23, qP23_c24, qP23_c25, qP23_c26, qP23_c27, qP23_c28, qP23_c29, qP23_c30, qP23_c31, qP23_c32, qP23_c33;
  wire [1:0] qM23_c6;
  reg [1:0] qM23_c7, qM23_c8, qM23_c9, qM23_c10, qM23_c11, qM23_c12, qM23_c13, qM23_c14, qM23_c15, qM23_c16, qM23_c17, qM23_c18, qM23_c19, qM23_c20, qM23_c21, qM23_c22, qM23_c23, qM23_c24, qM23_c25, qM23_c26, qM23_c27, qM23_c28, qM23_c29, qM23_c30, qM23_c31, qM23_c32, qM23_c33, qM23_c34;
  wire [1:0] qP22_c7;
  reg [1:0] qP22_c8, qP22_c9, qP22_c10, qP22_c11, qP22_c12, qP22_c13, qP22_c14, qP22_c15, qP22_c16, qP22_c17, qP22_c18, qP22_c19, qP22_c20, qP22_c21, qP22_c22, qP22_c23, qP22_c24, qP22_c25, qP22_c26, qP22_c27, qP22_c28, qP22_c29, qP22_c30, qP22_c31, qP22_c32, qP22_c33;
  wire [1:0] qM22_c7;
  reg [1:0] qM22_c8, qM22_c9, qM22_c10, qM22_c11, qM22_c12, qM22_c13, qM22_c14, qM22_c15, qM22_c16, qM22_c17, qM22_c18, qM22_c19, qM22_c20, qM22_c21, qM22_c22, qM22_c23, qM22_c24, qM22_c25, qM22_c26, qM22_c27, qM22_c28, qM22_c29, qM22_c30, qM22_c31, qM22_c32, qM22_c33, qM22_c34;
  wire [1:0] qP21_c9;
  reg [1:0] qP21_c10, qP21_c11, qP21_c12, qP21_c13, qP21_c14, qP21_c15, qP21_c16, qP21_c17, qP21_c18, qP21_c19, qP21_c20, qP21_c21, qP21_c22, qP21_c23, qP21_c24, qP21_c25, qP21_c26, qP21_c27, qP21_c28, qP21_c29, qP21_c30, qP21_c31, qP21_c32, qP21_c33;
  wire [1:0] qM21_c9;
  reg [1:0] qM21_c10, qM21_c11, qM21_c12, qM21_c13, qM21_c14, qM21_c15, qM21_c16, qM21_c17, qM21_c18, qM21_c19, qM21_c20, qM21_c21, qM21_c22, qM21_c23, qM21_c24, qM21_c25, qM21_c26, qM21_c27, qM21_c28, qM21_c29, qM21_c30, qM21_c31, qM21_c32, qM21_c33, qM21_c34;
  wire [1:0] qP20_c10;
  reg [1:0] qP20_c11, qP20_c12, qP20_c13, qP20_c14, qP20_c15, qP20_c16, qP20_c17, qP20_c18, qP20_c19, qP20_c20, qP20_c21, qP20_c22, qP20_c23, qP20_c24, qP20_c25, qP20_c26, qP20_c27, qP20_c28, qP20_c29, qP20_c30, qP20_c31, qP20_c32, qP20_c33;
  wire [1:0] qM20_c10;
  reg [1:0] qM20_c11, qM20_c12, qM20_c13, qM20_c14, qM20_c15, qM20_c16, qM20_c17, qM20_c18, qM20_c19, qM20_c20, qM20_c21, qM20_c22, qM20_c23, qM20_c24, qM20_c25, qM20_c26, qM20_c27, qM20_c28, qM20_c29, qM20_c30, qM20_c31, qM20_c32, qM20_c33, qM20_c34;
  wire [1:0] qP19_c11;
  reg [1:0] qP19_c12, qP19_c13, qP19_c14, qP19_c15, qP19_c16, qP19_c17, qP19_c18, qP19_c19, qP19_c20, qP19_c21, qP19_c22, qP19_c23, qP19_c24, qP19_c25, qP19_c26, qP19_c27, qP19_c28, qP19_c29, qP19_c30, qP19_c31, qP19_c32, qP19_c33;
  wire [1:0] qM19_c11;
  reg [1:0] qM19_c12, qM19_c13, qM19_c14, qM19_c15, qM19_c16, qM19_c17, qM19_c18, qM19_c19, qM19_c20, qM19_c21, qM19_c22, qM19_c23, qM19_c24, qM19_c25, qM19_c26, qM19_c27, qM19_c28, qM19_c29, qM19_c30, qM19_c31, qM19_c32, qM19_c33, qM19_c34;
  wire [1:0] qP18_c12;
  reg [1:0] qP18_c13, qP18_c14, qP18_c15, qP18_c16, qP18_c17, qP18_c18, qP18_c19, qP18_c20, qP18_c21, qP18_c22, qP18_c23, qP18_c24, qP18_c25, qP18_c26, qP18_c27, qP18_c28, qP18_c29, qP18_c30, qP18_c31, qP18_c32, qP18_c33;
  wire [1:0] qM18_c12;
  reg [1:0] qM18_c13, qM18_c14, qM18_c15, qM18_c16, qM18_c17, qM18_c18, qM18_c19, qM18_c20, qM18_c21, qM18_c22, qM18_c23, qM18_c24, qM18_c25, qM18_c26, qM18_c27, qM18_c28, qM18_c29, qM18_c30, qM18_c31, qM18_c32, qM18_c33, qM18_c34;
  wire [1:0] qP17_c14;
  reg [1:0] qP17_c15, qP17_c16, qP17_c17, qP17_c18, qP17_c19, qP17_c20, qP17_c21, qP17_c22, qP17_c23, qP17_c24, qP17_c25, qP17_c26, qP17_c27, qP17_c28, qP17_c29, qP17_c30, qP17_c31, qP17_c32, qP17_c33;
  wire [1:0] qM17_c14;
  reg [1:0] qM17_c15, qM17_c16, qM17_c17, qM17_c18, qM17_c19, qM17_c20, qM17_c21, qM17_c22, qM17_c23, qM17_c24, qM17_c25, qM17_c26, qM17_c27, qM17_c28, qM17_c29, qM17_c30, qM17_c31, qM17_c32, qM17_c33, qM17_c34;
  wire [1:0] qP16_c15;
  reg [1:0] qP16_c16, qP16_c17, qP16_c18, qP16_c19, qP16_c20, qP16_c21, qP16_c22, qP16_c23, qP16_c24, qP16_c25, qP16_c26, qP16_c27, qP16_c28, qP16_c29, qP16_c30, qP16_c31, qP16_c32, qP16_c33;
  wire [1:0] qM16_c15;
  reg [1:0] qM16_c16, qM16_c17, qM16_c18, qM16_c19, qM16_c20, qM16_c21, qM16_c22, qM16_c23, qM16_c24, qM16_c25, qM16_c26, qM16_c27, qM16_c28, qM16_c29, qM16_c30, qM16_c31, qM16_c32, qM16_c33, qM16_c34;
  wire [1:0] qP15_c16;
  reg [1:0] qP15_c17, qP15_c18, qP15_c19, qP15_c20, qP15_c21, qP15_c22, qP15_c23, qP15_c24, qP15_c25, qP15_c26, qP15_c27, qP15_c28, qP15_c29, qP15_c30, qP15_c31, qP15_c32, qP15_c33;
  wire [1:0] qM15_c16;
  reg [1:0] qM15_c17, qM15_c18, qM15_c19, qM15_c20, qM15_c21, qM15_c22, qM15_c23, qM15_c24, qM15_c25, qM15_c26, qM15_c27, qM15_c28, qM15_c29, qM15_c30, qM15_c31, qM15_c32, qM15_c33, qM15_c34;
  wire [1:0] qP14_c17;
  reg [1:0] qP14_c18, qP14_c19, qP14_c20, qP14_c21, qP14_c22, qP14_c23, qP14_c24, qP14_c25, qP14_c26, qP14_c27, qP14_c28, qP14_c29, qP14_c30, qP14_c31, qP14_c32, qP14_c33;
  wire [1:0] qM14_c17;
  reg [1:0] qM14_c18, qM14_c19, qM14_c20, qM14_c21, qM14_c22, qM14_c23, qM14_c24, qM14_c25, qM14_c26, qM14_c27, qM14_c28, qM14_c29, qM14_c30, qM14_c31, qM14_c32, qM14_c33, qM14_c34;
  wire [1:0] qP13_c18;
  reg [1:0] qP13_c19, qP13_c20, qP13_c21, qP13_c22, qP13_c23, qP13_c24, qP13_c25, qP13_c26, qP13_c27, qP13_c28, qP13_c29, qP13_c30, qP13_c31, qP13_c32, qP13_c33;
  wire [1:0] qM13_c18;
  reg [1:0] qM13_c19, qM13_c20, qM13_c21, qM13_c22, qM13_c23, qM13_c24, qM13_c25, qM13_c26, qM13_c27, qM13_c28, qM13_c29, qM13_c30, qM13_c31, qM13_c32, qM13_c33, qM13_c34;
  wire [1:0] qP12_c20;
  reg [1:0] qP12_c21, qP12_c22, qP12_c23, qP12_c24, qP12_c25, qP12_c26, qP12_c27, qP12_c28, qP12_c29, qP12_c30, qP12_c31, qP12_c32, qP12_c33;
  wire [1:0] qM12_c20;
  reg [1:0] qM12_c21, qM12_c22, qM12_c23, qM12_c24, qM12_c25, qM12_c26, qM12_c27, qM12_c28, qM12_c29, qM12_c30, qM12_c31, qM12_c32, qM12_c33, qM12_c34;
  wire [1:0] qP11_c21;
  reg [1:0] qP11_c22, qP11_c23, qP11_c24, qP11_c25, qP11_c26, qP11_c27, qP11_c28, qP11_c29, qP11_c30, qP11_c31, qP11_c32, qP11_c33;
  wire [1:0] qM11_c21;
  reg [1:0] qM11_c22, qM11_c23, qM11_c24, qM11_c25, qM11_c26, qM11_c27, qM11_c28, qM11_c29, qM11_c30, qM11_c31, qM11_c32, qM11_c33, qM11_c34;
  wire [1:0] qP10_c22;
  reg [1:0] qP10_c23, qP10_c24, qP10_c25, qP10_c26, qP10_c27, qP10_c28, qP10_c29, qP10_c30, qP10_c31, qP10_c32, qP10_c33;
  wire [1:0] qM10_c22;
  reg [1:0] qM10_c23, qM10_c24, qM10_c25, qM10_c26, qM10_c27, qM10_c28, qM10_c29, qM10_c30, qM10_c31, qM10_c32, qM10_c33, qM10_c34;
  wire [1:0] qP9_c23;
  reg [1:0] qP9_c24, qP9_c25, qP9_c26, qP9_c27, qP9_c28, qP9_c29, qP9_c30, qP9_c31, qP9_c32, qP9_c33;
  wire [1:0] qM9_c23;
  reg [1:0] qM9_c24, qM9_c25, qM9_c26, qM9_c27, qM9_c28, qM9_c29, qM9_c30, qM9_c31, qM9_c32, qM9_c33, qM9_c34;
  wire [1:0] qP8_c25;
  reg [1:0] qP8_c26, qP8_c27, qP8_c28, qP8_c29, qP8_c30, qP8_c31, qP8_c32, qP8_c33;
  wire [1:0] qM8_c25;
  reg [1:0] qM8_c26, qM8_c27, qM8_c28, qM8_c29, qM8_c30, qM8_c31, qM8_c32, qM8_c33, qM8_c34;
  wire [1:0] qP7_c26;
  reg [1:0] qP7_c27, qP7_c28, qP7_c29, qP7_c30, qP7_c31, qP7_c32, qP7_c33;
  wire [1:0] qM7_c26;
  reg [1:0] qM7_c27, qM7_c28, qM7_c29, qM7_c30, qM7_c31, qM7_c32, qM7_c33, qM7_c34;
  wire [1:0] qP6_c27;
  reg [1:0] qP6_c28, qP6_c29, qP6_c30, qP6_c31, qP6_c32, qP6_c33;
  wire [1:0] qM6_c27;
  reg [1:0] qM6_c28, qM6_c29, qM6_c30, qM6_c31, qM6_c32, qM6_c33, qM6_c34;
  wire [1:0] qP5_c28;
  reg [1:0] qP5_c29, qP5_c30, qP5_c31, qP5_c32, qP5_c33;
  wire [1:0] qM5_c28;
  reg [1:0] qM5_c29, qM5_c30, qM5_c31, qM5_c32, qM5_c33, qM5_c34;
  wire [1:0] qP4_c30;
  reg [1:0] qP4_c31, qP4_c32, qP4_c33;
  wire [1:0] qM4_c30;
  reg [1:0] qM4_c31, qM4_c32, qM4_c33, qM4_c34;
  wire [1:0] qP3_c31;
  reg [1:0] qP3_c32, qP3_c33;
  wire [1:0] qM3_c31;
  reg [1:0] qM3_c32, qM3_c33, qM3_c34;
  wire [1:0] qP2_c32;
  reg [1:0] qP2_c33;
  wire [1:0] qM2_c32;
  reg [1:0] qM2_c33, qM2_c34;
  wire [1:0] qP1_c33;
  wire [1:0] qM1_c33;
  reg [1:0] qM1_c34;
  wire [55:0] qP_c33;
  reg [55:0] qP_c34, qP_c35;
  wire [55:0] qM_c34;
  reg [55:0] qM_c35;
  wire [55:0] quotient_c35;
  wire [54:0] mR_c35;
  reg [54:0] mR_c36;
  wire [52:0] fRnorm_c35;
  reg [52:0] fRnorm_c36;
  wire round_c35;
  reg round_c36;
  wire [12:0] expR1_c36;
  wire [64:0] expfrac_c36;
  wire [64:0] expfracR_c36;
  wire [1:0] exnR_c36;
  wire [1:0] exnRfinal_c36;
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
  assign w27_c1 = (q28_c1[2] == 1'b0) ? (betaw28_c1 - absq28D_c1) : (betaw28_c1 + absq28D_c1);
  assign betaw27_c1 = {w27_c1[53:0], 2'b00};  // multiplication by the radix
  assign sel27_c1 = {betaw27_c1[55:50], D_c1[51:49]};
  selFunction SelFunctionTable27 (
    .X(sel27_c1),
    .Y(q27_copy6_c1)
  );
  assign q27_c1 = q27_copy6_c1;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q27_c1)
      3'b001, 3'b111: absq27D_c1 = {3'b000, D_c1};
      3'b010, 3'b110: absq27D_c1 = {2'b00, D_c1, 1'b0};
      default: absq27D_c1 = 56'b0;
    endcase
  end
  assign w26_c2 = (q27_c2[2] == 1'b0) ? (betaw27_c2 - absq27D_c2) : (betaw27_c2 + absq27D_c2);
  assign betaw26_c2 = {w26_c2[53:0], 2'b00};  // multiplication by the radix
  assign sel26_c2 = {betaw26_c2[55:50], D_c2[51:49]};
  selFunction SelFunctionTable26 (
    .X(sel26_c2),
    .Y(q26_copy7_c2)
  );
  assign q26_c2 = q26_copy7_c2;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q26_c2)
      3'b001, 3'b111: absq26D_c2 = {3'b000, D_c2};
      3'b010, 3'b110: absq26D_c2 = {2'b00, D_c2, 1'b0};
      default: absq26D_c2 = 56'b0;
    endcase
  end
  assign w25_c3 = (q26_c3[2] == 1'b0) ? (betaw26_c3 - absq26D_c3) : (betaw26_c3 + absq26D_c3);
  assign betaw25_c3 = {w25_c3[53:0], 2'b00};  // multiplication by the radix
  assign sel25_c3 = {betaw25_c3[55:50], D_c3[51:49]};
  selFunction SelFunctionTable25 (
    .X(sel25_c3),
    .Y(q25_copy8_c3)
  );
  assign q25_c4 = q25_copy8_c4;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q25_c4)
      3'b001, 3'b111: absq25D_c4 = {3'b000, D_c4};
      3'b010, 3'b110: absq25D_c4 = {2'b00, D_c4, 1'b0};
      default: absq25D_c4 = 56'b0;
    endcase
  end
  assign w24_c4 = (q25_c4[2] == 1'b0) ? (betaw25_c4 - absq25D_c4) : (betaw25_c4 + absq25D_c4);
  assign betaw24_c4 = {w24_c4[53:0], 2'b00};  // multiplication by the radix
  assign sel24_c4 = {betaw24_c4[55:50], D_c4[51:49]};
  selFunction SelFunctionTable24 (
    .X(sel24_c4),
    .Y(q24_copy9_c4)
  );
  assign q24_c5 = q24_copy9_c5;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q24_c5)
      3'b001, 3'b111: absq24D_c5 = {3'b000, D_c5};
      3'b010, 3'b110: absq24D_c5 = {2'b00, D_c5, 1'b0};
      default: absq24D_c5 = 56'b0;
    endcase
  end
  assign w23_c6 = (q24_c6[2] == 1'b0) ? (betaw24_c6 - absq24D_c6) : (betaw24_c6 + absq24D_c6);
  assign betaw23_c6 = {w23_c6[53:0], 2'b00};  // multiplication by the radix
  assign sel23_c6 = {betaw23_c6[55:50], D_c6[51:49]};
  selFunction SelFunctionTable23 (
    .X(sel23_c6),
    .Y(q23_copy10_c6)
  );
  assign q23_c6 = q23_copy10_c6;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q23_c6)
      3'b001, 3'b111: absq23D_c6 = {3'b000, D_c6};
      3'b010, 3'b110: absq23D_c6 = {2'b00, D_c6, 1'b0};
      default: absq23D_c6 = 56'b0;
    endcase
  end
  assign w22_c7 = (q23_c7[2] == 1'b0) ? (betaw23_c7 - absq23D_c7) : (betaw23_c7 + absq23D_c7);
  assign betaw22_c7 = {w22_c7[53:0], 2'b00};  // multiplication by the radix
  assign sel22_c7 = {betaw22_c7[55:50], D_c7[51:49]};
  selFunction SelFunctionTable22 (
    .X(sel22_c7),
    .Y(q22_copy11_c7)
  );
  assign q22_c7 = q22_copy11_c7;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q22_c7)
      3'b001, 3'b111: absq22D_c7 = {3'b000, D_c7};
      3'b010, 3'b110: absq22D_c7 = {2'b00, D_c7, 1'b0};
      default: absq22D_c7 = 56'b0;
    endcase
  end
  assign w21_c8 = (q22_c8[2] == 1'b0) ? (betaw22_c8 - absq22D_c8) : (betaw22_c8 + absq22D_c8);
  assign betaw21_c8 = {w21_c8[53:0], 2'b00};  // multiplication by the radix
  assign sel21_c8 = {betaw21_c8[55:50], D_c8[51:49]};
  selFunction SelFunctionTable21 (
    .X(sel21_c8),
    .Y(q21_copy12_c8)
  );
  assign q21_c9 = q21_copy12_c9;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q21_c9)
      3'b001, 3'b111: absq21D_c9 = {3'b000, D_c9};
      3'b010, 3'b110: absq21D_c9 = {2'b00, D_c9, 1'b0};
      default: absq21D_c9 = 56'b0;
    endcase
  end
  assign w20_c9 = (q21_c9[2] == 1'b0) ? (betaw21_c9 - absq21D_c9) : (betaw21_c9 + absq21D_c9);
  assign betaw20_c9 = {w20_c9[53:0], 2'b00};  // multiplication by the radix
  assign sel20_c9 = {betaw20_c9[55:50], D_c9[51:49]};
  selFunction SelFunctionTable20 (
    .X(sel20_c9),
    .Y(q20_copy13_c9)
  );
  assign q20_c10 = q20_copy13_c10;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q20_c10)
      3'b001, 3'b111: absq20D_c10 = {3'b000, D_c10};
      3'b010, 3'b110: absq20D_c10 = {2'b00, D_c10, 1'b0};
      default: absq20D_c10 = 56'b0;
    endcase
  end
  assign w19_c11 = (q20_c11[2] == 1'b0) ? (betaw20_c11 - absq20D_c11) : (betaw20_c11 + absq20D_c11);
  assign betaw19_c11 = {w19_c11[53:0], 2'b00};  // multiplication by the radix
  assign sel19_c11 = {betaw19_c11[55:50], D_c11[51:49]};
  selFunction SelFunctionTable19 (
    .X(sel19_c11),
    .Y(q19_copy14_c11)
  );
  assign q19_c11 = q19_copy14_c11;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q19_c11)
      3'b001, 3'b111: absq19D_c11 = {3'b000, D_c11};
      3'b010, 3'b110: absq19D_c11 = {2'b00, D_c11, 1'b0};
      default: absq19D_c11 = 56'b0;
    endcase
  end
  assign w18_c12 = (q19_c12[2] == 1'b0) ? (betaw19_c12 - absq19D_c12) : (betaw19_c12 + absq19D_c12);
  assign betaw18_c12 = {w18_c12[53:0], 2'b00};  // multiplication by the radix
  assign sel18_c12 = {betaw18_c12[55:50], D_c12[51:49]};
  selFunction SelFunctionTable18 (
    .X(sel18_c12),
    .Y(q18_copy15_c12)
  );
  assign q18_c12 = q18_copy15_c12;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q18_c12)
      3'b001, 3'b111: absq18D_c12 = {3'b000, D_c12};
      3'b010, 3'b110: absq18D_c12 = {2'b00, D_c12, 1'b0};
      default: absq18D_c12 = 56'b0;
    endcase
  end
  assign w17_c13 = (q18_c13[2] == 1'b0) ? (betaw18_c13 - absq18D_c13) : (betaw18_c13 + absq18D_c13);
  assign betaw17_c13 = {w17_c13[53:0], 2'b00};  // multiplication by the radix
  assign sel17_c13 = {betaw17_c13[55:50], D_c13[51:49]};
  selFunction SelFunctionTable17 (
    .X(sel17_c13),
    .Y(q17_copy16_c13)
  );
  assign q17_c14 = q17_copy16_c14;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q17_c14)
      3'b001, 3'b111: absq17D_c14 = {3'b000, D_c14};
      3'b010, 3'b110: absq17D_c14 = {2'b00, D_c14, 1'b0};
      default: absq17D_c14 = 56'b0;
    endcase
  end
  assign w16_c14 = (q17_c14[2] == 1'b0) ? (betaw17_c14 - absq17D_c14) : (betaw17_c14 + absq17D_c14);
  assign betaw16_c14 = {w16_c14[53:0], 2'b00};  // multiplication by the radix
  assign sel16_c14 = {betaw16_c14[55:50], D_c14[51:49]};
  selFunction SelFunctionTable16 (
    .X(sel16_c14),
    .Y(q16_copy17_c14)
  );
  assign q16_c15 = q16_copy17_c15;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q16_c15)
      3'b001, 3'b111: absq16D_c15 = {3'b000, D_c15};
      3'b010, 3'b110: absq16D_c15 = {2'b00, D_c15, 1'b0};
      default: absq16D_c15 = 56'b0;
    endcase
  end
  assign w15_c16 = (q16_c16[2] == 1'b0) ? (betaw16_c16 - absq16D_c16) : (betaw16_c16 + absq16D_c16);
  assign betaw15_c16 = {w15_c16[53:0], 2'b00};  // multiplication by the radix
  assign sel15_c16 = {betaw15_c16[55:50], D_c16[51:49]};
  selFunction SelFunctionTable15 (
    .X(sel15_c16),
    .Y(q15_copy18_c16)
  );
  assign q15_c16 = q15_copy18_c16;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q15_c16)
      3'b001, 3'b111: absq15D_c16 = {3'b000, D_c16};
      3'b010, 3'b110: absq15D_c16 = {2'b00, D_c16, 1'b0};
      default: absq15D_c16 = 56'b0;
    endcase
  end
  assign w14_c17 = (q15_c17[2] == 1'b0) ? (betaw15_c17 - absq15D_c17) : (betaw15_c17 + absq15D_c17);
  assign betaw14_c17 = {w14_c17[53:0], 2'b00};  // multiplication by the radix
  assign sel14_c17 = {betaw14_c17[55:50], D_c17[51:49]};
  selFunction SelFunctionTable14 (
    .X(sel14_c17),
    .Y(q14_copy19_c17)
  );
  assign q14_c17 = q14_copy19_c17;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q14_c17)
      3'b001, 3'b111: absq14D_c17 = {3'b000, D_c17};
      3'b010, 3'b110: absq14D_c17 = {2'b00, D_c17, 1'b0};
      default: absq14D_c17 = 56'b0;
    endcase
  end
  assign w13_c18 = (q14_c18[2] == 1'b0) ? (betaw14_c18 - absq14D_c18) : (betaw14_c18 + absq14D_c18);
  assign betaw13_c18 = {w13_c18[53:0], 2'b00};  // multiplication by the radix
  assign sel13_c18 = {betaw13_c18[55:50], D_c18[51:49]};
  selFunction SelFunctionTable13 (
    .X(sel13_c18),
    .Y(q13_copy20_c18)
  );
  assign q13_c18 = q13_copy20_c18;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q13_c18)
      3'b001, 3'b111: absq13D_c18 = {3'b000, D_c18};
      3'b010, 3'b110: absq13D_c18 = {2'b00, D_c18, 1'b0};
      default: absq13D_c18 = 56'b0;
    endcase
  end
  assign w12_c19 = (q13_c19[2] == 1'b0) ? (betaw13_c19 - absq13D_c19) : (betaw13_c19 + absq13D_c19);
  assign betaw12_c19 = {w12_c19[53:0], 2'b00};  // multiplication by the radix
  assign sel12_c19 = {betaw12_c19[55:50], D_c19[51:49]};
  selFunction SelFunctionTable12 (
    .X(sel12_c19),
    .Y(q12_copy21_c19)
  );
  assign q12_c20 = q12_copy21_c20;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q12_c20)
      3'b001, 3'b111: absq12D_c20 = {3'b000, D_c20};
      3'b010, 3'b110: absq12D_c20 = {2'b00, D_c20, 1'b0};
      default: absq12D_c20 = 56'b0;
    endcase
  end
  assign w11_c21 = (q12_c21[2] == 1'b0) ? (betaw12_c21 - absq12D_c21) : (betaw12_c21 + absq12D_c21);
  assign betaw11_c21 = {w11_c21[53:0], 2'b00};  // multiplication by the radix
  assign sel11_c21 = {betaw11_c21[55:50], D_c21[51:49]};
  selFunction SelFunctionTable11 (
    .X(sel11_c21),
    .Y(q11_copy22_c21)
  );
  assign q11_c21 = q11_copy22_c21;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q11_c21)
      3'b001, 3'b111: absq11D_c21 = {3'b000, D_c21};
      3'b010, 3'b110: absq11D_c21 = {2'b00, D_c21, 1'b0};
      default: absq11D_c21 = 56'b0;
    endcase
  end
  assign w10_c22 = (q11_c22[2] == 1'b0) ? (betaw11_c22 - absq11D_c22) : (betaw11_c22 + absq11D_c22);
  assign betaw10_c22 = {w10_c22[53:0], 2'b00};  // multiplication by the radix
  assign sel10_c22 = {betaw10_c22[55:50], D_c22[51:49]};
  selFunction SelFunctionTable10 (
    .X(sel10_c22),
    .Y(q10_copy23_c22)
  );
  assign q10_c22 = q10_copy23_c22;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q10_c22)
      3'b001, 3'b111: absq10D_c22 = {3'b000, D_c22};
      3'b010, 3'b110: absq10D_c22 = {2'b00, D_c22, 1'b0};
      default: absq10D_c22 = 56'b0;
    endcase
  end
  assign w9_c23 = (q10_c23[2] == 1'b0) ? (betaw10_c23 - absq10D_c23) : (betaw10_c23 + absq10D_c23);
  assign betaw9_c23 = {w9_c23[53:0], 2'b00};  // multiplication by the radix
  assign sel9_c23 = {betaw9_c23[55:50], D_c23[51:49]};
  selFunction SelFunctionTable9 (
    .X(sel9_c23),
    .Y(q9_copy24_c23)
  );
  assign q9_c23 = q9_copy24_c23;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q9_c23)
      3'b001, 3'b111: absq9D_c23 = {3'b000, D_c23};
      3'b010, 3'b110: absq9D_c23 = {2'b00, D_c23, 1'b0};
      default: absq9D_c23 = 56'b0;
    endcase
  end
  assign w8_c24 = (q9_c24[2] == 1'b0) ? (betaw9_c24 - absq9D_c24) : (betaw9_c24 + absq9D_c24);
  assign betaw8_c24 = {w8_c24[53:0], 2'b00};  // multiplication by the radix
  assign sel8_c24 = {betaw8_c24[55:50], D_c24[51:49]};
  selFunction SelFunctionTable8 (
    .X(sel8_c24),
    .Y(q8_copy25_c24)
  );
  assign q8_c25 = q8_copy25_c25;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q8_c25)
      3'b001, 3'b111: absq8D_c25 = {3'b000, D_c25};
      3'b010, 3'b110: absq8D_c25 = {2'b00, D_c25, 1'b0};
      default: absq8D_c25 = 56'b0;
    endcase
  end
  assign w7_c26 = (q8_c26[2] == 1'b0) ? (betaw8_c26 - absq8D_c26) : (betaw8_c26 + absq8D_c26);
  assign betaw7_c26 = {w7_c26[53:0], 2'b00};  // multiplication by the radix
  assign sel7_c26 = {betaw7_c26[55:50], D_c26[51:49]};
  selFunction SelFunctionTable7 (
    .X(sel7_c26),
    .Y(q7_copy26_c26)
  );
  assign q7_c26 = q7_copy26_c26;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q7_c26)
      3'b001, 3'b111: absq7D_c26 = {3'b000, D_c26};
      3'b010, 3'b110: absq7D_c26 = {2'b00, D_c26, 1'b0};
      default: absq7D_c26 = 56'b0;
    endcase
  end
  assign w6_c27 = (q7_c27[2] == 1'b0) ? (betaw7_c27 - absq7D_c27) : (betaw7_c27 + absq7D_c27);
  assign betaw6_c27 = {w6_c27[53:0], 2'b00};  // multiplication by the radix
  assign sel6_c27 = {betaw6_c27[55:50], D_c27[51:49]};
  selFunction SelFunctionTable6 (
    .X(sel6_c27),
    .Y(q6_copy27_c27)
  );
  assign q6_c27 = q6_copy27_c27;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q6_c27)
      3'b001, 3'b111: absq6D_c27 = {3'b000, D_c27};
      3'b010, 3'b110: absq6D_c27 = {2'b00, D_c27, 1'b0};
      default: absq6D_c27 = 56'b0;
    endcase
  end
  assign w5_c28 = (q6_c28[2] == 1'b0) ? (betaw6_c28 - absq6D_c28) : (betaw6_c28 + absq6D_c28);
  assign betaw5_c28 = {w5_c28[53:0], 2'b00};  // multiplication by the radix
  assign sel5_c28 = {betaw5_c28[55:50], D_c28[51:49]};
  selFunction SelFunctionTable5 (
    .X(sel5_c28),
    .Y(q5_copy28_c28)
  );
  assign q5_c28 = q5_copy28_c28;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q5_c28)
      3'b001, 3'b111: absq5D_c28 = {3'b000, D_c28};
      3'b010, 3'b110: absq5D_c28 = {2'b00, D_c28, 1'b0};
      default: absq5D_c28 = 56'b0;
    endcase
  end
  assign w4_c29 = (q5_c29[2] == 1'b0) ? (betaw5_c29 - absq5D_c29) : (betaw5_c29 + absq5D_c29);
  assign betaw4_c29 = {w4_c29[53:0], 2'b00};  // multiplication by the radix
  assign sel4_c29 = {betaw4_c29[55:50], D_c29[51:49]};
  selFunction SelFunctionTable4 (
    .X(sel4_c29),
    .Y(q4_copy29_c29)
  );
  assign q4_c30 = q4_copy29_c30;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q4_c30)
      3'b001, 3'b111: absq4D_c30 = {3'b000, D_c30};
      3'b010, 3'b110: absq4D_c30 = {2'b00, D_c30, 1'b0};
      default: absq4D_c30 = 56'b0;
    endcase
  end
  assign w3_c31 = (q4_c31[2] == 1'b0) ? (betaw4_c31 - absq4D_c31) : (betaw4_c31 + absq4D_c31);
  assign betaw3_c31 = {w3_c31[53:0], 2'b00};  // multiplication by the radix
  assign sel3_c31 = {betaw3_c31[55:50], D_c31[51:49]};
  selFunction SelFunctionTable3 (
    .X(sel3_c31),
    .Y(q3_copy30_c31)
  );
  assign q3_c31 = q3_copy30_c31;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q3_c31)
      3'b001, 3'b111: absq3D_c31 = {3'b000, D_c31};
      3'b010, 3'b110: absq3D_c31 = {2'b00, D_c31, 1'b0};
      default: absq3D_c31 = 56'b0;
    endcase
  end
  assign w2_c32 = (q3_c32[2] == 1'b0) ? (betaw3_c32 - absq3D_c32) : (betaw3_c32 + absq3D_c32);
  assign betaw2_c32 = {w2_c32[53:0], 2'b00};  // multiplication by the radix
  assign sel2_c32 = {betaw2_c32[55:50], D_c32[51:49]};
  selFunction SelFunctionTable2 (
    .X(sel2_c32),
    .Y(q2_copy31_c32)
  );
  assign q2_c32 = q2_copy31_c32;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q2_c32)
      3'b001, 3'b111: absq2D_c32 = {3'b000, D_c32};
      3'b010, 3'b110: absq2D_c32 = {2'b00, D_c32, 1'b0};
      default: absq2D_c32 = 56'b0;
    endcase
  end
  assign w1_c33 = (q2_c33[2] == 1'b0) ? (betaw2_c33 - absq2D_c33) : (betaw2_c33 + absq2D_c33);
  assign betaw1_c33 = {w1_c33[53:0], 2'b00};  // multiplication by the radix
  assign sel1_c33 = {betaw1_c33[55:50], D_c33[51:49]};
  selFunction SelFunctionTable1 (
    .X(sel1_c33),
    .Y(q1_copy32_c33)
  );
  assign q1_c33 = q1_copy32_c33;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q1_c33)
      3'b001, 3'b111: absq1D_c33 = {3'b000, D_c33};
      3'b010, 3'b110: absq1D_c33 = {2'b00, D_c33, 1'b0};
      default: absq1D_c33 = 56'b0;
    endcase
  end
  assign w0_c34 = (q1_c34[2] == 1'b0) ? (betaw1_c34 - absq1D_c34) : (betaw1_c34 + absq1D_c34);
  assign wfinal_c34 = w0_c34[53:0];
  assign qM0_c34 = wfinal_c34[53];  // rounding bit is the sign of the remainder
  assign qP28_c0 = q28_c0[1:0];
  assign qM28_c0 = {q28_c0[2], 1'b0};
  assign qP27_c1 = q27_c1[1:0];
  assign qM27_c1 = {q27_c1[2], 1'b0};
  assign qP26_c2 = q26_c2[1:0];
  assign qM26_c2 = {q26_c2[2], 1'b0};
  assign qP25_c4 = q25_c4[1:0];
  assign qM25_c4 = {q25_c4[2], 1'b0};
  assign qP24_c5 = q24_c5[1:0];
  assign qM24_c5 = {q24_c5[2], 1'b0};
  assign qP23_c6 = q23_c6[1:0];
  assign qM23_c6 = {q23_c6[2], 1'b0};
  assign qP22_c7 = q22_c7[1:0];
  assign qM22_c7 = {q22_c7[2], 1'b0};
  assign qP21_c9 = q21_c9[1:0];
  assign qM21_c9 = {q21_c9[2], 1'b0};
  assign qP20_c10 = q20_c10[1:0];
  assign qM20_c10 = {q20_c10[2], 1'b0};
  assign qP19_c11 = q19_c11[1:0];
  assign qM19_c11 = {q19_c11[2], 1'b0};
  assign qP18_c12 = q18_c12[1:0];
  assign qM18_c12 = {q18_c12[2], 1'b0};
  assign qP17_c14 = q17_c14[1:0];
  assign qM17_c14 = {q17_c14[2], 1'b0};
  assign qP16_c15 = q16_c15[1:0];
  assign qM16_c15 = {q16_c15[2], 1'b0};
  assign qP15_c16 = q15_c16[1:0];
  assign qM15_c16 = {q15_c16[2], 1'b0};
  assign qP14_c17 = q14_c17[1:0];
  assign qM14_c17 = {q14_c17[2], 1'b0};
  assign qP13_c18 = q13_c18[1:0];
  assign qM13_c18 = {q13_c18[2], 1'b0};
  assign qP12_c20 = q12_c20[1:0];
  assign qM12_c20 = {q12_c20[2], 1'b0};
  assign qP11_c21 = q11_c21[1:0];
  assign qM11_c21 = {q11_c21[2], 1'b0};
  assign qP10_c22 = q10_c22[1:0];
  assign qM10_c22 = {q10_c22[2], 1'b0};
  assign qP9_c23 = q9_c23[1:0];
  assign qM9_c23 = {q9_c23[2], 1'b0};
  assign qP8_c25 = q8_c25[1:0];
  assign qM8_c25 = {q8_c25[2], 1'b0};
  assign qP7_c26 = q7_c26[1:0];
  assign qM7_c26 = {q7_c26[2], 1'b0};
  assign qP6_c27 = q6_c27[1:0];
  assign qM6_c27 = {q6_c27[2], 1'b0};
  assign qP5_c28 = q5_c28[1:0];
  assign qM5_c28 = {q5_c28[2], 1'b0};
  assign qP4_c30 = q4_c30[1:0];
  assign qM4_c30 = {q4_c30[2], 1'b0};
  assign qP3_c31 = q3_c31[1:0];
  assign qM3_c31 = {q3_c31[2], 1'b0};
  assign qP2_c32 = q2_c32[1:0];
  assign qM2_c32 = {q2_c32[2], 1'b0};
  assign qP1_c33 = q1_c33[1:0];
  assign qM1_c33 = {q1_c33[2], 1'b0};
  assign qP_c33 = {qP28_c33, qP27_c33, qP26_c33, qP25_c33, qP24_c33, qP23_c33, qP22_c33, qP21_c33, qP20_c33, qP19_c33, qP18_c33, qP17_c33, qP16_c33, qP15_c33, qP14_c33, qP13_c33, qP12_c33, qP11_c33, qP10_c33, qP9_c33, qP8_c33, qP7_c33, qP6_c33, qP5_c33, qP4_c33, qP3_c33, qP2_c33, qP1_c33};
  assign qM_c34 = {qM28_c34[0], qM27_c34, qM26_c34, qM25_c34, qM24_c34, qM23_c34, qM22_c34, qM21_c34, qM20_c34, qM19_c34, qM18_c34, qM17_c34, qM16_c34, qM15_c34, qM14_c34, qM13_c34, qM12_c34, qM11_c34, qM10_c34, qM9_c34, qM8_c34, qM7_c34, qM6_c34, qM5_c34, qM4_c34, qM3_c34, qM2_c34, qM1_c34, qM0_c34};
  assign quotient_c35 = qP_c35 - qM_c35;
  // We need a mR in (0, -wf-2) format: 1+wF fraction bits, 1 round bit, and 1 guard bit for the normalisation,
  // quotient is the truncation of the exact quotient to at least 2^(-wF-2) bits
  // now discarding its possible known MSB zeroes, and dropping the possible extra LSB bit (due to radix 4)
  assign mR_c35 = quotient_c35[54:0];
  // normalisation
  assign fRnorm_c35 = (mR_c35[54] == 1'b1) ? mR_c35[53:1] : mR_c35[52:0];  // now fRnorm is a (-1, -wF-1) fraction
  assign round_c35 = fRnorm_c35[0];
  assign expR1_c36 = expR0_c36 + ({3'b000, {9{1'b1}}, mR_c36[54]});  // add back bias
  // final rounding
  assign expfrac_c36 = {expR1_c36, fRnorm_c36[52:1]};
  assign expfracR_c36 = expfrac_c36 + ({64'b0, round_c36});
  assign exnR_c36 = (expfracR_c36[64] == 1'b1) ? 2'b00 : (expfracR_c36[64:63] == 2'b01) ? 2'b10 : 2'b01;  // 00, normal case
  assign exnRfinal_c36 = (exnR0_c36 == 2'b01) ? exnR_c36 : exnR0_c36;
  assign R = {exnRfinal_c36, sR_c36, expfracR_c36[62:0]};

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
      betaw27_c2 <= betaw27_c1;
      q27_c2 <= q27_c1;
      absq27D_c2 <= absq27D_c1;
      qP28_c2 <= qP28_c1;
      qM28_c2 <= qM28_c1;
      qP27_c2 <= qP27_c1;
      qM27_c2 <= qM27_c1;
    end
    if (ce_3) begin
      expR0_c3 <= expR0_c2;
      sR_c3 <= sR_c2;
      exnR0_c3 <= exnR0_c2;
      D_c3 <= D_c2;
      betaw26_c3 <= betaw26_c2;
      q26_c3 <= q26_c2;
      absq26D_c3 <= absq26D_c2;
      qP28_c3 <= qP28_c2;
      qM28_c3 <= qM28_c2;
      qP27_c3 <= qP27_c2;
      qM27_c3 <= qM27_c2;
      qP26_c3 <= qP26_c2;
      qM26_c3 <= qM26_c2;
    end
    if (ce_4) begin
      expR0_c4 <= expR0_c3;
      sR_c4 <= sR_c3;
      exnR0_c4 <= exnR0_c3;
      D_c4 <= D_c3;
      betaw25_c4 <= betaw25_c3;
      q25_copy8_c4 <= q25_copy8_c3;
      qP28_c4 <= qP28_c3;
      qM28_c4 <= qM28_c3;
      qP27_c4 <= qP27_c3;
      qM27_c4 <= qM27_c3;
      qP26_c4 <= qP26_c3;
      qM26_c4 <= qM26_c3;
    end
    if (ce_5) begin
      expR0_c5 <= expR0_c4;
      sR_c5 <= sR_c4;
      exnR0_c5 <= exnR0_c4;
      D_c5 <= D_c4;
      betaw24_c5 <= betaw24_c4;
      q24_copy9_c5 <= q24_copy9_c4;
      qP28_c5 <= qP28_c4;
      qM28_c5 <= qM28_c4;
      qP27_c5 <= qP27_c4;
      qM27_c5 <= qM27_c4;
      qP26_c5 <= qP26_c4;
      qM26_c5 <= qM26_c4;
      qP25_c5 <= qP25_c4;
      qM25_c5 <= qM25_c4;
    end
    if (ce_6) begin
      expR0_c6 <= expR0_c5;
      sR_c6 <= sR_c5;
      exnR0_c6 <= exnR0_c5;
      D_c6 <= D_c5;
      betaw24_c6 <= betaw24_c5;
      q24_c6 <= q24_c5;
      absq24D_c6 <= absq24D_c5;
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
    end
    if (ce_7) begin
      expR0_c7 <= expR0_c6;
      sR_c7 <= sR_c6;
      exnR0_c7 <= exnR0_c6;
      D_c7 <= D_c6;
      betaw23_c7 <= betaw23_c6;
      q23_c7 <= q23_c6;
      absq23D_c7 <= absq23D_c6;
      qP28_c7 <= qP28_c6;
      qM28_c7 <= qM28_c6;
      qP27_c7 <= qP27_c6;
      qM27_c7 <= qM27_c6;
      qP26_c7 <= qP26_c6;
      qM26_c7 <= qM26_c6;
      qP25_c7 <= qP25_c6;
      qM25_c7 <= qM25_c6;
      qP24_c7 <= qP24_c6;
      qM24_c7 <= qM24_c6;
      qP23_c7 <= qP23_c6;
      qM23_c7 <= qM23_c6;
    end
    if (ce_8) begin
      expR0_c8 <= expR0_c7;
      sR_c8 <= sR_c7;
      exnR0_c8 <= exnR0_c7;
      D_c8 <= D_c7;
      betaw22_c8 <= betaw22_c7;
      q22_c8 <= q22_c7;
      absq22D_c8 <= absq22D_c7;
      qP28_c8 <= qP28_c7;
      qM28_c8 <= qM28_c7;
      qP27_c8 <= qP27_c7;
      qM27_c8 <= qM27_c7;
      qP26_c8 <= qP26_c7;
      qM26_c8 <= qM26_c7;
      qP25_c8 <= qP25_c7;
      qM25_c8 <= qM25_c7;
      qP24_c8 <= qP24_c7;
      qM24_c8 <= qM24_c7;
      qP23_c8 <= qP23_c7;
      qM23_c8 <= qM23_c7;
      qP22_c8 <= qP22_c7;
      qM22_c8 <= qM22_c7;
    end
    if (ce_9) begin
      expR0_c9 <= expR0_c8;
      sR_c9 <= sR_c8;
      exnR0_c9 <= exnR0_c8;
      D_c9 <= D_c8;
      betaw21_c9 <= betaw21_c8;
      q21_copy12_c9 <= q21_copy12_c8;
      qP28_c9 <= qP28_c8;
      qM28_c9 <= qM28_c8;
      qP27_c9 <= qP27_c8;
      qM27_c9 <= qM27_c8;
      qP26_c9 <= qP26_c8;
      qM26_c9 <= qM26_c8;
      qP25_c9 <= qP25_c8;
      qM25_c9 <= qM25_c8;
      qP24_c9 <= qP24_c8;
      qM24_c9 <= qM24_c8;
      qP23_c9 <= qP23_c8;
      qM23_c9 <= qM23_c8;
      qP22_c9 <= qP22_c8;
      qM22_c9 <= qM22_c8;
    end
    if (ce_10) begin
      expR0_c10 <= expR0_c9;
      sR_c10 <= sR_c9;
      exnR0_c10 <= exnR0_c9;
      D_c10 <= D_c9;
      betaw20_c10 <= betaw20_c9;
      q20_copy13_c10 <= q20_copy13_c9;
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
      qP23_c10 <= qP23_c9;
      qM23_c10 <= qM23_c9;
      qP22_c10 <= qP22_c9;
      qM22_c10 <= qM22_c9;
      qP21_c10 <= qP21_c9;
      qM21_c10 <= qM21_c9;
    end
    if (ce_11) begin
      expR0_c11 <= expR0_c10;
      sR_c11 <= sR_c10;
      exnR0_c11 <= exnR0_c10;
      D_c11 <= D_c10;
      betaw20_c11 <= betaw20_c10;
      q20_c11 <= q20_c10;
      absq20D_c11 <= absq20D_c10;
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
      qP23_c11 <= qP23_c10;
      qM23_c11 <= qM23_c10;
      qP22_c11 <= qP22_c10;
      qM22_c11 <= qM22_c10;
      qP21_c11 <= qP21_c10;
      qM21_c11 <= qM21_c10;
      qP20_c11 <= qP20_c10;
      qM20_c11 <= qM20_c10;
    end
    if (ce_12) begin
      expR0_c12 <= expR0_c11;
      sR_c12 <= sR_c11;
      exnR0_c12 <= exnR0_c11;
      D_c12 <= D_c11;
      betaw19_c12 <= betaw19_c11;
      q19_c12 <= q19_c11;
      absq19D_c12 <= absq19D_c11;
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
      qP22_c12 <= qP22_c11;
      qM22_c12 <= qM22_c11;
      qP21_c12 <= qP21_c11;
      qM21_c12 <= qM21_c11;
      qP20_c12 <= qP20_c11;
      qM20_c12 <= qM20_c11;
      qP19_c12 <= qP19_c11;
      qM19_c12 <= qM19_c11;
    end
    if (ce_13) begin
      expR0_c13 <= expR0_c12;
      sR_c13 <= sR_c12;
      exnR0_c13 <= exnR0_c12;
      D_c13 <= D_c12;
      betaw18_c13 <= betaw18_c12;
      q18_c13 <= q18_c12;
      absq18D_c13 <= absq18D_c12;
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
      qP22_c13 <= qP22_c12;
      qM22_c13 <= qM22_c12;
      qP21_c13 <= qP21_c12;
      qM21_c13 <= qM21_c12;
      qP20_c13 <= qP20_c12;
      qM20_c13 <= qM20_c12;
      qP19_c13 <= qP19_c12;
      qM19_c13 <= qM19_c12;
      qP18_c13 <= qP18_c12;
      qM18_c13 <= qM18_c12;
    end
    if (ce_14) begin
      expR0_c14 <= expR0_c13;
      sR_c14 <= sR_c13;
      exnR0_c14 <= exnR0_c13;
      D_c14 <= D_c13;
      betaw17_c14 <= betaw17_c13;
      q17_copy16_c14 <= q17_copy16_c13;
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
      qP21_c14 <= qP21_c13;
      qM21_c14 <= qM21_c13;
      qP20_c14 <= qP20_c13;
      qM20_c14 <= qM20_c13;
      qP19_c14 <= qP19_c13;
      qM19_c14 <= qM19_c13;
      qP18_c14 <= qP18_c13;
      qM18_c14 <= qM18_c13;
    end
    if (ce_15) begin
      expR0_c15 <= expR0_c14;
      sR_c15 <= sR_c14;
      exnR0_c15 <= exnR0_c14;
      D_c15 <= D_c14;
      betaw16_c15 <= betaw16_c14;
      q16_copy17_c15 <= q16_copy17_c14;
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
      qP21_c15 <= qP21_c14;
      qM21_c15 <= qM21_c14;
      qP20_c15 <= qP20_c14;
      qM20_c15 <= qM20_c14;
      qP19_c15 <= qP19_c14;
      qM19_c15 <= qM19_c14;
      qP18_c15 <= qP18_c14;
      qM18_c15 <= qM18_c14;
      qP17_c15 <= qP17_c14;
      qM17_c15 <= qM17_c14;
    end
    if (ce_16) begin
      expR0_c16 <= expR0_c15;
      sR_c16 <= sR_c15;
      exnR0_c16 <= exnR0_c15;
      D_c16 <= D_c15;
      betaw16_c16 <= betaw16_c15;
      q16_c16 <= q16_c15;
      absq16D_c16 <= absq16D_c15;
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
      qP20_c16 <= qP20_c15;
      qM20_c16 <= qM20_c15;
      qP19_c16 <= qP19_c15;
      qM19_c16 <= qM19_c15;
      qP18_c16 <= qP18_c15;
      qM18_c16 <= qM18_c15;
      qP17_c16 <= qP17_c15;
      qM17_c16 <= qM17_c15;
      qP16_c16 <= qP16_c15;
      qM16_c16 <= qM16_c15;
    end
    if (ce_17) begin
      expR0_c17 <= expR0_c16;
      sR_c17 <= sR_c16;
      exnR0_c17 <= exnR0_c16;
      D_c17 <= D_c16;
      betaw15_c17 <= betaw15_c16;
      q15_c17 <= q15_c16;
      absq15D_c17 <= absq15D_c16;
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
      qP20_c17 <= qP20_c16;
      qM20_c17 <= qM20_c16;
      qP19_c17 <= qP19_c16;
      qM19_c17 <= qM19_c16;
      qP18_c17 <= qP18_c16;
      qM18_c17 <= qM18_c16;
      qP17_c17 <= qP17_c16;
      qM17_c17 <= qM17_c16;
      qP16_c17 <= qP16_c16;
      qM16_c17 <= qM16_c16;
      qP15_c17 <= qP15_c16;
      qM15_c17 <= qM15_c16;
    end
    if (ce_18) begin
      expR0_c18 <= expR0_c17;
      sR_c18 <= sR_c17;
      exnR0_c18 <= exnR0_c17;
      D_c18 <= D_c17;
      betaw14_c18 <= betaw14_c17;
      q14_c18 <= q14_c17;
      absq14D_c18 <= absq14D_c17;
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
      qP19_c18 <= qP19_c17;
      qM19_c18 <= qM19_c17;
      qP18_c18 <= qP18_c17;
      qM18_c18 <= qM18_c17;
      qP17_c18 <= qP17_c17;
      qM17_c18 <= qM17_c17;
      qP16_c18 <= qP16_c17;
      qM16_c18 <= qM16_c17;
      qP15_c18 <= qP15_c17;
      qM15_c18 <= qM15_c17;
      qP14_c18 <= qP14_c17;
      qM14_c18 <= qM14_c17;
    end
    if (ce_19) begin
      expR0_c19 <= expR0_c18;
      sR_c19 <= sR_c18;
      exnR0_c19 <= exnR0_c18;
      D_c19 <= D_c18;
      betaw13_c19 <= betaw13_c18;
      q13_c19 <= q13_c18;
      absq13D_c19 <= absq13D_c18;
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
      qP19_c19 <= qP19_c18;
      qM19_c19 <= qM19_c18;
      qP18_c19 <= qP18_c18;
      qM18_c19 <= qM18_c18;
      qP17_c19 <= qP17_c18;
      qM17_c19 <= qM17_c18;
      qP16_c19 <= qP16_c18;
      qM16_c19 <= qM16_c18;
      qP15_c19 <= qP15_c18;
      qM15_c19 <= qM15_c18;
      qP14_c19 <= qP14_c18;
      qM14_c19 <= qM14_c18;
      qP13_c19 <= qP13_c18;
      qM13_c19 <= qM13_c18;
    end
    if (ce_20) begin
      expR0_c20 <= expR0_c19;
      sR_c20 <= sR_c19;
      exnR0_c20 <= exnR0_c19;
      D_c20 <= D_c19;
      betaw12_c20 <= betaw12_c19;
      q12_copy21_c20 <= q12_copy21_c19;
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
      qP18_c20 <= qP18_c19;
      qM18_c20 <= qM18_c19;
      qP17_c20 <= qP17_c19;
      qM17_c20 <= qM17_c19;
      qP16_c20 <= qP16_c19;
      qM16_c20 <= qM16_c19;
      qP15_c20 <= qP15_c19;
      qM15_c20 <= qM15_c19;
      qP14_c20 <= qP14_c19;
      qM14_c20 <= qM14_c19;
      qP13_c20 <= qP13_c19;
      qM13_c20 <= qM13_c19;
    end
    if (ce_21) begin
      expR0_c21 <= expR0_c20;
      sR_c21 <= sR_c20;
      exnR0_c21 <= exnR0_c20;
      D_c21 <= D_c20;
      betaw12_c21 <= betaw12_c20;
      q12_c21 <= q12_c20;
      absq12D_c21 <= absq12D_c20;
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
      qP18_c21 <= qP18_c20;
      qM18_c21 <= qM18_c20;
      qP17_c21 <= qP17_c20;
      qM17_c21 <= qM17_c20;
      qP16_c21 <= qP16_c20;
      qM16_c21 <= qM16_c20;
      qP15_c21 <= qP15_c20;
      qM15_c21 <= qM15_c20;
      qP14_c21 <= qP14_c20;
      qM14_c21 <= qM14_c20;
      qP13_c21 <= qP13_c20;
      qM13_c21 <= qM13_c20;
      qP12_c21 <= qP12_c20;
      qM12_c21 <= qM12_c20;
    end
    if (ce_22) begin
      expR0_c22 <= expR0_c21;
      sR_c22 <= sR_c21;
      exnR0_c22 <= exnR0_c21;
      D_c22 <= D_c21;
      betaw11_c22 <= betaw11_c21;
      q11_c22 <= q11_c21;
      absq11D_c22 <= absq11D_c21;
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
      qP18_c22 <= qP18_c21;
      qM18_c22 <= qM18_c21;
      qP17_c22 <= qP17_c21;
      qM17_c22 <= qM17_c21;
      qP16_c22 <= qP16_c21;
      qM16_c22 <= qM16_c21;
      qP15_c22 <= qP15_c21;
      qM15_c22 <= qM15_c21;
      qP14_c22 <= qP14_c21;
      qM14_c22 <= qM14_c21;
      qP13_c22 <= qP13_c21;
      qM13_c22 <= qM13_c21;
      qP12_c22 <= qP12_c21;
      qM12_c22 <= qM12_c21;
      qP11_c22 <= qP11_c21;
      qM11_c22 <= qM11_c21;
    end
    if (ce_23) begin
      expR0_c23 <= expR0_c22;
      sR_c23 <= sR_c22;
      exnR0_c23 <= exnR0_c22;
      D_c23 <= D_c22;
      betaw10_c23 <= betaw10_c22;
      q10_c23 <= q10_c22;
      absq10D_c23 <= absq10D_c22;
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
      qP17_c23 <= qP17_c22;
      qM17_c23 <= qM17_c22;
      qP16_c23 <= qP16_c22;
      qM16_c23 <= qM16_c22;
      qP15_c23 <= qP15_c22;
      qM15_c23 <= qM15_c22;
      qP14_c23 <= qP14_c22;
      qM14_c23 <= qM14_c22;
      qP13_c23 <= qP13_c22;
      qM13_c23 <= qM13_c22;
      qP12_c23 <= qP12_c22;
      qM12_c23 <= qM12_c22;
      qP11_c23 <= qP11_c22;
      qM11_c23 <= qM11_c22;
      qP10_c23 <= qP10_c22;
      qM10_c23 <= qM10_c22;
    end
    if (ce_24) begin
      expR0_c24 <= expR0_c23;
      sR_c24 <= sR_c23;
      exnR0_c24 <= exnR0_c23;
      D_c24 <= D_c23;
      betaw9_c24 <= betaw9_c23;
      q9_c24 <= q9_c23;
      absq9D_c24 <= absq9D_c23;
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
      qP17_c24 <= qP17_c23;
      qM17_c24 <= qM17_c23;
      qP16_c24 <= qP16_c23;
      qM16_c24 <= qM16_c23;
      qP15_c24 <= qP15_c23;
      qM15_c24 <= qM15_c23;
      qP14_c24 <= qP14_c23;
      qM14_c24 <= qM14_c23;
      qP13_c24 <= qP13_c23;
      qM13_c24 <= qM13_c23;
      qP12_c24 <= qP12_c23;
      qM12_c24 <= qM12_c23;
      qP11_c24 <= qP11_c23;
      qM11_c24 <= qM11_c23;
      qP10_c24 <= qP10_c23;
      qM10_c24 <= qM10_c23;
      qP9_c24 <= qP9_c23;
      qM9_c24 <= qM9_c23;
    end
    if (ce_25) begin
      expR0_c25 <= expR0_c24;
      sR_c25 <= sR_c24;
      exnR0_c25 <= exnR0_c24;
      D_c25 <= D_c24;
      betaw8_c25 <= betaw8_c24;
      q8_copy25_c25 <= q8_copy25_c24;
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
      qP16_c25 <= qP16_c24;
      qM16_c25 <= qM16_c24;
      qP15_c25 <= qP15_c24;
      qM15_c25 <= qM15_c24;
      qP14_c25 <= qP14_c24;
      qM14_c25 <= qM14_c24;
      qP13_c25 <= qP13_c24;
      qM13_c25 <= qM13_c24;
      qP12_c25 <= qP12_c24;
      qM12_c25 <= qM12_c24;
      qP11_c25 <= qP11_c24;
      qM11_c25 <= qM11_c24;
      qP10_c25 <= qP10_c24;
      qM10_c25 <= qM10_c24;
      qP9_c25 <= qP9_c24;
      qM9_c25 <= qM9_c24;
    end
    if (ce_26) begin
      expR0_c26 <= expR0_c25;
      sR_c26 <= sR_c25;
      exnR0_c26 <= exnR0_c25;
      D_c26 <= D_c25;
      betaw8_c26 <= betaw8_c25;
      q8_c26 <= q8_c25;
      absq8D_c26 <= absq8D_c25;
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
      qP16_c26 <= qP16_c25;
      qM16_c26 <= qM16_c25;
      qP15_c26 <= qP15_c25;
      qM15_c26 <= qM15_c25;
      qP14_c26 <= qP14_c25;
      qM14_c26 <= qM14_c25;
      qP13_c26 <= qP13_c25;
      qM13_c26 <= qM13_c25;
      qP12_c26 <= qP12_c25;
      qM12_c26 <= qM12_c25;
      qP11_c26 <= qP11_c25;
      qM11_c26 <= qM11_c25;
      qP10_c26 <= qP10_c25;
      qM10_c26 <= qM10_c25;
      qP9_c26 <= qP9_c25;
      qM9_c26 <= qM9_c25;
      qP8_c26 <= qP8_c25;
      qM8_c26 <= qM8_c25;
    end
    if (ce_27) begin
      expR0_c27 <= expR0_c26;
      sR_c27 <= sR_c26;
      exnR0_c27 <= exnR0_c26;
      D_c27 <= D_c26;
      betaw7_c27 <= betaw7_c26;
      q7_c27 <= q7_c26;
      absq7D_c27 <= absq7D_c26;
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
      qP15_c27 <= qP15_c26;
      qM15_c27 <= qM15_c26;
      qP14_c27 <= qP14_c26;
      qM14_c27 <= qM14_c26;
      qP13_c27 <= qP13_c26;
      qM13_c27 <= qM13_c26;
      qP12_c27 <= qP12_c26;
      qM12_c27 <= qM12_c26;
      qP11_c27 <= qP11_c26;
      qM11_c27 <= qM11_c26;
      qP10_c27 <= qP10_c26;
      qM10_c27 <= qM10_c26;
      qP9_c27 <= qP9_c26;
      qM9_c27 <= qM9_c26;
      qP8_c27 <= qP8_c26;
      qM8_c27 <= qM8_c26;
      qP7_c27 <= qP7_c26;
      qM7_c27 <= qM7_c26;
    end
    if (ce_28) begin
      expR0_c28 <= expR0_c27;
      sR_c28 <= sR_c27;
      exnR0_c28 <= exnR0_c27;
      D_c28 <= D_c27;
      betaw6_c28 <= betaw6_c27;
      q6_c28 <= q6_c27;
      absq6D_c28 <= absq6D_c27;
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
      qP15_c28 <= qP15_c27;
      qM15_c28 <= qM15_c27;
      qP14_c28 <= qP14_c27;
      qM14_c28 <= qM14_c27;
      qP13_c28 <= qP13_c27;
      qM13_c28 <= qM13_c27;
      qP12_c28 <= qP12_c27;
      qM12_c28 <= qM12_c27;
      qP11_c28 <= qP11_c27;
      qM11_c28 <= qM11_c27;
      qP10_c28 <= qP10_c27;
      qM10_c28 <= qM10_c27;
      qP9_c28 <= qP9_c27;
      qM9_c28 <= qM9_c27;
      qP8_c28 <= qP8_c27;
      qM8_c28 <= qM8_c27;
      qP7_c28 <= qP7_c27;
      qM7_c28 <= qM7_c27;
      qP6_c28 <= qP6_c27;
      qM6_c28 <= qM6_c27;
    end
    if (ce_29) begin
      expR0_c29 <= expR0_c28;
      sR_c29 <= sR_c28;
      exnR0_c29 <= exnR0_c28;
      D_c29 <= D_c28;
      betaw5_c29 <= betaw5_c28;
      q5_c29 <= q5_c28;
      absq5D_c29 <= absq5D_c28;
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
      qP14_c29 <= qP14_c28;
      qM14_c29 <= qM14_c28;
      qP13_c29 <= qP13_c28;
      qM13_c29 <= qM13_c28;
      qP12_c29 <= qP12_c28;
      qM12_c29 <= qM12_c28;
      qP11_c29 <= qP11_c28;
      qM11_c29 <= qM11_c28;
      qP10_c29 <= qP10_c28;
      qM10_c29 <= qM10_c28;
      qP9_c29 <= qP9_c28;
      qM9_c29 <= qM9_c28;
      qP8_c29 <= qP8_c28;
      qM8_c29 <= qM8_c28;
      qP7_c29 <= qP7_c28;
      qM7_c29 <= qM7_c28;
      qP6_c29 <= qP6_c28;
      qM6_c29 <= qM6_c28;
      qP5_c29 <= qP5_c28;
      qM5_c29 <= qM5_c28;
    end
    if (ce_30) begin
      expR0_c30 <= expR0_c29;
      sR_c30 <= sR_c29;
      exnR0_c30 <= exnR0_c29;
      D_c30 <= D_c29;
      betaw4_c30 <= betaw4_c29;
      q4_copy29_c30 <= q4_copy29_c29;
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
      qP14_c30 <= qP14_c29;
      qM14_c30 <= qM14_c29;
      qP13_c30 <= qP13_c29;
      qM13_c30 <= qM13_c29;
      qP12_c30 <= qP12_c29;
      qM12_c30 <= qM12_c29;
      qP11_c30 <= qP11_c29;
      qM11_c30 <= qM11_c29;
      qP10_c30 <= qP10_c29;
      qM10_c30 <= qM10_c29;
      qP9_c30 <= qP9_c29;
      qM9_c30 <= qM9_c29;
      qP8_c30 <= qP8_c29;
      qM8_c30 <= qM8_c29;
      qP7_c30 <= qP7_c29;
      qM7_c30 <= qM7_c29;
      qP6_c30 <= qP6_c29;
      qM6_c30 <= qM6_c29;
      qP5_c30 <= qP5_c29;
      qM5_c30 <= qM5_c29;
    end
    if (ce_31) begin
      expR0_c31 <= expR0_c30;
      sR_c31 <= sR_c30;
      exnR0_c31 <= exnR0_c30;
      D_c31 <= D_c30;
      betaw4_c31 <= betaw4_c30;
      q4_c31 <= q4_c30;
      absq4D_c31 <= absq4D_c30;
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
      qP13_c31 <= qP13_c30;
      qM13_c31 <= qM13_c30;
      qP12_c31 <= qP12_c30;
      qM12_c31 <= qM12_c30;
      qP11_c31 <= qP11_c30;
      qM11_c31 <= qM11_c30;
      qP10_c31 <= qP10_c30;
      qM10_c31 <= qM10_c30;
      qP9_c31 <= qP9_c30;
      qM9_c31 <= qM9_c30;
      qP8_c31 <= qP8_c30;
      qM8_c31 <= qM8_c30;
      qP7_c31 <= qP7_c30;
      qM7_c31 <= qM7_c30;
      qP6_c31 <= qP6_c30;
      qM6_c31 <= qM6_c30;
      qP5_c31 <= qP5_c30;
      qM5_c31 <= qM5_c30;
      qP4_c31 <= qP4_c30;
      qM4_c31 <= qM4_c30;
    end
    if (ce_32) begin
      expR0_c32 <= expR0_c31;
      sR_c32 <= sR_c31;
      exnR0_c32 <= exnR0_c31;
      D_c32 <= D_c31;
      betaw3_c32 <= betaw3_c31;
      q3_c32 <= q3_c31;
      absq3D_c32 <= absq3D_c31;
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
      qP13_c32 <= qP13_c31;
      qM13_c32 <= qM13_c31;
      qP12_c32 <= qP12_c31;
      qM12_c32 <= qM12_c31;
      qP11_c32 <= qP11_c31;
      qM11_c32 <= qM11_c31;
      qP10_c32 <= qP10_c31;
      qM10_c32 <= qM10_c31;
      qP9_c32 <= qP9_c31;
      qM9_c32 <= qM9_c31;
      qP8_c32 <= qP8_c31;
      qM8_c32 <= qM8_c31;
      qP7_c32 <= qP7_c31;
      qM7_c32 <= qM7_c31;
      qP6_c32 <= qP6_c31;
      qM6_c32 <= qM6_c31;
      qP5_c32 <= qP5_c31;
      qM5_c32 <= qM5_c31;
      qP4_c32 <= qP4_c31;
      qM4_c32 <= qM4_c31;
      qP3_c32 <= qP3_c31;
      qM3_c32 <= qM3_c31;
    end
    if (ce_33) begin
      expR0_c33 <= expR0_c32;
      sR_c33 <= sR_c32;
      exnR0_c33 <= exnR0_c32;
      D_c33 <= D_c32;
      betaw2_c33 <= betaw2_c32;
      q2_c33 <= q2_c32;
      absq2D_c33 <= absq2D_c32;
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
      qP12_c33 <= qP12_c32;
      qM12_c33 <= qM12_c32;
      qP11_c33 <= qP11_c32;
      qM11_c33 <= qM11_c32;
      qP10_c33 <= qP10_c32;
      qM10_c33 <= qM10_c32;
      qP9_c33 <= qP9_c32;
      qM9_c33 <= qM9_c32;
      qP8_c33 <= qP8_c32;
      qM8_c33 <= qM8_c32;
      qP7_c33 <= qP7_c32;
      qM7_c33 <= qM7_c32;
      qP6_c33 <= qP6_c32;
      qM6_c33 <= qM6_c32;
      qP5_c33 <= qP5_c32;
      qM5_c33 <= qM5_c32;
      qP4_c33 <= qP4_c32;
      qM4_c33 <= qM4_c32;
      qP3_c33 <= qP3_c32;
      qM3_c33 <= qM3_c32;
      qP2_c33 <= qP2_c32;
      qM2_c33 <= qM2_c32;
    end
    if (ce_34) begin
      expR0_c34 <= expR0_c33;
      sR_c34 <= sR_c33;
      exnR0_c34 <= exnR0_c33;
      betaw1_c34 <= betaw1_c33;
      q1_c34 <= q1_c33;
      absq1D_c34 <= absq1D_c33;
      qM28_c34 <= qM28_c33;
      qM27_c34 <= qM27_c33;
      qM26_c34 <= qM26_c33;
      qM25_c34 <= qM25_c33;
      qM24_c34 <= qM24_c33;
      qM23_c34 <= qM23_c33;
      qM22_c34 <= qM22_c33;
      qM21_c34 <= qM21_c33;
      qM20_c34 <= qM20_c33;
      qM19_c34 <= qM19_c33;
      qM18_c34 <= qM18_c33;
      qM17_c34 <= qM17_c33;
      qM16_c34 <= qM16_c33;
      qM15_c34 <= qM15_c33;
      qM14_c34 <= qM14_c33;
      qM13_c34 <= qM13_c33;
      qM12_c34 <= qM12_c33;
      qM11_c34 <= qM11_c33;
      qM10_c34 <= qM10_c33;
      qM9_c34 <= qM9_c33;
      qM8_c34 <= qM8_c33;
      qM7_c34 <= qM7_c33;
      qM6_c34 <= qM6_c33;
      qM5_c34 <= qM5_c33;
      qM4_c34 <= qM4_c33;
      qM3_c34 <= qM3_c33;
      qM2_c34 <= qM2_c33;
      qM1_c34 <= qM1_c33;
      qP_c34 <= qP_c33;
    end
    if (ce_35) begin
      expR0_c35 <= expR0_c34;
      sR_c35 <= sR_c34;
      exnR0_c35 <= exnR0_c34;
      qP_c35 <= qP_c34;
      qM_c35 <= qM_c34;
    end
    if (ce_36) begin
      expR0_c36 <= expR0_c35;
      sR_c36 <= sR_c35;
      exnR0_c36 <= exnR0_c35;
      mR_c36 <= mR_c35;
      fRnorm_c36 <= fRnorm_c35;
      round_c36 <= round_c35;
    end
  end
endmodule
