`timescale 1ns/1ps
// FloPoCo's double-precision divider of the VHDL route, 20 stages
// (FloatingPointDivider_64_6_859333 and the entities it instantiates,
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
// digits. Pipeline depth 20 cycles (FloPoCo's target: Kintex7 at 300 MHz).
// FloPoCo operator by Maxime Christ, Florent de Dinechin (2015).
module FloatingPointDivider_64_6_859333 (
  input clk, input ce_1, input ce_2, input ce_3, input ce_4, input ce_5, input ce_6, input ce_7, input ce_8, input ce_9, input ce_10, input ce_11, input ce_12, input ce_13, input ce_14, input ce_15, input ce_16, input ce_17, input ce_18, input ce_19, input ce_20,
  input [65:0] X,
  input [65:0] Y,
  output [65:0] R
);
  wire [52:0] fX_c0;
  wire [52:0] fY_c0;
  wire [12:0] expR0_c0;
  reg [12:0] expR0_c1, expR0_c2, expR0_c3, expR0_c4, expR0_c5, expR0_c6, expR0_c7, expR0_c8, expR0_c9, expR0_c10, expR0_c11, expR0_c12, expR0_c13, expR0_c14, expR0_c15, expR0_c16, expR0_c17, expR0_c18, expR0_c19, expR0_c20;
  wire sR_c0;
  reg sR_c1, sR_c2, sR_c3, sR_c4, sR_c5, sR_c6, sR_c7, sR_c8, sR_c9, sR_c10, sR_c11, sR_c12, sR_c13, sR_c14, sR_c15, sR_c16, sR_c17, sR_c18, sR_c19, sR_c20;
  wire [3:0] exnXY_c0;
  reg [1:0] exnR0_c0, exnR0_c1, exnR0_c2, exnR0_c3, exnR0_c4, exnR0_c5, exnR0_c6, exnR0_c7, exnR0_c8, exnR0_c9, exnR0_c10, exnR0_c11, exnR0_c12, exnR0_c13, exnR0_c14, exnR0_c15, exnR0_c16, exnR0_c17, exnR0_c18, exnR0_c19, exnR0_c20;
  wire [52:0] D_c0;
  reg [52:0] D_c1, D_c2, D_c3, D_c4, D_c5, D_c6, D_c7, D_c8, D_c9, D_c10, D_c11, D_c12, D_c13, D_c14, D_c15, D_c16, D_c17, D_c18, D_c19;
  wire [53:0] psX_c0;
  wire [55:0] betaw28_c0;
  wire [8:0] sel28_c0;
  wire [2:0] q28_c0;
  wire [2:0] q28_copy5_c0;
  reg [55:0] absq28D_c0;
  wire [55:0] w27_c0;
  wire [55:0] betaw27_c0;
  reg [55:0] betaw27_c1;
  wire [8:0] sel27_c0;
  wire [2:0] q27_c0;
  reg [2:0] q27_c1;
  wire [2:0] q27_copy6_c0;
  reg [55:0] absq27D_c0, absq27D_c1;
  wire [55:0] w26_c1;
  wire [55:0] betaw26_c1;
  reg [55:0] betaw26_c2;
  wire [8:0] sel26_c1;
  wire [2:0] q26_c1;
  reg [2:0] q26_c2;
  wire [2:0] q26_copy7_c1;
  reg [55:0] absq26D_c1, absq26D_c2;
  wire [55:0] w25_c2;
  wire [55:0] betaw25_c2;
  wire [8:0] sel25_c2;
  wire [2:0] q25_c2;
  wire [2:0] q25_copy8_c2;
  reg [55:0] absq25D_c2;
  wire [55:0] w24_c2;
  wire [55:0] betaw24_c2;
  reg [55:0] betaw24_c3;
  wire [8:0] sel24_c2;
  wire [2:0] q24_c3;
  wire [2:0] q24_copy9_c2;
  reg [2:0] q24_copy9_c3;
  reg [55:0] absq24D_c3;
  wire [55:0] w23_c3;
  wire [55:0] betaw23_c3;
  reg [55:0] betaw23_c4;
  wire [8:0] sel23_c3;
  wire [2:0] q23_c3;
  reg [2:0] q23_c4;
  wire [2:0] q23_copy10_c3;
  reg [55:0] absq23D_c3, absq23D_c4;
  wire [55:0] w22_c4;
  wire [55:0] betaw22_c4;
  wire [8:0] sel22_c4;
  wire [2:0] q22_c4;
  wire [2:0] q22_copy11_c4;
  reg [55:0] absq22D_c4;
  wire [55:0] w21_c4;
  wire [55:0] betaw21_c4;
  reg [55:0] betaw21_c5;
  wire [8:0] sel21_c4;
  wire [2:0] q21_c5;
  wire [2:0] q21_copy12_c4;
  reg [2:0] q21_copy12_c5;
  reg [55:0] absq21D_c5;
  wire [55:0] w20_c5;
  wire [55:0] betaw20_c5;
  reg [55:0] betaw20_c6;
  wire [8:0] sel20_c5;
  wire [2:0] q20_c5;
  reg [2:0] q20_c6;
  wire [2:0] q20_copy13_c5;
  reg [55:0] absq20D_c5, absq20D_c6;
  wire [55:0] w19_c6;
  wire [55:0] betaw19_c6;
  reg [55:0] betaw19_c7;
  wire [8:0] sel19_c6;
  wire [2:0] q19_c6;
  reg [2:0] q19_c7;
  wire [2:0] q19_copy14_c6;
  reg [55:0] absq19D_c6, absq19D_c7;
  wire [55:0] w18_c7;
  wire [55:0] betaw18_c7;
  wire [8:0] sel18_c7;
  wire [2:0] q18_c7;
  wire [2:0] q18_copy15_c7;
  reg [55:0] absq18D_c7;
  wire [55:0] w17_c7;
  wire [55:0] betaw17_c7;
  reg [55:0] betaw17_c8;
  wire [8:0] sel17_c7;
  wire [2:0] q17_c8;
  wire [2:0] q17_copy16_c7;
  reg [2:0] q17_copy16_c8;
  reg [55:0] absq17D_c8;
  wire [55:0] w16_c8;
  wire [55:0] betaw16_c8;
  reg [55:0] betaw16_c9;
  wire [8:0] sel16_c8;
  wire [2:0] q16_c8;
  reg [2:0] q16_c9;
  wire [2:0] q16_copy17_c8;
  reg [55:0] absq16D_c8, absq16D_c9;
  wire [55:0] w15_c9;
  wire [55:0] betaw15_c9;
  wire [8:0] sel15_c9;
  wire [2:0] q15_c9;
  wire [2:0] q15_copy18_c9;
  reg [55:0] absq15D_c9;
  wire [55:0] w14_c9;
  wire [55:0] betaw14_c9;
  reg [55:0] betaw14_c10;
  wire [8:0] sel14_c9;
  wire [2:0] q14_c10;
  wire [2:0] q14_copy19_c9;
  reg [2:0] q14_copy19_c10;
  reg [55:0] absq14D_c10;
  wire [55:0] w13_c10;
  wire [55:0] betaw13_c10;
  reg [55:0] betaw13_c11;
  wire [8:0] sel13_c10;
  wire [2:0] q13_c10;
  reg [2:0] q13_c11;
  wire [2:0] q13_copy20_c10;
  reg [55:0] absq13D_c10, absq13D_c11;
  wire [55:0] w12_c11;
  wire [55:0] betaw12_c11;
  reg [55:0] betaw12_c12;
  wire [8:0] sel12_c11;
  wire [2:0] q12_c11;
  reg [2:0] q12_c12;
  wire [2:0] q12_copy21_c11;
  reg [55:0] absq12D_c11, absq12D_c12;
  wire [55:0] w11_c12;
  wire [55:0] betaw11_c12;
  wire [8:0] sel11_c12;
  wire [2:0] q11_c12;
  wire [2:0] q11_copy22_c12;
  reg [55:0] absq11D_c12;
  wire [55:0] w10_c12;
  wire [55:0] betaw10_c12;
  reg [55:0] betaw10_c13;
  wire [8:0] sel10_c12;
  wire [2:0] q10_c13;
  wire [2:0] q10_copy23_c12;
  reg [2:0] q10_copy23_c13;
  reg [55:0] absq10D_c13;
  wire [55:0] w9_c13;
  wire [55:0] betaw9_c13;
  reg [55:0] betaw9_c14;
  wire [8:0] sel9_c13;
  wire [2:0] q9_c13;
  reg [2:0] q9_c14;
  wire [2:0] q9_copy24_c13;
  reg [55:0] absq9D_c13, absq9D_c14;
  wire [55:0] w8_c14;
  wire [55:0] betaw8_c14;
  wire [8:0] sel8_c14;
  wire [2:0] q8_c14;
  wire [2:0] q8_copy25_c14;
  reg [55:0] absq8D_c14;
  wire [55:0] w7_c14;
  wire [55:0] betaw7_c14;
  reg [55:0] betaw7_c15;
  wire [8:0] sel7_c14;
  wire [2:0] q7_c15;
  wire [2:0] q7_copy26_c14;
  reg [2:0] q7_copy26_c15;
  reg [55:0] absq7D_c15;
  wire [55:0] w6_c15;
  wire [55:0] betaw6_c15;
  reg [55:0] betaw6_c16;
  wire [8:0] sel6_c15;
  wire [2:0] q6_c15;
  reg [2:0] q6_c16;
  wire [2:0] q6_copy27_c15;
  reg [55:0] absq6D_c15, absq6D_c16;
  wire [55:0] w5_c16;
  wire [55:0] betaw5_c16;
  reg [55:0] betaw5_c17;
  wire [8:0] sel5_c16;
  wire [2:0] q5_c16;
  reg [2:0] q5_c17;
  wire [2:0] q5_copy28_c16;
  reg [55:0] absq5D_c16, absq5D_c17;
  wire [55:0] w4_c17;
  wire [55:0] betaw4_c17;
  wire [8:0] sel4_c17;
  wire [2:0] q4_c17;
  wire [2:0] q4_copy29_c17;
  reg [55:0] absq4D_c17;
  wire [55:0] w3_c17;
  wire [55:0] betaw3_c17;
  reg [55:0] betaw3_c18;
  wire [8:0] sel3_c17;
  wire [2:0] q3_c18;
  wire [2:0] q3_copy30_c17;
  reg [2:0] q3_copy30_c18;
  reg [55:0] absq3D_c18;
  wire [55:0] w2_c18;
  wire [55:0] betaw2_c18;
  reg [55:0] betaw2_c19;
  wire [8:0] sel2_c18;
  wire [2:0] q2_c18;
  reg [2:0] q2_c19;
  wire [2:0] q2_copy31_c18;
  reg [55:0] absq2D_c18, absq2D_c19;
  wire [55:0] w1_c19;
  wire [55:0] betaw1_c19;
  wire [8:0] sel1_c19;
  wire [2:0] q1_c19;
  wire [2:0] q1_copy32_c19;
  reg [55:0] absq1D_c19;
  wire [55:0] w0_c19;
  wire [53:0] wfinal_c19;
  wire qM0_c19;
  wire [1:0] qP28_c0;
  reg [1:0] qP28_c1, qP28_c2, qP28_c3, qP28_c4, qP28_c5, qP28_c6, qP28_c7, qP28_c8, qP28_c9, qP28_c10, qP28_c11, qP28_c12, qP28_c13, qP28_c14, qP28_c15, qP28_c16, qP28_c17, qP28_c18, qP28_c19;
  wire [1:0] qM28_c0;
  reg [1:0] qM28_c1, qM28_c2, qM28_c3, qM28_c4, qM28_c5, qM28_c6, qM28_c7, qM28_c8, qM28_c9, qM28_c10, qM28_c11, qM28_c12, qM28_c13, qM28_c14, qM28_c15, qM28_c16, qM28_c17, qM28_c18, qM28_c19;
  wire [1:0] qP27_c0;
  reg [1:0] qP27_c1, qP27_c2, qP27_c3, qP27_c4, qP27_c5, qP27_c6, qP27_c7, qP27_c8, qP27_c9, qP27_c10, qP27_c11, qP27_c12, qP27_c13, qP27_c14, qP27_c15, qP27_c16, qP27_c17, qP27_c18, qP27_c19;
  wire [1:0] qM27_c0;
  reg [1:0] qM27_c1, qM27_c2, qM27_c3, qM27_c4, qM27_c5, qM27_c6, qM27_c7, qM27_c8, qM27_c9, qM27_c10, qM27_c11, qM27_c12, qM27_c13, qM27_c14, qM27_c15, qM27_c16, qM27_c17, qM27_c18, qM27_c19;
  wire [1:0] qP26_c1;
  reg [1:0] qP26_c2, qP26_c3, qP26_c4, qP26_c5, qP26_c6, qP26_c7, qP26_c8, qP26_c9, qP26_c10, qP26_c11, qP26_c12, qP26_c13, qP26_c14, qP26_c15, qP26_c16, qP26_c17, qP26_c18, qP26_c19;
  wire [1:0] qM26_c1;
  reg [1:0] qM26_c2, qM26_c3, qM26_c4, qM26_c5, qM26_c6, qM26_c7, qM26_c8, qM26_c9, qM26_c10, qM26_c11, qM26_c12, qM26_c13, qM26_c14, qM26_c15, qM26_c16, qM26_c17, qM26_c18, qM26_c19;
  wire [1:0] qP25_c2;
  reg [1:0] qP25_c3, qP25_c4, qP25_c5, qP25_c6, qP25_c7, qP25_c8, qP25_c9, qP25_c10, qP25_c11, qP25_c12, qP25_c13, qP25_c14, qP25_c15, qP25_c16, qP25_c17, qP25_c18, qP25_c19;
  wire [1:0] qM25_c2;
  reg [1:0] qM25_c3, qM25_c4, qM25_c5, qM25_c6, qM25_c7, qM25_c8, qM25_c9, qM25_c10, qM25_c11, qM25_c12, qM25_c13, qM25_c14, qM25_c15, qM25_c16, qM25_c17, qM25_c18, qM25_c19;
  wire [1:0] qP24_c3;
  reg [1:0] qP24_c4, qP24_c5, qP24_c6, qP24_c7, qP24_c8, qP24_c9, qP24_c10, qP24_c11, qP24_c12, qP24_c13, qP24_c14, qP24_c15, qP24_c16, qP24_c17, qP24_c18, qP24_c19;
  wire [1:0] qM24_c3;
  reg [1:0] qM24_c4, qM24_c5, qM24_c6, qM24_c7, qM24_c8, qM24_c9, qM24_c10, qM24_c11, qM24_c12, qM24_c13, qM24_c14, qM24_c15, qM24_c16, qM24_c17, qM24_c18, qM24_c19;
  wire [1:0] qP23_c3;
  reg [1:0] qP23_c4, qP23_c5, qP23_c6, qP23_c7, qP23_c8, qP23_c9, qP23_c10, qP23_c11, qP23_c12, qP23_c13, qP23_c14, qP23_c15, qP23_c16, qP23_c17, qP23_c18, qP23_c19;
  wire [1:0] qM23_c3;
  reg [1:0] qM23_c4, qM23_c5, qM23_c6, qM23_c7, qM23_c8, qM23_c9, qM23_c10, qM23_c11, qM23_c12, qM23_c13, qM23_c14, qM23_c15, qM23_c16, qM23_c17, qM23_c18, qM23_c19;
  wire [1:0] qP22_c4;
  reg [1:0] qP22_c5, qP22_c6, qP22_c7, qP22_c8, qP22_c9, qP22_c10, qP22_c11, qP22_c12, qP22_c13, qP22_c14, qP22_c15, qP22_c16, qP22_c17, qP22_c18, qP22_c19;
  wire [1:0] qM22_c4;
  reg [1:0] qM22_c5, qM22_c6, qM22_c7, qM22_c8, qM22_c9, qM22_c10, qM22_c11, qM22_c12, qM22_c13, qM22_c14, qM22_c15, qM22_c16, qM22_c17, qM22_c18, qM22_c19;
  wire [1:0] qP21_c5;
  reg [1:0] qP21_c6, qP21_c7, qP21_c8, qP21_c9, qP21_c10, qP21_c11, qP21_c12, qP21_c13, qP21_c14, qP21_c15, qP21_c16, qP21_c17, qP21_c18, qP21_c19;
  wire [1:0] qM21_c5;
  reg [1:0] qM21_c6, qM21_c7, qM21_c8, qM21_c9, qM21_c10, qM21_c11, qM21_c12, qM21_c13, qM21_c14, qM21_c15, qM21_c16, qM21_c17, qM21_c18, qM21_c19;
  wire [1:0] qP20_c5;
  reg [1:0] qP20_c6, qP20_c7, qP20_c8, qP20_c9, qP20_c10, qP20_c11, qP20_c12, qP20_c13, qP20_c14, qP20_c15, qP20_c16, qP20_c17, qP20_c18, qP20_c19;
  wire [1:0] qM20_c5;
  reg [1:0] qM20_c6, qM20_c7, qM20_c8, qM20_c9, qM20_c10, qM20_c11, qM20_c12, qM20_c13, qM20_c14, qM20_c15, qM20_c16, qM20_c17, qM20_c18, qM20_c19;
  wire [1:0] qP19_c6;
  reg [1:0] qP19_c7, qP19_c8, qP19_c9, qP19_c10, qP19_c11, qP19_c12, qP19_c13, qP19_c14, qP19_c15, qP19_c16, qP19_c17, qP19_c18, qP19_c19;
  wire [1:0] qM19_c6;
  reg [1:0] qM19_c7, qM19_c8, qM19_c9, qM19_c10, qM19_c11, qM19_c12, qM19_c13, qM19_c14, qM19_c15, qM19_c16, qM19_c17, qM19_c18, qM19_c19;
  wire [1:0] qP18_c7;
  reg [1:0] qP18_c8, qP18_c9, qP18_c10, qP18_c11, qP18_c12, qP18_c13, qP18_c14, qP18_c15, qP18_c16, qP18_c17, qP18_c18, qP18_c19;
  wire [1:0] qM18_c7;
  reg [1:0] qM18_c8, qM18_c9, qM18_c10, qM18_c11, qM18_c12, qM18_c13, qM18_c14, qM18_c15, qM18_c16, qM18_c17, qM18_c18, qM18_c19;
  wire [1:0] qP17_c8;
  reg [1:0] qP17_c9, qP17_c10, qP17_c11, qP17_c12, qP17_c13, qP17_c14, qP17_c15, qP17_c16, qP17_c17, qP17_c18, qP17_c19;
  wire [1:0] qM17_c8;
  reg [1:0] qM17_c9, qM17_c10, qM17_c11, qM17_c12, qM17_c13, qM17_c14, qM17_c15, qM17_c16, qM17_c17, qM17_c18, qM17_c19;
  wire [1:0] qP16_c8;
  reg [1:0] qP16_c9, qP16_c10, qP16_c11, qP16_c12, qP16_c13, qP16_c14, qP16_c15, qP16_c16, qP16_c17, qP16_c18, qP16_c19;
  wire [1:0] qM16_c8;
  reg [1:0] qM16_c9, qM16_c10, qM16_c11, qM16_c12, qM16_c13, qM16_c14, qM16_c15, qM16_c16, qM16_c17, qM16_c18, qM16_c19;
  wire [1:0] qP15_c9;
  reg [1:0] qP15_c10, qP15_c11, qP15_c12, qP15_c13, qP15_c14, qP15_c15, qP15_c16, qP15_c17, qP15_c18, qP15_c19;
  wire [1:0] qM15_c9;
  reg [1:0] qM15_c10, qM15_c11, qM15_c12, qM15_c13, qM15_c14, qM15_c15, qM15_c16, qM15_c17, qM15_c18, qM15_c19;
  wire [1:0] qP14_c10;
  reg [1:0] qP14_c11, qP14_c12, qP14_c13, qP14_c14, qP14_c15, qP14_c16, qP14_c17, qP14_c18, qP14_c19;
  wire [1:0] qM14_c10;
  reg [1:0] qM14_c11, qM14_c12, qM14_c13, qM14_c14, qM14_c15, qM14_c16, qM14_c17, qM14_c18, qM14_c19;
  wire [1:0] qP13_c10;
  reg [1:0] qP13_c11, qP13_c12, qP13_c13, qP13_c14, qP13_c15, qP13_c16, qP13_c17, qP13_c18, qP13_c19;
  wire [1:0] qM13_c10;
  reg [1:0] qM13_c11, qM13_c12, qM13_c13, qM13_c14, qM13_c15, qM13_c16, qM13_c17, qM13_c18, qM13_c19;
  wire [1:0] qP12_c11;
  reg [1:0] qP12_c12, qP12_c13, qP12_c14, qP12_c15, qP12_c16, qP12_c17, qP12_c18, qP12_c19;
  wire [1:0] qM12_c11;
  reg [1:0] qM12_c12, qM12_c13, qM12_c14, qM12_c15, qM12_c16, qM12_c17, qM12_c18, qM12_c19;
  wire [1:0] qP11_c12;
  reg [1:0] qP11_c13, qP11_c14, qP11_c15, qP11_c16, qP11_c17, qP11_c18, qP11_c19;
  wire [1:0] qM11_c12;
  reg [1:0] qM11_c13, qM11_c14, qM11_c15, qM11_c16, qM11_c17, qM11_c18, qM11_c19;
  wire [1:0] qP10_c13;
  reg [1:0] qP10_c14, qP10_c15, qP10_c16, qP10_c17, qP10_c18, qP10_c19;
  wire [1:0] qM10_c13;
  reg [1:0] qM10_c14, qM10_c15, qM10_c16, qM10_c17, qM10_c18, qM10_c19;
  wire [1:0] qP9_c13;
  reg [1:0] qP9_c14, qP9_c15, qP9_c16, qP9_c17, qP9_c18, qP9_c19;
  wire [1:0] qM9_c13;
  reg [1:0] qM9_c14, qM9_c15, qM9_c16, qM9_c17, qM9_c18, qM9_c19;
  wire [1:0] qP8_c14;
  reg [1:0] qP8_c15, qP8_c16, qP8_c17, qP8_c18, qP8_c19;
  wire [1:0] qM8_c14;
  reg [1:0] qM8_c15, qM8_c16, qM8_c17, qM8_c18, qM8_c19;
  wire [1:0] qP7_c15;
  reg [1:0] qP7_c16, qP7_c17, qP7_c18, qP7_c19;
  wire [1:0] qM7_c15;
  reg [1:0] qM7_c16, qM7_c17, qM7_c18, qM7_c19;
  wire [1:0] qP6_c15;
  reg [1:0] qP6_c16, qP6_c17, qP6_c18, qP6_c19;
  wire [1:0] qM6_c15;
  reg [1:0] qM6_c16, qM6_c17, qM6_c18, qM6_c19;
  wire [1:0] qP5_c16;
  reg [1:0] qP5_c17, qP5_c18, qP5_c19;
  wire [1:0] qM5_c16;
  reg [1:0] qM5_c17, qM5_c18, qM5_c19;
  wire [1:0] qP4_c17;
  reg [1:0] qP4_c18, qP4_c19;
  wire [1:0] qM4_c17;
  reg [1:0] qM4_c18, qM4_c19;
  wire [1:0] qP3_c18;
  reg [1:0] qP3_c19;
  wire [1:0] qM3_c18;
  reg [1:0] qM3_c19;
  wire [1:0] qP2_c18;
  reg [1:0] qP2_c19;
  wire [1:0] qM2_c18;
  reg [1:0] qM2_c19;
  wire [1:0] qP1_c19;
  wire [1:0] qM1_c19;
  wire [55:0] qP_c19;
  reg [55:0] qP_c20;
  wire [55:0] qM_c19;
  reg [55:0] qM_c20;
  wire [55:0] quotient_c20;
  wire [54:0] mR_c20;
  wire [52:0] fRnorm_c20;
  wire round_c20;
  wire [12:0] expR1_c20;
  wire [64:0] expfrac_c20;
  wire [64:0] expfracR_c20;
  wire [1:0] exnR_c20;
  wire [1:0] exnRfinal_c20;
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
  assign w26_c1 = (q27_c1[2] == 1'b0) ? (betaw27_c1 - absq27D_c1) : (betaw27_c1 + absq27D_c1);
  assign betaw26_c1 = {w26_c1[53:0], 2'b00};  // multiplication by the radix
  assign sel26_c1 = {betaw26_c1[55:50], D_c1[51:49]};
  selFunction SelFunctionTable26 (
    .X(sel26_c1),
    .Y(q26_copy7_c1)
  );
  assign q26_c1 = q26_copy7_c1;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q26_c1)
      3'b001, 3'b111: absq26D_c1 = {3'b000, D_c1};
      3'b010, 3'b110: absq26D_c1 = {2'b00, D_c1, 1'b0};
      default: absq26D_c1 = 56'b0;
    endcase
  end
  assign w25_c2 = (q26_c2[2] == 1'b0) ? (betaw26_c2 - absq26D_c2) : (betaw26_c2 + absq26D_c2);
  assign betaw25_c2 = {w25_c2[53:0], 2'b00};  // multiplication by the radix
  assign sel25_c2 = {betaw25_c2[55:50], D_c2[51:49]};
  selFunction SelFunctionTable25 (
    .X(sel25_c2),
    .Y(q25_copy8_c2)
  );
  assign q25_c2 = q25_copy8_c2;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q25_c2)
      3'b001, 3'b111: absq25D_c2 = {3'b000, D_c2};
      3'b010, 3'b110: absq25D_c2 = {2'b00, D_c2, 1'b0};
      default: absq25D_c2 = 56'b0;
    endcase
  end
  assign w24_c2 = (q25_c2[2] == 1'b0) ? (betaw25_c2 - absq25D_c2) : (betaw25_c2 + absq25D_c2);
  assign betaw24_c2 = {w24_c2[53:0], 2'b00};  // multiplication by the radix
  assign sel24_c2 = {betaw24_c2[55:50], D_c2[51:49]};
  selFunction SelFunctionTable24 (
    .X(sel24_c2),
    .Y(q24_copy9_c2)
  );
  assign q24_c3 = q24_copy9_c3;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q24_c3)
      3'b001, 3'b111: absq24D_c3 = {3'b000, D_c3};
      3'b010, 3'b110: absq24D_c3 = {2'b00, D_c3, 1'b0};
      default: absq24D_c3 = 56'b0;
    endcase
  end
  assign w23_c3 = (q24_c3[2] == 1'b0) ? (betaw24_c3 - absq24D_c3) : (betaw24_c3 + absq24D_c3);
  assign betaw23_c3 = {w23_c3[53:0], 2'b00};  // multiplication by the radix
  assign sel23_c3 = {betaw23_c3[55:50], D_c3[51:49]};
  selFunction SelFunctionTable23 (
    .X(sel23_c3),
    .Y(q23_copy10_c3)
  );
  assign q23_c3 = q23_copy10_c3;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q23_c3)
      3'b001, 3'b111: absq23D_c3 = {3'b000, D_c3};
      3'b010, 3'b110: absq23D_c3 = {2'b00, D_c3, 1'b0};
      default: absq23D_c3 = 56'b0;
    endcase
  end
  assign w22_c4 = (q23_c4[2] == 1'b0) ? (betaw23_c4 - absq23D_c4) : (betaw23_c4 + absq23D_c4);
  assign betaw22_c4 = {w22_c4[53:0], 2'b00};  // multiplication by the radix
  assign sel22_c4 = {betaw22_c4[55:50], D_c4[51:49]};
  selFunction SelFunctionTable22 (
    .X(sel22_c4),
    .Y(q22_copy11_c4)
  );
  assign q22_c4 = q22_copy11_c4;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q22_c4)
      3'b001, 3'b111: absq22D_c4 = {3'b000, D_c4};
      3'b010, 3'b110: absq22D_c4 = {2'b00, D_c4, 1'b0};
      default: absq22D_c4 = 56'b0;
    endcase
  end
  assign w21_c4 = (q22_c4[2] == 1'b0) ? (betaw22_c4 - absq22D_c4) : (betaw22_c4 + absq22D_c4);
  assign betaw21_c4 = {w21_c4[53:0], 2'b00};  // multiplication by the radix
  assign sel21_c4 = {betaw21_c4[55:50], D_c4[51:49]};
  selFunction SelFunctionTable21 (
    .X(sel21_c4),
    .Y(q21_copy12_c4)
  );
  assign q21_c5 = q21_copy12_c5;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q21_c5)
      3'b001, 3'b111: absq21D_c5 = {3'b000, D_c5};
      3'b010, 3'b110: absq21D_c5 = {2'b00, D_c5, 1'b0};
      default: absq21D_c5 = 56'b0;
    endcase
  end
  assign w20_c5 = (q21_c5[2] == 1'b0) ? (betaw21_c5 - absq21D_c5) : (betaw21_c5 + absq21D_c5);
  assign betaw20_c5 = {w20_c5[53:0], 2'b00};  // multiplication by the radix
  assign sel20_c5 = {betaw20_c5[55:50], D_c5[51:49]};
  selFunction SelFunctionTable20 (
    .X(sel20_c5),
    .Y(q20_copy13_c5)
  );
  assign q20_c5 = q20_copy13_c5;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q20_c5)
      3'b001, 3'b111: absq20D_c5 = {3'b000, D_c5};
      3'b010, 3'b110: absq20D_c5 = {2'b00, D_c5, 1'b0};
      default: absq20D_c5 = 56'b0;
    endcase
  end
  assign w19_c6 = (q20_c6[2] == 1'b0) ? (betaw20_c6 - absq20D_c6) : (betaw20_c6 + absq20D_c6);
  assign betaw19_c6 = {w19_c6[53:0], 2'b00};  // multiplication by the radix
  assign sel19_c6 = {betaw19_c6[55:50], D_c6[51:49]};
  selFunction SelFunctionTable19 (
    .X(sel19_c6),
    .Y(q19_copy14_c6)
  );
  assign q19_c6 = q19_copy14_c6;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q19_c6)
      3'b001, 3'b111: absq19D_c6 = {3'b000, D_c6};
      3'b010, 3'b110: absq19D_c6 = {2'b00, D_c6, 1'b0};
      default: absq19D_c6 = 56'b0;
    endcase
  end
  assign w18_c7 = (q19_c7[2] == 1'b0) ? (betaw19_c7 - absq19D_c7) : (betaw19_c7 + absq19D_c7);
  assign betaw18_c7 = {w18_c7[53:0], 2'b00};  // multiplication by the radix
  assign sel18_c7 = {betaw18_c7[55:50], D_c7[51:49]};
  selFunction SelFunctionTable18 (
    .X(sel18_c7),
    .Y(q18_copy15_c7)
  );
  assign q18_c7 = q18_copy15_c7;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q18_c7)
      3'b001, 3'b111: absq18D_c7 = {3'b000, D_c7};
      3'b010, 3'b110: absq18D_c7 = {2'b00, D_c7, 1'b0};
      default: absq18D_c7 = 56'b0;
    endcase
  end
  assign w17_c7 = (q18_c7[2] == 1'b0) ? (betaw18_c7 - absq18D_c7) : (betaw18_c7 + absq18D_c7);
  assign betaw17_c7 = {w17_c7[53:0], 2'b00};  // multiplication by the radix
  assign sel17_c7 = {betaw17_c7[55:50], D_c7[51:49]};
  selFunction SelFunctionTable17 (
    .X(sel17_c7),
    .Y(q17_copy16_c7)
  );
  assign q17_c8 = q17_copy16_c8;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q17_c8)
      3'b001, 3'b111: absq17D_c8 = {3'b000, D_c8};
      3'b010, 3'b110: absq17D_c8 = {2'b00, D_c8, 1'b0};
      default: absq17D_c8 = 56'b0;
    endcase
  end
  assign w16_c8 = (q17_c8[2] == 1'b0) ? (betaw17_c8 - absq17D_c8) : (betaw17_c8 + absq17D_c8);
  assign betaw16_c8 = {w16_c8[53:0], 2'b00};  // multiplication by the radix
  assign sel16_c8 = {betaw16_c8[55:50], D_c8[51:49]};
  selFunction SelFunctionTable16 (
    .X(sel16_c8),
    .Y(q16_copy17_c8)
  );
  assign q16_c8 = q16_copy17_c8;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q16_c8)
      3'b001, 3'b111: absq16D_c8 = {3'b000, D_c8};
      3'b010, 3'b110: absq16D_c8 = {2'b00, D_c8, 1'b0};
      default: absq16D_c8 = 56'b0;
    endcase
  end
  assign w15_c9 = (q16_c9[2] == 1'b0) ? (betaw16_c9 - absq16D_c9) : (betaw16_c9 + absq16D_c9);
  assign betaw15_c9 = {w15_c9[53:0], 2'b00};  // multiplication by the radix
  assign sel15_c9 = {betaw15_c9[55:50], D_c9[51:49]};
  selFunction SelFunctionTable15 (
    .X(sel15_c9),
    .Y(q15_copy18_c9)
  );
  assign q15_c9 = q15_copy18_c9;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q15_c9)
      3'b001, 3'b111: absq15D_c9 = {3'b000, D_c9};
      3'b010, 3'b110: absq15D_c9 = {2'b00, D_c9, 1'b0};
      default: absq15D_c9 = 56'b0;
    endcase
  end
  assign w14_c9 = (q15_c9[2] == 1'b0) ? (betaw15_c9 - absq15D_c9) : (betaw15_c9 + absq15D_c9);
  assign betaw14_c9 = {w14_c9[53:0], 2'b00};  // multiplication by the radix
  assign sel14_c9 = {betaw14_c9[55:50], D_c9[51:49]};
  selFunction SelFunctionTable14 (
    .X(sel14_c9),
    .Y(q14_copy19_c9)
  );
  assign q14_c10 = q14_copy19_c10;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q14_c10)
      3'b001, 3'b111: absq14D_c10 = {3'b000, D_c10};
      3'b010, 3'b110: absq14D_c10 = {2'b00, D_c10, 1'b0};
      default: absq14D_c10 = 56'b0;
    endcase
  end
  assign w13_c10 = (q14_c10[2] == 1'b0) ? (betaw14_c10 - absq14D_c10) : (betaw14_c10 + absq14D_c10);
  assign betaw13_c10 = {w13_c10[53:0], 2'b00};  // multiplication by the radix
  assign sel13_c10 = {betaw13_c10[55:50], D_c10[51:49]};
  selFunction SelFunctionTable13 (
    .X(sel13_c10),
    .Y(q13_copy20_c10)
  );
  assign q13_c10 = q13_copy20_c10;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q13_c10)
      3'b001, 3'b111: absq13D_c10 = {3'b000, D_c10};
      3'b010, 3'b110: absq13D_c10 = {2'b00, D_c10, 1'b0};
      default: absq13D_c10 = 56'b0;
    endcase
  end
  assign w12_c11 = (q13_c11[2] == 1'b0) ? (betaw13_c11 - absq13D_c11) : (betaw13_c11 + absq13D_c11);
  assign betaw12_c11 = {w12_c11[53:0], 2'b00};  // multiplication by the radix
  assign sel12_c11 = {betaw12_c11[55:50], D_c11[51:49]};
  selFunction SelFunctionTable12 (
    .X(sel12_c11),
    .Y(q12_copy21_c11)
  );
  assign q12_c11 = q12_copy21_c11;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q12_c11)
      3'b001, 3'b111: absq12D_c11 = {3'b000, D_c11};
      3'b010, 3'b110: absq12D_c11 = {2'b00, D_c11, 1'b0};
      default: absq12D_c11 = 56'b0;
    endcase
  end
  assign w11_c12 = (q12_c12[2] == 1'b0) ? (betaw12_c12 - absq12D_c12) : (betaw12_c12 + absq12D_c12);
  assign betaw11_c12 = {w11_c12[53:0], 2'b00};  // multiplication by the radix
  assign sel11_c12 = {betaw11_c12[55:50], D_c12[51:49]};
  selFunction SelFunctionTable11 (
    .X(sel11_c12),
    .Y(q11_copy22_c12)
  );
  assign q11_c12 = q11_copy22_c12;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q11_c12)
      3'b001, 3'b111: absq11D_c12 = {3'b000, D_c12};
      3'b010, 3'b110: absq11D_c12 = {2'b00, D_c12, 1'b0};
      default: absq11D_c12 = 56'b0;
    endcase
  end
  assign w10_c12 = (q11_c12[2] == 1'b0) ? (betaw11_c12 - absq11D_c12) : (betaw11_c12 + absq11D_c12);
  assign betaw10_c12 = {w10_c12[53:0], 2'b00};  // multiplication by the radix
  assign sel10_c12 = {betaw10_c12[55:50], D_c12[51:49]};
  selFunction SelFunctionTable10 (
    .X(sel10_c12),
    .Y(q10_copy23_c12)
  );
  assign q10_c13 = q10_copy23_c13;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q10_c13)
      3'b001, 3'b111: absq10D_c13 = {3'b000, D_c13};
      3'b010, 3'b110: absq10D_c13 = {2'b00, D_c13, 1'b0};
      default: absq10D_c13 = 56'b0;
    endcase
  end
  assign w9_c13 = (q10_c13[2] == 1'b0) ? (betaw10_c13 - absq10D_c13) : (betaw10_c13 + absq10D_c13);
  assign betaw9_c13 = {w9_c13[53:0], 2'b00};  // multiplication by the radix
  assign sel9_c13 = {betaw9_c13[55:50], D_c13[51:49]};
  selFunction SelFunctionTable9 (
    .X(sel9_c13),
    .Y(q9_copy24_c13)
  );
  assign q9_c13 = q9_copy24_c13;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q9_c13)
      3'b001, 3'b111: absq9D_c13 = {3'b000, D_c13};
      3'b010, 3'b110: absq9D_c13 = {2'b00, D_c13, 1'b0};
      default: absq9D_c13 = 56'b0;
    endcase
  end
  assign w8_c14 = (q9_c14[2] == 1'b0) ? (betaw9_c14 - absq9D_c14) : (betaw9_c14 + absq9D_c14);
  assign betaw8_c14 = {w8_c14[53:0], 2'b00};  // multiplication by the radix
  assign sel8_c14 = {betaw8_c14[55:50], D_c14[51:49]};
  selFunction SelFunctionTable8 (
    .X(sel8_c14),
    .Y(q8_copy25_c14)
  );
  assign q8_c14 = q8_copy25_c14;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q8_c14)
      3'b001, 3'b111: absq8D_c14 = {3'b000, D_c14};
      3'b010, 3'b110: absq8D_c14 = {2'b00, D_c14, 1'b0};
      default: absq8D_c14 = 56'b0;
    endcase
  end
  assign w7_c14 = (q8_c14[2] == 1'b0) ? (betaw8_c14 - absq8D_c14) : (betaw8_c14 + absq8D_c14);
  assign betaw7_c14 = {w7_c14[53:0], 2'b00};  // multiplication by the radix
  assign sel7_c14 = {betaw7_c14[55:50], D_c14[51:49]};
  selFunction SelFunctionTable7 (
    .X(sel7_c14),
    .Y(q7_copy26_c14)
  );
  assign q7_c15 = q7_copy26_c15;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q7_c15)
      3'b001, 3'b111: absq7D_c15 = {3'b000, D_c15};
      3'b010, 3'b110: absq7D_c15 = {2'b00, D_c15, 1'b0};
      default: absq7D_c15 = 56'b0;
    endcase
  end
  assign w6_c15 = (q7_c15[2] == 1'b0) ? (betaw7_c15 - absq7D_c15) : (betaw7_c15 + absq7D_c15);
  assign betaw6_c15 = {w6_c15[53:0], 2'b00};  // multiplication by the radix
  assign sel6_c15 = {betaw6_c15[55:50], D_c15[51:49]};
  selFunction SelFunctionTable6 (
    .X(sel6_c15),
    .Y(q6_copy27_c15)
  );
  assign q6_c15 = q6_copy27_c15;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q6_c15)
      3'b001, 3'b111: absq6D_c15 = {3'b000, D_c15};
      3'b010, 3'b110: absq6D_c15 = {2'b00, D_c15, 1'b0};
      default: absq6D_c15 = 56'b0;
    endcase
  end
  assign w5_c16 = (q6_c16[2] == 1'b0) ? (betaw6_c16 - absq6D_c16) : (betaw6_c16 + absq6D_c16);
  assign betaw5_c16 = {w5_c16[53:0], 2'b00};  // multiplication by the radix
  assign sel5_c16 = {betaw5_c16[55:50], D_c16[51:49]};
  selFunction SelFunctionTable5 (
    .X(sel5_c16),
    .Y(q5_copy28_c16)
  );
  assign q5_c16 = q5_copy28_c16;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q5_c16)
      3'b001, 3'b111: absq5D_c16 = {3'b000, D_c16};
      3'b010, 3'b110: absq5D_c16 = {2'b00, D_c16, 1'b0};
      default: absq5D_c16 = 56'b0;
    endcase
  end
  assign w4_c17 = (q5_c17[2] == 1'b0) ? (betaw5_c17 - absq5D_c17) : (betaw5_c17 + absq5D_c17);
  assign betaw4_c17 = {w4_c17[53:0], 2'b00};  // multiplication by the radix
  assign sel4_c17 = {betaw4_c17[55:50], D_c17[51:49]};
  selFunction SelFunctionTable4 (
    .X(sel4_c17),
    .Y(q4_copy29_c17)
  );
  assign q4_c17 = q4_copy29_c17;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q4_c17)
      3'b001, 3'b111: absq4D_c17 = {3'b000, D_c17};
      3'b010, 3'b110: absq4D_c17 = {2'b00, D_c17, 1'b0};
      default: absq4D_c17 = 56'b0;
    endcase
  end
  assign w3_c17 = (q4_c17[2] == 1'b0) ? (betaw4_c17 - absq4D_c17) : (betaw4_c17 + absq4D_c17);
  assign betaw3_c17 = {w3_c17[53:0], 2'b00};  // multiplication by the radix
  assign sel3_c17 = {betaw3_c17[55:50], D_c17[51:49]};
  selFunction SelFunctionTable3 (
    .X(sel3_c17),
    .Y(q3_copy30_c17)
  );
  assign q3_c18 = q3_copy30_c18;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q3_c18)
      3'b001, 3'b111: absq3D_c18 = {3'b000, D_c18};
      3'b010, 3'b110: absq3D_c18 = {2'b00, D_c18, 1'b0};
      default: absq3D_c18 = 56'b0;
    endcase
  end
  assign w2_c18 = (q3_c18[2] == 1'b0) ? (betaw3_c18 - absq3D_c18) : (betaw3_c18 + absq3D_c18);
  assign betaw2_c18 = {w2_c18[53:0], 2'b00};  // multiplication by the radix
  assign sel2_c18 = {betaw2_c18[55:50], D_c18[51:49]};
  selFunction SelFunctionTable2 (
    .X(sel2_c18),
    .Y(q2_copy31_c18)
  );
  assign q2_c18 = q2_copy31_c18;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q2_c18)
      3'b001, 3'b111: absq2D_c18 = {3'b000, D_c18};
      3'b010, 3'b110: absq2D_c18 = {2'b00, D_c18, 1'b0};
      default: absq2D_c18 = 56'b0;
    endcase
  end
  assign w1_c19 = (q2_c19[2] == 1'b0) ? (betaw2_c19 - absq2D_c19) : (betaw2_c19 + absq2D_c19);
  assign betaw1_c19 = {w1_c19[53:0], 2'b00};  // multiplication by the radix
  assign sel1_c19 = {betaw1_c19[55:50], D_c19[51:49]};
  selFunction SelFunctionTable1 (
    .X(sel1_c19),
    .Y(q1_copy32_c19)
  );
  assign q1_c19 = q1_copy32_c19;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q1_c19)
      3'b001, 3'b111: absq1D_c19 = {3'b000, D_c19};
      3'b010, 3'b110: absq1D_c19 = {2'b00, D_c19, 1'b0};
      default: absq1D_c19 = 56'b0;
    endcase
  end
  assign w0_c19 = (q1_c19[2] == 1'b0) ? (betaw1_c19 - absq1D_c19) : (betaw1_c19 + absq1D_c19);
  assign wfinal_c19 = w0_c19[53:0];
  assign qM0_c19 = wfinal_c19[53];  // rounding bit is the sign of the remainder
  assign qP28_c0 = q28_c0[1:0];
  assign qM28_c0 = {q28_c0[2], 1'b0};
  assign qP27_c0 = q27_c0[1:0];
  assign qM27_c0 = {q27_c0[2], 1'b0};
  assign qP26_c1 = q26_c1[1:0];
  assign qM26_c1 = {q26_c1[2], 1'b0};
  assign qP25_c2 = q25_c2[1:0];
  assign qM25_c2 = {q25_c2[2], 1'b0};
  assign qP24_c3 = q24_c3[1:0];
  assign qM24_c3 = {q24_c3[2], 1'b0};
  assign qP23_c3 = q23_c3[1:0];
  assign qM23_c3 = {q23_c3[2], 1'b0};
  assign qP22_c4 = q22_c4[1:0];
  assign qM22_c4 = {q22_c4[2], 1'b0};
  assign qP21_c5 = q21_c5[1:0];
  assign qM21_c5 = {q21_c5[2], 1'b0};
  assign qP20_c5 = q20_c5[1:0];
  assign qM20_c5 = {q20_c5[2], 1'b0};
  assign qP19_c6 = q19_c6[1:0];
  assign qM19_c6 = {q19_c6[2], 1'b0};
  assign qP18_c7 = q18_c7[1:0];
  assign qM18_c7 = {q18_c7[2], 1'b0};
  assign qP17_c8 = q17_c8[1:0];
  assign qM17_c8 = {q17_c8[2], 1'b0};
  assign qP16_c8 = q16_c8[1:0];
  assign qM16_c8 = {q16_c8[2], 1'b0};
  assign qP15_c9 = q15_c9[1:0];
  assign qM15_c9 = {q15_c9[2], 1'b0};
  assign qP14_c10 = q14_c10[1:0];
  assign qM14_c10 = {q14_c10[2], 1'b0};
  assign qP13_c10 = q13_c10[1:0];
  assign qM13_c10 = {q13_c10[2], 1'b0};
  assign qP12_c11 = q12_c11[1:0];
  assign qM12_c11 = {q12_c11[2], 1'b0};
  assign qP11_c12 = q11_c12[1:0];
  assign qM11_c12 = {q11_c12[2], 1'b0};
  assign qP10_c13 = q10_c13[1:0];
  assign qM10_c13 = {q10_c13[2], 1'b0};
  assign qP9_c13 = q9_c13[1:0];
  assign qM9_c13 = {q9_c13[2], 1'b0};
  assign qP8_c14 = q8_c14[1:0];
  assign qM8_c14 = {q8_c14[2], 1'b0};
  assign qP7_c15 = q7_c15[1:0];
  assign qM7_c15 = {q7_c15[2], 1'b0};
  assign qP6_c15 = q6_c15[1:0];
  assign qM6_c15 = {q6_c15[2], 1'b0};
  assign qP5_c16 = q5_c16[1:0];
  assign qM5_c16 = {q5_c16[2], 1'b0};
  assign qP4_c17 = q4_c17[1:0];
  assign qM4_c17 = {q4_c17[2], 1'b0};
  assign qP3_c18 = q3_c18[1:0];
  assign qM3_c18 = {q3_c18[2], 1'b0};
  assign qP2_c18 = q2_c18[1:0];
  assign qM2_c18 = {q2_c18[2], 1'b0};
  assign qP1_c19 = q1_c19[1:0];
  assign qM1_c19 = {q1_c19[2], 1'b0};
  assign qP_c19 = {qP28_c19, qP27_c19, qP26_c19, qP25_c19, qP24_c19, qP23_c19, qP22_c19, qP21_c19, qP20_c19, qP19_c19, qP18_c19, qP17_c19, qP16_c19, qP15_c19, qP14_c19, qP13_c19, qP12_c19, qP11_c19, qP10_c19, qP9_c19, qP8_c19, qP7_c19, qP6_c19, qP5_c19, qP4_c19, qP3_c19, qP2_c19, qP1_c19};
  assign qM_c19 = {qM28_c19[0], qM27_c19, qM26_c19, qM25_c19, qM24_c19, qM23_c19, qM22_c19, qM21_c19, qM20_c19, qM19_c19, qM18_c19, qM17_c19, qM16_c19, qM15_c19, qM14_c19, qM13_c19, qM12_c19, qM11_c19, qM10_c19, qM9_c19, qM8_c19, qM7_c19, qM6_c19, qM5_c19, qM4_c19, qM3_c19, qM2_c19, qM1_c19, qM0_c19};
  assign quotient_c20 = qP_c20 - qM_c20;
  // We need a mR in (0, -wf-2) format: 1+wF fraction bits, 1 round bit, and 1 guard bit for the normalisation,
  // quotient is the truncation of the exact quotient to at least 2^(-wF-2) bits
  // now discarding its possible known MSB zeroes, and dropping the possible extra LSB bit (due to radix 4)
  assign mR_c20 = quotient_c20[54:0];
  // normalisation
  assign fRnorm_c20 = (mR_c20[54] == 1'b1) ? mR_c20[53:1] : mR_c20[52:0];  // now fRnorm is a (-1, -wF-1) fraction
  assign round_c20 = fRnorm_c20[0];
  assign expR1_c20 = expR0_c20 + ({3'b000, {9{1'b1}}, mR_c20[54]});  // add back bias
  // final rounding
  assign expfrac_c20 = {expR1_c20, fRnorm_c20[52:1]};
  assign expfracR_c20 = expfrac_c20 + ({64'b0, round_c20});
  assign exnR_c20 = (expfracR_c20[64] == 1'b1) ? 2'b00 : (expfracR_c20[64:63] == 2'b01) ? 2'b10 : 2'b01;  // 00, normal case
  assign exnRfinal_c20 = (exnR0_c20 == 2'b01) ? exnR_c20 : exnR0_c20;
  assign R = {exnRfinal_c20, sR_c20, expfracR_c20[62:0]};

  always @(posedge clk) begin
    if (ce_1) begin
      expR0_c1 <= expR0_c0;
      sR_c1 <= sR_c0;
      exnR0_c1 <= exnR0_c0;
      D_c1 <= D_c0;
      betaw27_c1 <= betaw27_c0;
      q27_c1 <= q27_c0;
      absq27D_c1 <= absq27D_c0;
      qP28_c1 <= qP28_c0;
      qM28_c1 <= qM28_c0;
      qP27_c1 <= qP27_c0;
      qM27_c1 <= qM27_c0;
    end
    if (ce_2) begin
      expR0_c2 <= expR0_c1;
      sR_c2 <= sR_c1;
      exnR0_c2 <= exnR0_c1;
      D_c2 <= D_c1;
      betaw26_c2 <= betaw26_c1;
      q26_c2 <= q26_c1;
      absq26D_c2 <= absq26D_c1;
      qP28_c2 <= qP28_c1;
      qM28_c2 <= qM28_c1;
      qP27_c2 <= qP27_c1;
      qM27_c2 <= qM27_c1;
      qP26_c2 <= qP26_c1;
      qM26_c2 <= qM26_c1;
    end
    if (ce_3) begin
      expR0_c3 <= expR0_c2;
      sR_c3 <= sR_c2;
      exnR0_c3 <= exnR0_c2;
      D_c3 <= D_c2;
      betaw24_c3 <= betaw24_c2;
      q24_copy9_c3 <= q24_copy9_c2;
      qP28_c3 <= qP28_c2;
      qM28_c3 <= qM28_c2;
      qP27_c3 <= qP27_c2;
      qM27_c3 <= qM27_c2;
      qP26_c3 <= qP26_c2;
      qM26_c3 <= qM26_c2;
      qP25_c3 <= qP25_c2;
      qM25_c3 <= qM25_c2;
    end
    if (ce_4) begin
      expR0_c4 <= expR0_c3;
      sR_c4 <= sR_c3;
      exnR0_c4 <= exnR0_c3;
      D_c4 <= D_c3;
      betaw23_c4 <= betaw23_c3;
      q23_c4 <= q23_c3;
      absq23D_c4 <= absq23D_c3;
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
    end
    if (ce_5) begin
      expR0_c5 <= expR0_c4;
      sR_c5 <= sR_c4;
      exnR0_c5 <= exnR0_c4;
      D_c5 <= D_c4;
      betaw21_c5 <= betaw21_c4;
      q21_copy12_c5 <= q21_copy12_c4;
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
    end
    if (ce_6) begin
      expR0_c6 <= expR0_c5;
      sR_c6 <= sR_c5;
      exnR0_c6 <= exnR0_c5;
      D_c6 <= D_c5;
      betaw20_c6 <= betaw20_c5;
      q20_c6 <= q20_c5;
      absq20D_c6 <= absq20D_c5;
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
    end
    if (ce_7) begin
      expR0_c7 <= expR0_c6;
      sR_c7 <= sR_c6;
      exnR0_c7 <= exnR0_c6;
      D_c7 <= D_c6;
      betaw19_c7 <= betaw19_c6;
      q19_c7 <= q19_c6;
      absq19D_c7 <= absq19D_c6;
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
      qP22_c7 <= qP22_c6;
      qM22_c7 <= qM22_c6;
      qP21_c7 <= qP21_c6;
      qM21_c7 <= qM21_c6;
      qP20_c7 <= qP20_c6;
      qM20_c7 <= qM20_c6;
      qP19_c7 <= qP19_c6;
      qM19_c7 <= qM19_c6;
    end
    if (ce_8) begin
      expR0_c8 <= expR0_c7;
      sR_c8 <= sR_c7;
      exnR0_c8 <= exnR0_c7;
      D_c8 <= D_c7;
      betaw17_c8 <= betaw17_c7;
      q17_copy16_c8 <= q17_copy16_c7;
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
      qP21_c8 <= qP21_c7;
      qM21_c8 <= qM21_c7;
      qP20_c8 <= qP20_c7;
      qM20_c8 <= qM20_c7;
      qP19_c8 <= qP19_c7;
      qM19_c8 <= qM19_c7;
      qP18_c8 <= qP18_c7;
      qM18_c8 <= qM18_c7;
    end
    if (ce_9) begin
      expR0_c9 <= expR0_c8;
      sR_c9 <= sR_c8;
      exnR0_c9 <= exnR0_c8;
      D_c9 <= D_c8;
      betaw16_c9 <= betaw16_c8;
      q16_c9 <= q16_c8;
      absq16D_c9 <= absq16D_c8;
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
      qP21_c9 <= qP21_c8;
      qM21_c9 <= qM21_c8;
      qP20_c9 <= qP20_c8;
      qM20_c9 <= qM20_c8;
      qP19_c9 <= qP19_c8;
      qM19_c9 <= qM19_c8;
      qP18_c9 <= qP18_c8;
      qM18_c9 <= qM18_c8;
      qP17_c9 <= qP17_c8;
      qM17_c9 <= qM17_c8;
      qP16_c9 <= qP16_c8;
      qM16_c9 <= qM16_c8;
    end
    if (ce_10) begin
      expR0_c10 <= expR0_c9;
      sR_c10 <= sR_c9;
      exnR0_c10 <= exnR0_c9;
      D_c10 <= D_c9;
      betaw14_c10 <= betaw14_c9;
      q14_copy19_c10 <= q14_copy19_c9;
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
      qP20_c10 <= qP20_c9;
      qM20_c10 <= qM20_c9;
      qP19_c10 <= qP19_c9;
      qM19_c10 <= qM19_c9;
      qP18_c10 <= qP18_c9;
      qM18_c10 <= qM18_c9;
      qP17_c10 <= qP17_c9;
      qM17_c10 <= qM17_c9;
      qP16_c10 <= qP16_c9;
      qM16_c10 <= qM16_c9;
      qP15_c10 <= qP15_c9;
      qM15_c10 <= qM15_c9;
    end
    if (ce_11) begin
      expR0_c11 <= expR0_c10;
      sR_c11 <= sR_c10;
      exnR0_c11 <= exnR0_c10;
      D_c11 <= D_c10;
      betaw13_c11 <= betaw13_c10;
      q13_c11 <= q13_c10;
      absq13D_c11 <= absq13D_c10;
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
      qP19_c11 <= qP19_c10;
      qM19_c11 <= qM19_c10;
      qP18_c11 <= qP18_c10;
      qM18_c11 <= qM18_c10;
      qP17_c11 <= qP17_c10;
      qM17_c11 <= qM17_c10;
      qP16_c11 <= qP16_c10;
      qM16_c11 <= qM16_c10;
      qP15_c11 <= qP15_c10;
      qM15_c11 <= qM15_c10;
      qP14_c11 <= qP14_c10;
      qM14_c11 <= qM14_c10;
      qP13_c11 <= qP13_c10;
      qM13_c11 <= qM13_c10;
    end
    if (ce_12) begin
      expR0_c12 <= expR0_c11;
      sR_c12 <= sR_c11;
      exnR0_c12 <= exnR0_c11;
      D_c12 <= D_c11;
      betaw12_c12 <= betaw12_c11;
      q12_c12 <= q12_c11;
      absq12D_c12 <= absq12D_c11;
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
      qP18_c12 <= qP18_c11;
      qM18_c12 <= qM18_c11;
      qP17_c12 <= qP17_c11;
      qM17_c12 <= qM17_c11;
      qP16_c12 <= qP16_c11;
      qM16_c12 <= qM16_c11;
      qP15_c12 <= qP15_c11;
      qM15_c12 <= qM15_c11;
      qP14_c12 <= qP14_c11;
      qM14_c12 <= qM14_c11;
      qP13_c12 <= qP13_c11;
      qM13_c12 <= qM13_c11;
      qP12_c12 <= qP12_c11;
      qM12_c12 <= qM12_c11;
    end
    if (ce_13) begin
      expR0_c13 <= expR0_c12;
      sR_c13 <= sR_c12;
      exnR0_c13 <= exnR0_c12;
      D_c13 <= D_c12;
      betaw10_c13 <= betaw10_c12;
      q10_copy23_c13 <= q10_copy23_c12;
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
      qP17_c13 <= qP17_c12;
      qM17_c13 <= qM17_c12;
      qP16_c13 <= qP16_c12;
      qM16_c13 <= qM16_c12;
      qP15_c13 <= qP15_c12;
      qM15_c13 <= qM15_c12;
      qP14_c13 <= qP14_c12;
      qM14_c13 <= qM14_c12;
      qP13_c13 <= qP13_c12;
      qM13_c13 <= qM13_c12;
      qP12_c13 <= qP12_c12;
      qM12_c13 <= qM12_c12;
      qP11_c13 <= qP11_c12;
      qM11_c13 <= qM11_c12;
    end
    if (ce_14) begin
      expR0_c14 <= expR0_c13;
      sR_c14 <= sR_c13;
      exnR0_c14 <= exnR0_c13;
      D_c14 <= D_c13;
      betaw9_c14 <= betaw9_c13;
      q9_c14 <= q9_c13;
      absq9D_c14 <= absq9D_c13;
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
      qP17_c14 <= qP17_c13;
      qM17_c14 <= qM17_c13;
      qP16_c14 <= qP16_c13;
      qM16_c14 <= qM16_c13;
      qP15_c14 <= qP15_c13;
      qM15_c14 <= qM15_c13;
      qP14_c14 <= qP14_c13;
      qM14_c14 <= qM14_c13;
      qP13_c14 <= qP13_c13;
      qM13_c14 <= qM13_c13;
      qP12_c14 <= qP12_c13;
      qM12_c14 <= qM12_c13;
      qP11_c14 <= qP11_c13;
      qM11_c14 <= qM11_c13;
      qP10_c14 <= qP10_c13;
      qM10_c14 <= qM10_c13;
      qP9_c14 <= qP9_c13;
      qM9_c14 <= qM9_c13;
    end
    if (ce_15) begin
      expR0_c15 <= expR0_c14;
      sR_c15 <= sR_c14;
      exnR0_c15 <= exnR0_c14;
      D_c15 <= D_c14;
      betaw7_c15 <= betaw7_c14;
      q7_copy26_c15 <= q7_copy26_c14;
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
      qP16_c15 <= qP16_c14;
      qM16_c15 <= qM16_c14;
      qP15_c15 <= qP15_c14;
      qM15_c15 <= qM15_c14;
      qP14_c15 <= qP14_c14;
      qM14_c15 <= qM14_c14;
      qP13_c15 <= qP13_c14;
      qM13_c15 <= qM13_c14;
      qP12_c15 <= qP12_c14;
      qM12_c15 <= qM12_c14;
      qP11_c15 <= qP11_c14;
      qM11_c15 <= qM11_c14;
      qP10_c15 <= qP10_c14;
      qM10_c15 <= qM10_c14;
      qP9_c15 <= qP9_c14;
      qM9_c15 <= qM9_c14;
      qP8_c15 <= qP8_c14;
      qM8_c15 <= qM8_c14;
    end
    if (ce_16) begin
      expR0_c16 <= expR0_c15;
      sR_c16 <= sR_c15;
      exnR0_c16 <= exnR0_c15;
      D_c16 <= D_c15;
      betaw6_c16 <= betaw6_c15;
      q6_c16 <= q6_c15;
      absq6D_c16 <= absq6D_c15;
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
      qP15_c16 <= qP15_c15;
      qM15_c16 <= qM15_c15;
      qP14_c16 <= qP14_c15;
      qM14_c16 <= qM14_c15;
      qP13_c16 <= qP13_c15;
      qM13_c16 <= qM13_c15;
      qP12_c16 <= qP12_c15;
      qM12_c16 <= qM12_c15;
      qP11_c16 <= qP11_c15;
      qM11_c16 <= qM11_c15;
      qP10_c16 <= qP10_c15;
      qM10_c16 <= qM10_c15;
      qP9_c16 <= qP9_c15;
      qM9_c16 <= qM9_c15;
      qP8_c16 <= qP8_c15;
      qM8_c16 <= qM8_c15;
      qP7_c16 <= qP7_c15;
      qM7_c16 <= qM7_c15;
      qP6_c16 <= qP6_c15;
      qM6_c16 <= qM6_c15;
    end
    if (ce_17) begin
      expR0_c17 <= expR0_c16;
      sR_c17 <= sR_c16;
      exnR0_c17 <= exnR0_c16;
      D_c17 <= D_c16;
      betaw5_c17 <= betaw5_c16;
      q5_c17 <= q5_c16;
      absq5D_c17 <= absq5D_c16;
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
      qP14_c17 <= qP14_c16;
      qM14_c17 <= qM14_c16;
      qP13_c17 <= qP13_c16;
      qM13_c17 <= qM13_c16;
      qP12_c17 <= qP12_c16;
      qM12_c17 <= qM12_c16;
      qP11_c17 <= qP11_c16;
      qM11_c17 <= qM11_c16;
      qP10_c17 <= qP10_c16;
      qM10_c17 <= qM10_c16;
      qP9_c17 <= qP9_c16;
      qM9_c17 <= qM9_c16;
      qP8_c17 <= qP8_c16;
      qM8_c17 <= qM8_c16;
      qP7_c17 <= qP7_c16;
      qM7_c17 <= qM7_c16;
      qP6_c17 <= qP6_c16;
      qM6_c17 <= qM6_c16;
      qP5_c17 <= qP5_c16;
      qM5_c17 <= qM5_c16;
    end
    if (ce_18) begin
      expR0_c18 <= expR0_c17;
      sR_c18 <= sR_c17;
      exnR0_c18 <= exnR0_c17;
      D_c18 <= D_c17;
      betaw3_c18 <= betaw3_c17;
      q3_copy30_c18 <= q3_copy30_c17;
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
      qP13_c18 <= qP13_c17;
      qM13_c18 <= qM13_c17;
      qP12_c18 <= qP12_c17;
      qM12_c18 <= qM12_c17;
      qP11_c18 <= qP11_c17;
      qM11_c18 <= qM11_c17;
      qP10_c18 <= qP10_c17;
      qM10_c18 <= qM10_c17;
      qP9_c18 <= qP9_c17;
      qM9_c18 <= qM9_c17;
      qP8_c18 <= qP8_c17;
      qM8_c18 <= qM8_c17;
      qP7_c18 <= qP7_c17;
      qM7_c18 <= qM7_c17;
      qP6_c18 <= qP6_c17;
      qM6_c18 <= qM6_c17;
      qP5_c18 <= qP5_c17;
      qM5_c18 <= qM5_c17;
      qP4_c18 <= qP4_c17;
      qM4_c18 <= qM4_c17;
    end
    if (ce_19) begin
      expR0_c19 <= expR0_c18;
      sR_c19 <= sR_c18;
      exnR0_c19 <= exnR0_c18;
      D_c19 <= D_c18;
      betaw2_c19 <= betaw2_c18;
      q2_c19 <= q2_c18;
      absq2D_c19 <= absq2D_c18;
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
      qP12_c19 <= qP12_c18;
      qM12_c19 <= qM12_c18;
      qP11_c19 <= qP11_c18;
      qM11_c19 <= qM11_c18;
      qP10_c19 <= qP10_c18;
      qM10_c19 <= qM10_c18;
      qP9_c19 <= qP9_c18;
      qM9_c19 <= qM9_c18;
      qP8_c19 <= qP8_c18;
      qM8_c19 <= qM8_c18;
      qP7_c19 <= qP7_c18;
      qM7_c19 <= qM7_c18;
      qP6_c19 <= qP6_c18;
      qM6_c19 <= qM6_c18;
      qP5_c19 <= qP5_c18;
      qM5_c19 <= qM5_c18;
      qP4_c19 <= qP4_c18;
      qM4_c19 <= qM4_c18;
      qP3_c19 <= qP3_c18;
      qM3_c19 <= qM3_c18;
      qP2_c19 <= qP2_c18;
      qM2_c19 <= qM2_c18;
    end
    if (ce_20) begin
      expR0_c20 <= expR0_c19;
      sR_c20 <= sR_c19;
      exnR0_c20 <= exnR0_c19;
      qP_c20 <= qP_c19;
      qM_c20 <= qM_c19;
    end
  end
endmodule
