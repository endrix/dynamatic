`timescale 1ns/1ps
// FloPoCo's double-precision multiplier of the VHDL route, 56 stages
// (FloatingPointMultiplier_64_2_046000 and the entities it instantiates,
// data/vhdl/support/flopoco_ip_cores.vhd, as GHDL binds them), translated
// from the VHDL source to Verilog entity for entity and signal for signal: a
// signal name's _cN is its pipeline stage, a register of stage N takes its
// _c(N-1) value under ce_N, and no register is reset (as in the VHDL). The
// significand product, FloPoCo's bit heap in the VHDL, is written with
// multiplies here, over the same stages (its module says how). Operands and
// result are FloPoCo's format: two exception bits, sign, exponent, fraction.

// The 53x53-bit product of the significands in 33 stages: the VHDL entity's
// bit heap (DSP blocks and LUT multipliers summed by compressors and a
// pipelined adder, the whole of it 33 stages deep) written as multiplies: X
// times each 17-bit slice of Y (4 slices, the last the bits left) at stage 0,
// the partial products registered at stage 1 and summed there, the sum
// registered at stage 2 and delayed to stage 33.
module IntMultiplier_53x53_106_Freq800_uid5 (
  input clk, input ce_1, input ce_2, input ce_3, input ce_4, input ce_5, input ce_6, input ce_7, input ce_8, input ce_9, input ce_10, input ce_11, input ce_12, input ce_13, input ce_14, input ce_15, input ce_16, input ce_17, input ce_18, input ce_19, input ce_20, input ce_21, input ce_22, input ce_23, input ce_24, input ce_25, input ce_26, input ce_27, input ce_28, input ce_29, input ce_30, input ce_31, input ce_32, input ce_33,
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
  reg [105:0] prod_c2, prod_c3, prod_c4, prod_c5, prod_c6, prod_c7, prod_c8, prod_c9, prod_c10, prod_c11, prod_c12, prod_c13, prod_c14, prod_c15, prod_c16, prod_c17, prod_c18, prod_c19, prod_c20, prod_c21, prod_c22, prod_c23, prod_c24, prod_c25, prod_c26, prod_c27, prod_c28, prod_c29, prod_c30, prod_c31, prod_c32, prod_c33;

  always @(posedge clk) begin
    if (ce_1) begin
      pp0_c1 <= pp0_c0;
      pp1_c1 <= pp1_c0;
      pp2_c1 <= pp2_c0;
      pp3_c1 <= pp3_c0;
    end
    if (ce_2) prod_c2 <= prod_c1;
    if (ce_3) prod_c3 <= prod_c2;
    if (ce_4) prod_c4 <= prod_c3;
    if (ce_5) prod_c5 <= prod_c4;
    if (ce_6) prod_c6 <= prod_c5;
    if (ce_7) prod_c7 <= prod_c6;
    if (ce_8) prod_c8 <= prod_c7;
    if (ce_9) prod_c9 <= prod_c8;
    if (ce_10) prod_c10 <= prod_c9;
    if (ce_11) prod_c11 <= prod_c10;
    if (ce_12) prod_c12 <= prod_c11;
    if (ce_13) prod_c13 <= prod_c12;
    if (ce_14) prod_c14 <= prod_c13;
    if (ce_15) prod_c15 <= prod_c14;
    if (ce_16) prod_c16 <= prod_c15;
    if (ce_17) prod_c17 <= prod_c16;
    if (ce_18) prod_c18 <= prod_c17;
    if (ce_19) prod_c19 <= prod_c18;
    if (ce_20) prod_c20 <= prod_c19;
    if (ce_21) prod_c21 <= prod_c20;
    if (ce_22) prod_c22 <= prod_c21;
    if (ce_23) prod_c23 <= prod_c22;
    if (ce_24) prod_c24 <= prod_c23;
    if (ce_25) prod_c25 <= prod_c24;
    if (ce_26) prod_c26 <= prod_c25;
    if (ce_27) prod_c27 <= prod_c26;
    if (ce_28) prod_c28 <= prod_c27;
    if (ce_29) prod_c29 <= prod_c28;
    if (ce_30) prod_c30 <= prod_c29;
    if (ce_31) prod_c31 <= prod_c30;
    if (ce_32) prod_c32 <= prod_c31;
    if (ce_33) prod_c33 <= prod_c32;
  end

  assign R = prod_c33;
endmodule

// X + Y + Cin on 65 bits, pipelined as the VHDL: in chunks, each chunk summed
// at its stage with the carry of the one below. Pipeline depth 56 cycles
// (FloPoCo's target: Kintex7 at 800 MHz). FloPoCo operator by Bogdan Pasca,
// Florent de Dinechin (2008-2016).
module IntAdder_65_Freq800_uid975 (
  input clk, input ce_1, input ce_2, input ce_3, input ce_4, input ce_5, input ce_6, input ce_7, input ce_8, input ce_9, input ce_10, input ce_11, input ce_12, input ce_13, input ce_14, input ce_15, input ce_16, input ce_17, input ce_18, input ce_19, input ce_20, input ce_21, input ce_22, input ce_23, input ce_24, input ce_25, input ce_26, input ce_27, input ce_28, input ce_29, input ce_30, input ce_31, input ce_32, input ce_33, input ce_34, input ce_35, input ce_36, input ce_37, input ce_38, input ce_39, input ce_40, input ce_41, input ce_42, input ce_43, input ce_44, input ce_45, input ce_46, input ce_47, input ce_48, input ce_49, input ce_50, input ce_51, input ce_52, input ce_53, input ce_54, input ce_55, input ce_56,
  input [64:0] X,
  input [64:0] Y,
  input Cin,
  output [64:0] R
);
  wire Cin_1_c34;
  reg Cin_1_c35;
  wire [3:0] X_1_c33;
  reg [3:0] X_1_c34, X_1_c35;
  wire [3:0] Y_1_c0;
  reg [3:0] Y_1_c1, Y_1_c2, Y_1_c3, Y_1_c4, Y_1_c5, Y_1_c6, Y_1_c7, Y_1_c8, Y_1_c9, Y_1_c10, Y_1_c11, Y_1_c12, Y_1_c13, Y_1_c14, Y_1_c15, Y_1_c16, Y_1_c17, Y_1_c18, Y_1_c19, Y_1_c20, Y_1_c21, Y_1_c22, Y_1_c23, Y_1_c24, Y_1_c25, Y_1_c26, Y_1_c27, Y_1_c28, Y_1_c29, Y_1_c30, Y_1_c31, Y_1_c32, Y_1_c33, Y_1_c34, Y_1_c35;
  wire [3:0] S_1_c35;
  wire [2:0] R_1_c35;
  reg [2:0] R_1_c36, R_1_c37, R_1_c38, R_1_c39, R_1_c40, R_1_c41, R_1_c42, R_1_c43, R_1_c44, R_1_c45, R_1_c46, R_1_c47, R_1_c48, R_1_c49, R_1_c50, R_1_c51, R_1_c52, R_1_c53, R_1_c54, R_1_c55, R_1_c56;
  wire Cin_2_c35;
  reg Cin_2_c36;
  wire [3:0] X_2_c33;
  reg [3:0] X_2_c34, X_2_c35, X_2_c36;
  wire [3:0] Y_2_c0;
  reg [3:0] Y_2_c1, Y_2_c2, Y_2_c3, Y_2_c4, Y_2_c5, Y_2_c6, Y_2_c7, Y_2_c8, Y_2_c9, Y_2_c10, Y_2_c11, Y_2_c12, Y_2_c13, Y_2_c14, Y_2_c15, Y_2_c16, Y_2_c17, Y_2_c18, Y_2_c19, Y_2_c20, Y_2_c21, Y_2_c22, Y_2_c23, Y_2_c24, Y_2_c25, Y_2_c26, Y_2_c27, Y_2_c28, Y_2_c29, Y_2_c30, Y_2_c31, Y_2_c32, Y_2_c33, Y_2_c34, Y_2_c35, Y_2_c36;
  wire [3:0] S_2_c36;
  wire [2:0] R_2_c36;
  reg [2:0] R_2_c37, R_2_c38, R_2_c39, R_2_c40, R_2_c41, R_2_c42, R_2_c43, R_2_c44, R_2_c45, R_2_c46, R_2_c47, R_2_c48, R_2_c49, R_2_c50, R_2_c51, R_2_c52, R_2_c53, R_2_c54, R_2_c55, R_2_c56;
  wire Cin_3_c36;
  reg Cin_3_c37;
  wire [3:0] X_3_c33;
  reg [3:0] X_3_c34, X_3_c35, X_3_c36, X_3_c37;
  wire [3:0] Y_3_c0;
  reg [3:0] Y_3_c1, Y_3_c2, Y_3_c3, Y_3_c4, Y_3_c5, Y_3_c6, Y_3_c7, Y_3_c8, Y_3_c9, Y_3_c10, Y_3_c11, Y_3_c12, Y_3_c13, Y_3_c14, Y_3_c15, Y_3_c16, Y_3_c17, Y_3_c18, Y_3_c19, Y_3_c20, Y_3_c21, Y_3_c22, Y_3_c23, Y_3_c24, Y_3_c25, Y_3_c26, Y_3_c27, Y_3_c28, Y_3_c29, Y_3_c30, Y_3_c31, Y_3_c32, Y_3_c33, Y_3_c34, Y_3_c35, Y_3_c36, Y_3_c37;
  wire [3:0] S_3_c37;
  wire [2:0] R_3_c37;
  reg [2:0] R_3_c38, R_3_c39, R_3_c40, R_3_c41, R_3_c42, R_3_c43, R_3_c44, R_3_c45, R_3_c46, R_3_c47, R_3_c48, R_3_c49, R_3_c50, R_3_c51, R_3_c52, R_3_c53, R_3_c54, R_3_c55, R_3_c56;
  wire Cin_4_c37;
  reg Cin_4_c38;
  wire [3:0] X_4_c33;
  reg [3:0] X_4_c34, X_4_c35, X_4_c36, X_4_c37, X_4_c38;
  wire [3:0] Y_4_c0;
  reg [3:0] Y_4_c1, Y_4_c2, Y_4_c3, Y_4_c4, Y_4_c5, Y_4_c6, Y_4_c7, Y_4_c8, Y_4_c9, Y_4_c10, Y_4_c11, Y_4_c12, Y_4_c13, Y_4_c14, Y_4_c15, Y_4_c16, Y_4_c17, Y_4_c18, Y_4_c19, Y_4_c20, Y_4_c21, Y_4_c22, Y_4_c23, Y_4_c24, Y_4_c25, Y_4_c26, Y_4_c27, Y_4_c28, Y_4_c29, Y_4_c30, Y_4_c31, Y_4_c32, Y_4_c33, Y_4_c34, Y_4_c35, Y_4_c36, Y_4_c37, Y_4_c38;
  wire [3:0] S_4_c38;
  wire [2:0] R_4_c38;
  reg [2:0] R_4_c39, R_4_c40, R_4_c41, R_4_c42, R_4_c43, R_4_c44, R_4_c45, R_4_c46, R_4_c47, R_4_c48, R_4_c49, R_4_c50, R_4_c51, R_4_c52, R_4_c53, R_4_c54, R_4_c55, R_4_c56;
  wire Cin_5_c38;
  reg Cin_5_c39;
  wire [3:0] X_5_c33;
  reg [3:0] X_5_c34, X_5_c35, X_5_c36, X_5_c37, X_5_c38, X_5_c39;
  wire [3:0] Y_5_c0;
  reg [3:0] Y_5_c1, Y_5_c2, Y_5_c3, Y_5_c4, Y_5_c5, Y_5_c6, Y_5_c7, Y_5_c8, Y_5_c9, Y_5_c10, Y_5_c11, Y_5_c12, Y_5_c13, Y_5_c14, Y_5_c15, Y_5_c16, Y_5_c17, Y_5_c18, Y_5_c19, Y_5_c20, Y_5_c21, Y_5_c22, Y_5_c23, Y_5_c24, Y_5_c25, Y_5_c26, Y_5_c27, Y_5_c28, Y_5_c29, Y_5_c30, Y_5_c31, Y_5_c32, Y_5_c33, Y_5_c34, Y_5_c35, Y_5_c36, Y_5_c37, Y_5_c38, Y_5_c39;
  wire [3:0] S_5_c39;
  wire [2:0] R_5_c39;
  reg [2:0] R_5_c40, R_5_c41, R_5_c42, R_5_c43, R_5_c44, R_5_c45, R_5_c46, R_5_c47, R_5_c48, R_5_c49, R_5_c50, R_5_c51, R_5_c52, R_5_c53, R_5_c54, R_5_c55, R_5_c56;
  wire Cin_6_c39;
  reg Cin_6_c40;
  wire [3:0] X_6_c33;
  reg [3:0] X_6_c34, X_6_c35, X_6_c36, X_6_c37, X_6_c38, X_6_c39, X_6_c40;
  wire [3:0] Y_6_c0;
  reg [3:0] Y_6_c1, Y_6_c2, Y_6_c3, Y_6_c4, Y_6_c5, Y_6_c6, Y_6_c7, Y_6_c8, Y_6_c9, Y_6_c10, Y_6_c11, Y_6_c12, Y_6_c13, Y_6_c14, Y_6_c15, Y_6_c16, Y_6_c17, Y_6_c18, Y_6_c19, Y_6_c20, Y_6_c21, Y_6_c22, Y_6_c23, Y_6_c24, Y_6_c25, Y_6_c26, Y_6_c27, Y_6_c28, Y_6_c29, Y_6_c30, Y_6_c31, Y_6_c32, Y_6_c33, Y_6_c34, Y_6_c35, Y_6_c36, Y_6_c37, Y_6_c38, Y_6_c39, Y_6_c40;
  wire [3:0] S_6_c40;
  wire [2:0] R_6_c40;
  reg [2:0] R_6_c41, R_6_c42, R_6_c43, R_6_c44, R_6_c45, R_6_c46, R_6_c47, R_6_c48, R_6_c49, R_6_c50, R_6_c51, R_6_c52, R_6_c53, R_6_c54, R_6_c55, R_6_c56;
  wire Cin_7_c40;
  reg Cin_7_c41;
  wire [3:0] X_7_c33;
  reg [3:0] X_7_c34, X_7_c35, X_7_c36, X_7_c37, X_7_c38, X_7_c39, X_7_c40, X_7_c41;
  wire [3:0] Y_7_c0;
  reg [3:0] Y_7_c1, Y_7_c2, Y_7_c3, Y_7_c4, Y_7_c5, Y_7_c6, Y_7_c7, Y_7_c8, Y_7_c9, Y_7_c10, Y_7_c11, Y_7_c12, Y_7_c13, Y_7_c14, Y_7_c15, Y_7_c16, Y_7_c17, Y_7_c18, Y_7_c19, Y_7_c20, Y_7_c21, Y_7_c22, Y_7_c23, Y_7_c24, Y_7_c25, Y_7_c26, Y_7_c27, Y_7_c28, Y_7_c29, Y_7_c30, Y_7_c31, Y_7_c32, Y_7_c33, Y_7_c34, Y_7_c35, Y_7_c36, Y_7_c37, Y_7_c38, Y_7_c39, Y_7_c40, Y_7_c41;
  wire [3:0] S_7_c41;
  wire [2:0] R_7_c41;
  reg [2:0] R_7_c42, R_7_c43, R_7_c44, R_7_c45, R_7_c46, R_7_c47, R_7_c48, R_7_c49, R_7_c50, R_7_c51, R_7_c52, R_7_c53, R_7_c54, R_7_c55, R_7_c56;
  wire Cin_8_c41;
  reg Cin_8_c42;
  wire [3:0] X_8_c33;
  reg [3:0] X_8_c34, X_8_c35, X_8_c36, X_8_c37, X_8_c38, X_8_c39, X_8_c40, X_8_c41, X_8_c42;
  wire [3:0] Y_8_c0;
  reg [3:0] Y_8_c1, Y_8_c2, Y_8_c3, Y_8_c4, Y_8_c5, Y_8_c6, Y_8_c7, Y_8_c8, Y_8_c9, Y_8_c10, Y_8_c11, Y_8_c12, Y_8_c13, Y_8_c14, Y_8_c15, Y_8_c16, Y_8_c17, Y_8_c18, Y_8_c19, Y_8_c20, Y_8_c21, Y_8_c22, Y_8_c23, Y_8_c24, Y_8_c25, Y_8_c26, Y_8_c27, Y_8_c28, Y_8_c29, Y_8_c30, Y_8_c31, Y_8_c32, Y_8_c33, Y_8_c34, Y_8_c35, Y_8_c36, Y_8_c37, Y_8_c38, Y_8_c39, Y_8_c40, Y_8_c41, Y_8_c42;
  wire [3:0] S_8_c42;
  wire [2:0] R_8_c42;
  reg [2:0] R_8_c43, R_8_c44, R_8_c45, R_8_c46, R_8_c47, R_8_c48, R_8_c49, R_8_c50, R_8_c51, R_8_c52, R_8_c53, R_8_c54, R_8_c55, R_8_c56;
  wire Cin_9_c42;
  reg Cin_9_c43;
  wire [3:0] X_9_c33;
  reg [3:0] X_9_c34, X_9_c35, X_9_c36, X_9_c37, X_9_c38, X_9_c39, X_9_c40, X_9_c41, X_9_c42, X_9_c43;
  wire [3:0] Y_9_c0;
  reg [3:0] Y_9_c1, Y_9_c2, Y_9_c3, Y_9_c4, Y_9_c5, Y_9_c6, Y_9_c7, Y_9_c8, Y_9_c9, Y_9_c10, Y_9_c11, Y_9_c12, Y_9_c13, Y_9_c14, Y_9_c15, Y_9_c16, Y_9_c17, Y_9_c18, Y_9_c19, Y_9_c20, Y_9_c21, Y_9_c22, Y_9_c23, Y_9_c24, Y_9_c25, Y_9_c26, Y_9_c27, Y_9_c28, Y_9_c29, Y_9_c30, Y_9_c31, Y_9_c32, Y_9_c33, Y_9_c34, Y_9_c35, Y_9_c36, Y_9_c37, Y_9_c38, Y_9_c39, Y_9_c40, Y_9_c41, Y_9_c42, Y_9_c43;
  wire [3:0] S_9_c43;
  wire [2:0] R_9_c43;
  reg [2:0] R_9_c44, R_9_c45, R_9_c46, R_9_c47, R_9_c48, R_9_c49, R_9_c50, R_9_c51, R_9_c52, R_9_c53, R_9_c54, R_9_c55, R_9_c56;
  wire Cin_10_c43;
  reg Cin_10_c44;
  wire [3:0] X_10_c33;
  reg [3:0] X_10_c34, X_10_c35, X_10_c36, X_10_c37, X_10_c38, X_10_c39, X_10_c40, X_10_c41, X_10_c42, X_10_c43, X_10_c44;
  wire [3:0] Y_10_c0;
  reg [3:0] Y_10_c1, Y_10_c2, Y_10_c3, Y_10_c4, Y_10_c5, Y_10_c6, Y_10_c7, Y_10_c8, Y_10_c9, Y_10_c10, Y_10_c11, Y_10_c12, Y_10_c13, Y_10_c14, Y_10_c15, Y_10_c16, Y_10_c17, Y_10_c18, Y_10_c19, Y_10_c20, Y_10_c21, Y_10_c22, Y_10_c23, Y_10_c24, Y_10_c25, Y_10_c26, Y_10_c27, Y_10_c28, Y_10_c29, Y_10_c30, Y_10_c31, Y_10_c32, Y_10_c33, Y_10_c34, Y_10_c35, Y_10_c36, Y_10_c37, Y_10_c38, Y_10_c39, Y_10_c40, Y_10_c41, Y_10_c42, Y_10_c43, Y_10_c44;
  wire [3:0] S_10_c44;
  wire [2:0] R_10_c44;
  reg [2:0] R_10_c45, R_10_c46, R_10_c47, R_10_c48, R_10_c49, R_10_c50, R_10_c51, R_10_c52, R_10_c53, R_10_c54, R_10_c55, R_10_c56;
  wire Cin_11_c44;
  reg Cin_11_c45;
  wire [3:0] X_11_c33;
  reg [3:0] X_11_c34, X_11_c35, X_11_c36, X_11_c37, X_11_c38, X_11_c39, X_11_c40, X_11_c41, X_11_c42, X_11_c43, X_11_c44, X_11_c45;
  wire [3:0] Y_11_c0;
  reg [3:0] Y_11_c1, Y_11_c2, Y_11_c3, Y_11_c4, Y_11_c5, Y_11_c6, Y_11_c7, Y_11_c8, Y_11_c9, Y_11_c10, Y_11_c11, Y_11_c12, Y_11_c13, Y_11_c14, Y_11_c15, Y_11_c16, Y_11_c17, Y_11_c18, Y_11_c19, Y_11_c20, Y_11_c21, Y_11_c22, Y_11_c23, Y_11_c24, Y_11_c25, Y_11_c26, Y_11_c27, Y_11_c28, Y_11_c29, Y_11_c30, Y_11_c31, Y_11_c32, Y_11_c33, Y_11_c34, Y_11_c35, Y_11_c36, Y_11_c37, Y_11_c38, Y_11_c39, Y_11_c40, Y_11_c41, Y_11_c42, Y_11_c43, Y_11_c44, Y_11_c45;
  wire [3:0] S_11_c45;
  wire [2:0] R_11_c45;
  reg [2:0] R_11_c46, R_11_c47, R_11_c48, R_11_c49, R_11_c50, R_11_c51, R_11_c52, R_11_c53, R_11_c54, R_11_c55, R_11_c56;
  wire Cin_12_c45;
  reg Cin_12_c46;
  wire [3:0] X_12_c33;
  reg [3:0] X_12_c34, X_12_c35, X_12_c36, X_12_c37, X_12_c38, X_12_c39, X_12_c40, X_12_c41, X_12_c42, X_12_c43, X_12_c44, X_12_c45, X_12_c46;
  wire [3:0] Y_12_c0;
  reg [3:0] Y_12_c1, Y_12_c2, Y_12_c3, Y_12_c4, Y_12_c5, Y_12_c6, Y_12_c7, Y_12_c8, Y_12_c9, Y_12_c10, Y_12_c11, Y_12_c12, Y_12_c13, Y_12_c14, Y_12_c15, Y_12_c16, Y_12_c17, Y_12_c18, Y_12_c19, Y_12_c20, Y_12_c21, Y_12_c22, Y_12_c23, Y_12_c24, Y_12_c25, Y_12_c26, Y_12_c27, Y_12_c28, Y_12_c29, Y_12_c30, Y_12_c31, Y_12_c32, Y_12_c33, Y_12_c34, Y_12_c35, Y_12_c36, Y_12_c37, Y_12_c38, Y_12_c39, Y_12_c40, Y_12_c41, Y_12_c42, Y_12_c43, Y_12_c44, Y_12_c45, Y_12_c46;
  wire [3:0] S_12_c46;
  wire [2:0] R_12_c46;
  reg [2:0] R_12_c47, R_12_c48, R_12_c49, R_12_c50, R_12_c51, R_12_c52, R_12_c53, R_12_c54, R_12_c55, R_12_c56;
  wire Cin_13_c46;
  reg Cin_13_c47;
  wire [3:0] X_13_c33;
  reg [3:0] X_13_c34, X_13_c35, X_13_c36, X_13_c37, X_13_c38, X_13_c39, X_13_c40, X_13_c41, X_13_c42, X_13_c43, X_13_c44, X_13_c45, X_13_c46, X_13_c47;
  wire [3:0] Y_13_c0;
  reg [3:0] Y_13_c1, Y_13_c2, Y_13_c3, Y_13_c4, Y_13_c5, Y_13_c6, Y_13_c7, Y_13_c8, Y_13_c9, Y_13_c10, Y_13_c11, Y_13_c12, Y_13_c13, Y_13_c14, Y_13_c15, Y_13_c16, Y_13_c17, Y_13_c18, Y_13_c19, Y_13_c20, Y_13_c21, Y_13_c22, Y_13_c23, Y_13_c24, Y_13_c25, Y_13_c26, Y_13_c27, Y_13_c28, Y_13_c29, Y_13_c30, Y_13_c31, Y_13_c32, Y_13_c33, Y_13_c34, Y_13_c35, Y_13_c36, Y_13_c37, Y_13_c38, Y_13_c39, Y_13_c40, Y_13_c41, Y_13_c42, Y_13_c43, Y_13_c44, Y_13_c45, Y_13_c46, Y_13_c47;
  wire [3:0] S_13_c47;
  wire [2:0] R_13_c47;
  reg [2:0] R_13_c48, R_13_c49, R_13_c50, R_13_c51, R_13_c52, R_13_c53, R_13_c54, R_13_c55, R_13_c56;
  wire Cin_14_c47;
  reg Cin_14_c48;
  wire [3:0] X_14_c33;
  reg [3:0] X_14_c34, X_14_c35, X_14_c36, X_14_c37, X_14_c38, X_14_c39, X_14_c40, X_14_c41, X_14_c42, X_14_c43, X_14_c44, X_14_c45, X_14_c46, X_14_c47, X_14_c48;
  wire [3:0] Y_14_c0;
  reg [3:0] Y_14_c1, Y_14_c2, Y_14_c3, Y_14_c4, Y_14_c5, Y_14_c6, Y_14_c7, Y_14_c8, Y_14_c9, Y_14_c10, Y_14_c11, Y_14_c12, Y_14_c13, Y_14_c14, Y_14_c15, Y_14_c16, Y_14_c17, Y_14_c18, Y_14_c19, Y_14_c20, Y_14_c21, Y_14_c22, Y_14_c23, Y_14_c24, Y_14_c25, Y_14_c26, Y_14_c27, Y_14_c28, Y_14_c29, Y_14_c30, Y_14_c31, Y_14_c32, Y_14_c33, Y_14_c34, Y_14_c35, Y_14_c36, Y_14_c37, Y_14_c38, Y_14_c39, Y_14_c40, Y_14_c41, Y_14_c42, Y_14_c43, Y_14_c44, Y_14_c45, Y_14_c46, Y_14_c47, Y_14_c48;
  wire [3:0] S_14_c48;
  wire [2:0] R_14_c48;
  reg [2:0] R_14_c49, R_14_c50, R_14_c51, R_14_c52, R_14_c53, R_14_c54, R_14_c55, R_14_c56;
  wire Cin_15_c48;
  reg Cin_15_c49;
  wire [3:0] X_15_c33;
  reg [3:0] X_15_c34, X_15_c35, X_15_c36, X_15_c37, X_15_c38, X_15_c39, X_15_c40, X_15_c41, X_15_c42, X_15_c43, X_15_c44, X_15_c45, X_15_c46, X_15_c47, X_15_c48, X_15_c49;
  wire [3:0] Y_15_c0;
  reg [3:0] Y_15_c1, Y_15_c2, Y_15_c3, Y_15_c4, Y_15_c5, Y_15_c6, Y_15_c7, Y_15_c8, Y_15_c9, Y_15_c10, Y_15_c11, Y_15_c12, Y_15_c13, Y_15_c14, Y_15_c15, Y_15_c16, Y_15_c17, Y_15_c18, Y_15_c19, Y_15_c20, Y_15_c21, Y_15_c22, Y_15_c23, Y_15_c24, Y_15_c25, Y_15_c26, Y_15_c27, Y_15_c28, Y_15_c29, Y_15_c30, Y_15_c31, Y_15_c32, Y_15_c33, Y_15_c34, Y_15_c35, Y_15_c36, Y_15_c37, Y_15_c38, Y_15_c39, Y_15_c40, Y_15_c41, Y_15_c42, Y_15_c43, Y_15_c44, Y_15_c45, Y_15_c46, Y_15_c47, Y_15_c48, Y_15_c49;
  wire [3:0] S_15_c49;
  wire [2:0] R_15_c49;
  reg [2:0] R_15_c50, R_15_c51, R_15_c52, R_15_c53, R_15_c54, R_15_c55, R_15_c56;
  wire Cin_16_c49;
  reg Cin_16_c50;
  wire [3:0] X_16_c33;
  reg [3:0] X_16_c34, X_16_c35, X_16_c36, X_16_c37, X_16_c38, X_16_c39, X_16_c40, X_16_c41, X_16_c42, X_16_c43, X_16_c44, X_16_c45, X_16_c46, X_16_c47, X_16_c48, X_16_c49, X_16_c50;
  wire [3:0] Y_16_c0;
  reg [3:0] Y_16_c1, Y_16_c2, Y_16_c3, Y_16_c4, Y_16_c5, Y_16_c6, Y_16_c7, Y_16_c8, Y_16_c9, Y_16_c10, Y_16_c11, Y_16_c12, Y_16_c13, Y_16_c14, Y_16_c15, Y_16_c16, Y_16_c17, Y_16_c18, Y_16_c19, Y_16_c20, Y_16_c21, Y_16_c22, Y_16_c23, Y_16_c24, Y_16_c25, Y_16_c26, Y_16_c27, Y_16_c28, Y_16_c29, Y_16_c30, Y_16_c31, Y_16_c32, Y_16_c33, Y_16_c34, Y_16_c35, Y_16_c36, Y_16_c37, Y_16_c38, Y_16_c39, Y_16_c40, Y_16_c41, Y_16_c42, Y_16_c43, Y_16_c44, Y_16_c45, Y_16_c46, Y_16_c47, Y_16_c48, Y_16_c49, Y_16_c50;
  wire [3:0] S_16_c50;
  wire [2:0] R_16_c50;
  reg [2:0] R_16_c51, R_16_c52, R_16_c53, R_16_c54, R_16_c55, R_16_c56;
  wire Cin_17_c50;
  reg Cin_17_c51;
  wire [3:0] X_17_c33;
  reg [3:0] X_17_c34, X_17_c35, X_17_c36, X_17_c37, X_17_c38, X_17_c39, X_17_c40, X_17_c41, X_17_c42, X_17_c43, X_17_c44, X_17_c45, X_17_c46, X_17_c47, X_17_c48, X_17_c49, X_17_c50, X_17_c51;
  wire [3:0] Y_17_c0;
  reg [3:0] Y_17_c1, Y_17_c2, Y_17_c3, Y_17_c4, Y_17_c5, Y_17_c6, Y_17_c7, Y_17_c8, Y_17_c9, Y_17_c10, Y_17_c11, Y_17_c12, Y_17_c13, Y_17_c14, Y_17_c15, Y_17_c16, Y_17_c17, Y_17_c18, Y_17_c19, Y_17_c20, Y_17_c21, Y_17_c22, Y_17_c23, Y_17_c24, Y_17_c25, Y_17_c26, Y_17_c27, Y_17_c28, Y_17_c29, Y_17_c30, Y_17_c31, Y_17_c32, Y_17_c33, Y_17_c34, Y_17_c35, Y_17_c36, Y_17_c37, Y_17_c38, Y_17_c39, Y_17_c40, Y_17_c41, Y_17_c42, Y_17_c43, Y_17_c44, Y_17_c45, Y_17_c46, Y_17_c47, Y_17_c48, Y_17_c49, Y_17_c50, Y_17_c51;
  wire [3:0] S_17_c51;
  wire [2:0] R_17_c51;
  reg [2:0] R_17_c52, R_17_c53, R_17_c54, R_17_c55, R_17_c56;
  wire Cin_18_c51;
  reg Cin_18_c52;
  wire [3:0] X_18_c33;
  reg [3:0] X_18_c34, X_18_c35, X_18_c36, X_18_c37, X_18_c38, X_18_c39, X_18_c40, X_18_c41, X_18_c42, X_18_c43, X_18_c44, X_18_c45, X_18_c46, X_18_c47, X_18_c48, X_18_c49, X_18_c50, X_18_c51, X_18_c52;
  wire [3:0] Y_18_c0;
  reg [3:0] Y_18_c1, Y_18_c2, Y_18_c3, Y_18_c4, Y_18_c5, Y_18_c6, Y_18_c7, Y_18_c8, Y_18_c9, Y_18_c10, Y_18_c11, Y_18_c12, Y_18_c13, Y_18_c14, Y_18_c15, Y_18_c16, Y_18_c17, Y_18_c18, Y_18_c19, Y_18_c20, Y_18_c21, Y_18_c22, Y_18_c23, Y_18_c24, Y_18_c25, Y_18_c26, Y_18_c27, Y_18_c28, Y_18_c29, Y_18_c30, Y_18_c31, Y_18_c32, Y_18_c33, Y_18_c34, Y_18_c35, Y_18_c36, Y_18_c37, Y_18_c38, Y_18_c39, Y_18_c40, Y_18_c41, Y_18_c42, Y_18_c43, Y_18_c44, Y_18_c45, Y_18_c46, Y_18_c47, Y_18_c48, Y_18_c49, Y_18_c50, Y_18_c51, Y_18_c52;
  wire [3:0] S_18_c52;
  wire [2:0] R_18_c52;
  reg [2:0] R_18_c53, R_18_c54, R_18_c55, R_18_c56;
  wire Cin_19_c52;
  reg Cin_19_c53;
  wire [3:0] X_19_c33;
  reg [3:0] X_19_c34, X_19_c35, X_19_c36, X_19_c37, X_19_c38, X_19_c39, X_19_c40, X_19_c41, X_19_c42, X_19_c43, X_19_c44, X_19_c45, X_19_c46, X_19_c47, X_19_c48, X_19_c49, X_19_c50, X_19_c51, X_19_c52, X_19_c53;
  wire [3:0] Y_19_c0;
  reg [3:0] Y_19_c1, Y_19_c2, Y_19_c3, Y_19_c4, Y_19_c5, Y_19_c6, Y_19_c7, Y_19_c8, Y_19_c9, Y_19_c10, Y_19_c11, Y_19_c12, Y_19_c13, Y_19_c14, Y_19_c15, Y_19_c16, Y_19_c17, Y_19_c18, Y_19_c19, Y_19_c20, Y_19_c21, Y_19_c22, Y_19_c23, Y_19_c24, Y_19_c25, Y_19_c26, Y_19_c27, Y_19_c28, Y_19_c29, Y_19_c30, Y_19_c31, Y_19_c32, Y_19_c33, Y_19_c34, Y_19_c35, Y_19_c36, Y_19_c37, Y_19_c38, Y_19_c39, Y_19_c40, Y_19_c41, Y_19_c42, Y_19_c43, Y_19_c44, Y_19_c45, Y_19_c46, Y_19_c47, Y_19_c48, Y_19_c49, Y_19_c50, Y_19_c51, Y_19_c52, Y_19_c53;
  wire [3:0] S_19_c53;
  wire [2:0] R_19_c53;
  reg [2:0] R_19_c54, R_19_c55, R_19_c56;
  wire Cin_20_c53;
  reg Cin_20_c54;
  wire [3:0] X_20_c33;
  reg [3:0] X_20_c34, X_20_c35, X_20_c36, X_20_c37, X_20_c38, X_20_c39, X_20_c40, X_20_c41, X_20_c42, X_20_c43, X_20_c44, X_20_c45, X_20_c46, X_20_c47, X_20_c48, X_20_c49, X_20_c50, X_20_c51, X_20_c52, X_20_c53, X_20_c54;
  wire [3:0] Y_20_c0;
  reg [3:0] Y_20_c1, Y_20_c2, Y_20_c3, Y_20_c4, Y_20_c5, Y_20_c6, Y_20_c7, Y_20_c8, Y_20_c9, Y_20_c10, Y_20_c11, Y_20_c12, Y_20_c13, Y_20_c14, Y_20_c15, Y_20_c16, Y_20_c17, Y_20_c18, Y_20_c19, Y_20_c20, Y_20_c21, Y_20_c22, Y_20_c23, Y_20_c24, Y_20_c25, Y_20_c26, Y_20_c27, Y_20_c28, Y_20_c29, Y_20_c30, Y_20_c31, Y_20_c32, Y_20_c33, Y_20_c34, Y_20_c35, Y_20_c36, Y_20_c37, Y_20_c38, Y_20_c39, Y_20_c40, Y_20_c41, Y_20_c42, Y_20_c43, Y_20_c44, Y_20_c45, Y_20_c46, Y_20_c47, Y_20_c48, Y_20_c49, Y_20_c50, Y_20_c51, Y_20_c52, Y_20_c53, Y_20_c54;
  wire [3:0] S_20_c54;
  wire [2:0] R_20_c54;
  reg [2:0] R_20_c55, R_20_c56;
  wire Cin_21_c54;
  reg Cin_21_c55, Cin_21_c56;
  wire [3:0] X_21_c33;
  reg [3:0] X_21_c34, X_21_c35, X_21_c36, X_21_c37, X_21_c38, X_21_c39, X_21_c40, X_21_c41, X_21_c42, X_21_c43, X_21_c44, X_21_c45, X_21_c46, X_21_c47, X_21_c48, X_21_c49, X_21_c50, X_21_c51, X_21_c52, X_21_c53, X_21_c54, X_21_c55, X_21_c56;
  wire [3:0] Y_21_c0;
  reg [3:0] Y_21_c1, Y_21_c2, Y_21_c3, Y_21_c4, Y_21_c5, Y_21_c6, Y_21_c7, Y_21_c8, Y_21_c9, Y_21_c10, Y_21_c11, Y_21_c12, Y_21_c13, Y_21_c14, Y_21_c15, Y_21_c16, Y_21_c17, Y_21_c18, Y_21_c19, Y_21_c20, Y_21_c21, Y_21_c22, Y_21_c23, Y_21_c24, Y_21_c25, Y_21_c26, Y_21_c27, Y_21_c28, Y_21_c29, Y_21_c30, Y_21_c31, Y_21_c32, Y_21_c33, Y_21_c34, Y_21_c35, Y_21_c36, Y_21_c37, Y_21_c38, Y_21_c39, Y_21_c40, Y_21_c41, Y_21_c42, Y_21_c43, Y_21_c44, Y_21_c45, Y_21_c46, Y_21_c47, Y_21_c48, Y_21_c49, Y_21_c50, Y_21_c51, Y_21_c52, Y_21_c53, Y_21_c54, Y_21_c55, Y_21_c56;
  wire [3:0] S_21_c56;
  wire [2:0] R_21_c56;
  wire Cin_22_c56;
  wire [2:0] X_22_c33;
  reg [2:0] X_22_c34, X_22_c35, X_22_c36, X_22_c37, X_22_c38, X_22_c39, X_22_c40, X_22_c41, X_22_c42, X_22_c43, X_22_c44, X_22_c45, X_22_c46, X_22_c47, X_22_c48, X_22_c49, X_22_c50, X_22_c51, X_22_c52, X_22_c53, X_22_c54, X_22_c55, X_22_c56;
  wire [2:0] Y_22_c0;
  reg [2:0] Y_22_c1, Y_22_c2, Y_22_c3, Y_22_c4, Y_22_c5, Y_22_c6, Y_22_c7, Y_22_c8, Y_22_c9, Y_22_c10, Y_22_c11, Y_22_c12, Y_22_c13, Y_22_c14, Y_22_c15, Y_22_c16, Y_22_c17, Y_22_c18, Y_22_c19, Y_22_c20, Y_22_c21, Y_22_c22, Y_22_c23, Y_22_c24, Y_22_c25, Y_22_c26, Y_22_c27, Y_22_c28, Y_22_c29, Y_22_c30, Y_22_c31, Y_22_c32, Y_22_c33, Y_22_c34, Y_22_c35, Y_22_c36, Y_22_c37, Y_22_c38, Y_22_c39, Y_22_c40, Y_22_c41, Y_22_c42, Y_22_c43, Y_22_c44, Y_22_c45, Y_22_c46, Y_22_c47, Y_22_c48, Y_22_c49, Y_22_c50, Y_22_c51, Y_22_c52, Y_22_c53, Y_22_c54, Y_22_c55, Y_22_c56;
  wire [2:0] S_22_c56;
  wire [1:0] R_22_c56;
  assign Cin_1_c34 = Cin;
  assign X_1_c33 = {1'b0, X[2:0]};
  assign Y_1_c0 = {1'b0, Y[2:0]};
  assign S_1_c35 = X_1_c35 + Y_1_c35 + {3'b0, Cin_1_c35};
  assign R_1_c35 = S_1_c35[2:0];
  assign Cin_2_c35 = S_1_c35[3];
  assign X_2_c33 = {1'b0, X[5:3]};
  assign Y_2_c0 = {1'b0, Y[5:3]};
  assign S_2_c36 = X_2_c36 + Y_2_c36 + {3'b0, Cin_2_c36};
  assign R_2_c36 = S_2_c36[2:0];
  assign Cin_3_c36 = S_2_c36[3];
  assign X_3_c33 = {1'b0, X[8:6]};
  assign Y_3_c0 = {1'b0, Y[8:6]};
  assign S_3_c37 = X_3_c37 + Y_3_c37 + {3'b0, Cin_3_c37};
  assign R_3_c37 = S_3_c37[2:0];
  assign Cin_4_c37 = S_3_c37[3];
  assign X_4_c33 = {1'b0, X[11:9]};
  assign Y_4_c0 = {1'b0, Y[11:9]};
  assign S_4_c38 = X_4_c38 + Y_4_c38 + {3'b0, Cin_4_c38};
  assign R_4_c38 = S_4_c38[2:0];
  assign Cin_5_c38 = S_4_c38[3];
  assign X_5_c33 = {1'b0, X[14:12]};
  assign Y_5_c0 = {1'b0, Y[14:12]};
  assign S_5_c39 = X_5_c39 + Y_5_c39 + {3'b0, Cin_5_c39};
  assign R_5_c39 = S_5_c39[2:0];
  assign Cin_6_c39 = S_5_c39[3];
  assign X_6_c33 = {1'b0, X[17:15]};
  assign Y_6_c0 = {1'b0, Y[17:15]};
  assign S_6_c40 = X_6_c40 + Y_6_c40 + {3'b0, Cin_6_c40};
  assign R_6_c40 = S_6_c40[2:0];
  assign Cin_7_c40 = S_6_c40[3];
  assign X_7_c33 = {1'b0, X[20:18]};
  assign Y_7_c0 = {1'b0, Y[20:18]};
  assign S_7_c41 = X_7_c41 + Y_7_c41 + {3'b0, Cin_7_c41};
  assign R_7_c41 = S_7_c41[2:0];
  assign Cin_8_c41 = S_7_c41[3];
  assign X_8_c33 = {1'b0, X[23:21]};
  assign Y_8_c0 = {1'b0, Y[23:21]};
  assign S_8_c42 = X_8_c42 + Y_8_c42 + {3'b0, Cin_8_c42};
  assign R_8_c42 = S_8_c42[2:0];
  assign Cin_9_c42 = S_8_c42[3];
  assign X_9_c33 = {1'b0, X[26:24]};
  assign Y_9_c0 = {1'b0, Y[26:24]};
  assign S_9_c43 = X_9_c43 + Y_9_c43 + {3'b0, Cin_9_c43};
  assign R_9_c43 = S_9_c43[2:0];
  assign Cin_10_c43 = S_9_c43[3];
  assign X_10_c33 = {1'b0, X[29:27]};
  assign Y_10_c0 = {1'b0, Y[29:27]};
  assign S_10_c44 = X_10_c44 + Y_10_c44 + {3'b0, Cin_10_c44};
  assign R_10_c44 = S_10_c44[2:0];
  assign Cin_11_c44 = S_10_c44[3];
  assign X_11_c33 = {1'b0, X[32:30]};
  assign Y_11_c0 = {1'b0, Y[32:30]};
  assign S_11_c45 = X_11_c45 + Y_11_c45 + {3'b0, Cin_11_c45};
  assign R_11_c45 = S_11_c45[2:0];
  assign Cin_12_c45 = S_11_c45[3];
  assign X_12_c33 = {1'b0, X[35:33]};
  assign Y_12_c0 = {1'b0, Y[35:33]};
  assign S_12_c46 = X_12_c46 + Y_12_c46 + {3'b0, Cin_12_c46};
  assign R_12_c46 = S_12_c46[2:0];
  assign Cin_13_c46 = S_12_c46[3];
  assign X_13_c33 = {1'b0, X[38:36]};
  assign Y_13_c0 = {1'b0, Y[38:36]};
  assign S_13_c47 = X_13_c47 + Y_13_c47 + {3'b0, Cin_13_c47};
  assign R_13_c47 = S_13_c47[2:0];
  assign Cin_14_c47 = S_13_c47[3];
  assign X_14_c33 = {1'b0, X[41:39]};
  assign Y_14_c0 = {1'b0, Y[41:39]};
  assign S_14_c48 = X_14_c48 + Y_14_c48 + {3'b0, Cin_14_c48};
  assign R_14_c48 = S_14_c48[2:0];
  assign Cin_15_c48 = S_14_c48[3];
  assign X_15_c33 = {1'b0, X[44:42]};
  assign Y_15_c0 = {1'b0, Y[44:42]};
  assign S_15_c49 = X_15_c49 + Y_15_c49 + {3'b0, Cin_15_c49};
  assign R_15_c49 = S_15_c49[2:0];
  assign Cin_16_c49 = S_15_c49[3];
  assign X_16_c33 = {1'b0, X[47:45]};
  assign Y_16_c0 = {1'b0, Y[47:45]};
  assign S_16_c50 = X_16_c50 + Y_16_c50 + {3'b0, Cin_16_c50};
  assign R_16_c50 = S_16_c50[2:0];
  assign Cin_17_c50 = S_16_c50[3];
  assign X_17_c33 = {1'b0, X[50:48]};
  assign Y_17_c0 = {1'b0, Y[50:48]};
  assign S_17_c51 = X_17_c51 + Y_17_c51 + {3'b0, Cin_17_c51};
  assign R_17_c51 = S_17_c51[2:0];
  assign Cin_18_c51 = S_17_c51[3];
  assign X_18_c33 = {1'b0, X[53:51]};
  assign Y_18_c0 = {1'b0, Y[53:51]};
  assign S_18_c52 = X_18_c52 + Y_18_c52 + {3'b0, Cin_18_c52};
  assign R_18_c52 = S_18_c52[2:0];
  assign Cin_19_c52 = S_18_c52[3];
  assign X_19_c33 = {1'b0, X[56:54]};
  assign Y_19_c0 = {1'b0, Y[56:54]};
  assign S_19_c53 = X_19_c53 + Y_19_c53 + {3'b0, Cin_19_c53};
  assign R_19_c53 = S_19_c53[2:0];
  assign Cin_20_c53 = S_19_c53[3];
  assign X_20_c33 = {1'b0, X[59:57]};
  assign Y_20_c0 = {1'b0, Y[59:57]};
  assign S_20_c54 = X_20_c54 + Y_20_c54 + {3'b0, Cin_20_c54};
  assign R_20_c54 = S_20_c54[2:0];
  assign Cin_21_c54 = S_20_c54[3];
  assign X_21_c33 = {1'b0, X[62:60]};
  assign Y_21_c0 = {1'b0, Y[62:60]};
  assign S_21_c56 = X_21_c56 + Y_21_c56 + {3'b0, Cin_21_c56};
  assign R_21_c56 = S_21_c56[2:0];
  assign Cin_22_c56 = S_21_c56[3];
  assign X_22_c33 = {1'b0, X[64:63]};
  assign Y_22_c0 = {1'b0, Y[64:63]};
  assign S_22_c56 = X_22_c56 + Y_22_c56 + {2'b0, Cin_22_c56};
  assign R_22_c56 = S_22_c56[1:0];
  assign R = {R_22_c56, R_21_c56, R_20_c56, R_19_c56, R_18_c56, R_17_c56, R_16_c56, R_15_c56, R_14_c56, R_13_c56, R_12_c56, R_11_c56, R_10_c56, R_9_c56, R_8_c56, R_7_c56, R_6_c56, R_5_c56, R_4_c56, R_3_c56, R_2_c56, R_1_c56};

  always @(posedge clk) begin
    if (ce_1) begin
      Y_1_c1 <= Y_1_c0;
      Y_2_c1 <= Y_2_c0;
      Y_3_c1 <= Y_3_c0;
      Y_4_c1 <= Y_4_c0;
      Y_5_c1 <= Y_5_c0;
      Y_6_c1 <= Y_6_c0;
      Y_7_c1 <= Y_7_c0;
      Y_8_c1 <= Y_8_c0;
      Y_9_c1 <= Y_9_c0;
      Y_10_c1 <= Y_10_c0;
      Y_11_c1 <= Y_11_c0;
      Y_12_c1 <= Y_12_c0;
      Y_13_c1 <= Y_13_c0;
      Y_14_c1 <= Y_14_c0;
      Y_15_c1 <= Y_15_c0;
      Y_16_c1 <= Y_16_c0;
      Y_17_c1 <= Y_17_c0;
      Y_18_c1 <= Y_18_c0;
      Y_19_c1 <= Y_19_c0;
      Y_20_c1 <= Y_20_c0;
      Y_21_c1 <= Y_21_c0;
      Y_22_c1 <= Y_22_c0;
    end
    if (ce_2) begin
      Y_1_c2 <= Y_1_c1;
      Y_2_c2 <= Y_2_c1;
      Y_3_c2 <= Y_3_c1;
      Y_4_c2 <= Y_4_c1;
      Y_5_c2 <= Y_5_c1;
      Y_6_c2 <= Y_6_c1;
      Y_7_c2 <= Y_7_c1;
      Y_8_c2 <= Y_8_c1;
      Y_9_c2 <= Y_9_c1;
      Y_10_c2 <= Y_10_c1;
      Y_11_c2 <= Y_11_c1;
      Y_12_c2 <= Y_12_c1;
      Y_13_c2 <= Y_13_c1;
      Y_14_c2 <= Y_14_c1;
      Y_15_c2 <= Y_15_c1;
      Y_16_c2 <= Y_16_c1;
      Y_17_c2 <= Y_17_c1;
      Y_18_c2 <= Y_18_c1;
      Y_19_c2 <= Y_19_c1;
      Y_20_c2 <= Y_20_c1;
      Y_21_c2 <= Y_21_c1;
      Y_22_c2 <= Y_22_c1;
    end
    if (ce_3) begin
      Y_1_c3 <= Y_1_c2;
      Y_2_c3 <= Y_2_c2;
      Y_3_c3 <= Y_3_c2;
      Y_4_c3 <= Y_4_c2;
      Y_5_c3 <= Y_5_c2;
      Y_6_c3 <= Y_6_c2;
      Y_7_c3 <= Y_7_c2;
      Y_8_c3 <= Y_8_c2;
      Y_9_c3 <= Y_9_c2;
      Y_10_c3 <= Y_10_c2;
      Y_11_c3 <= Y_11_c2;
      Y_12_c3 <= Y_12_c2;
      Y_13_c3 <= Y_13_c2;
      Y_14_c3 <= Y_14_c2;
      Y_15_c3 <= Y_15_c2;
      Y_16_c3 <= Y_16_c2;
      Y_17_c3 <= Y_17_c2;
      Y_18_c3 <= Y_18_c2;
      Y_19_c3 <= Y_19_c2;
      Y_20_c3 <= Y_20_c2;
      Y_21_c3 <= Y_21_c2;
      Y_22_c3 <= Y_22_c2;
    end
    if (ce_4) begin
      Y_1_c4 <= Y_1_c3;
      Y_2_c4 <= Y_2_c3;
      Y_3_c4 <= Y_3_c3;
      Y_4_c4 <= Y_4_c3;
      Y_5_c4 <= Y_5_c3;
      Y_6_c4 <= Y_6_c3;
      Y_7_c4 <= Y_7_c3;
      Y_8_c4 <= Y_8_c3;
      Y_9_c4 <= Y_9_c3;
      Y_10_c4 <= Y_10_c3;
      Y_11_c4 <= Y_11_c3;
      Y_12_c4 <= Y_12_c3;
      Y_13_c4 <= Y_13_c3;
      Y_14_c4 <= Y_14_c3;
      Y_15_c4 <= Y_15_c3;
      Y_16_c4 <= Y_16_c3;
      Y_17_c4 <= Y_17_c3;
      Y_18_c4 <= Y_18_c3;
      Y_19_c4 <= Y_19_c3;
      Y_20_c4 <= Y_20_c3;
      Y_21_c4 <= Y_21_c3;
      Y_22_c4 <= Y_22_c3;
    end
    if (ce_5) begin
      Y_1_c5 <= Y_1_c4;
      Y_2_c5 <= Y_2_c4;
      Y_3_c5 <= Y_3_c4;
      Y_4_c5 <= Y_4_c4;
      Y_5_c5 <= Y_5_c4;
      Y_6_c5 <= Y_6_c4;
      Y_7_c5 <= Y_7_c4;
      Y_8_c5 <= Y_8_c4;
      Y_9_c5 <= Y_9_c4;
      Y_10_c5 <= Y_10_c4;
      Y_11_c5 <= Y_11_c4;
      Y_12_c5 <= Y_12_c4;
      Y_13_c5 <= Y_13_c4;
      Y_14_c5 <= Y_14_c4;
      Y_15_c5 <= Y_15_c4;
      Y_16_c5 <= Y_16_c4;
      Y_17_c5 <= Y_17_c4;
      Y_18_c5 <= Y_18_c4;
      Y_19_c5 <= Y_19_c4;
      Y_20_c5 <= Y_20_c4;
      Y_21_c5 <= Y_21_c4;
      Y_22_c5 <= Y_22_c4;
    end
    if (ce_6) begin
      Y_1_c6 <= Y_1_c5;
      Y_2_c6 <= Y_2_c5;
      Y_3_c6 <= Y_3_c5;
      Y_4_c6 <= Y_4_c5;
      Y_5_c6 <= Y_5_c5;
      Y_6_c6 <= Y_6_c5;
      Y_7_c6 <= Y_7_c5;
      Y_8_c6 <= Y_8_c5;
      Y_9_c6 <= Y_9_c5;
      Y_10_c6 <= Y_10_c5;
      Y_11_c6 <= Y_11_c5;
      Y_12_c6 <= Y_12_c5;
      Y_13_c6 <= Y_13_c5;
      Y_14_c6 <= Y_14_c5;
      Y_15_c6 <= Y_15_c5;
      Y_16_c6 <= Y_16_c5;
      Y_17_c6 <= Y_17_c5;
      Y_18_c6 <= Y_18_c5;
      Y_19_c6 <= Y_19_c5;
      Y_20_c6 <= Y_20_c5;
      Y_21_c6 <= Y_21_c5;
      Y_22_c6 <= Y_22_c5;
    end
    if (ce_7) begin
      Y_1_c7 <= Y_1_c6;
      Y_2_c7 <= Y_2_c6;
      Y_3_c7 <= Y_3_c6;
      Y_4_c7 <= Y_4_c6;
      Y_5_c7 <= Y_5_c6;
      Y_6_c7 <= Y_6_c6;
      Y_7_c7 <= Y_7_c6;
      Y_8_c7 <= Y_8_c6;
      Y_9_c7 <= Y_9_c6;
      Y_10_c7 <= Y_10_c6;
      Y_11_c7 <= Y_11_c6;
      Y_12_c7 <= Y_12_c6;
      Y_13_c7 <= Y_13_c6;
      Y_14_c7 <= Y_14_c6;
      Y_15_c7 <= Y_15_c6;
      Y_16_c7 <= Y_16_c6;
      Y_17_c7 <= Y_17_c6;
      Y_18_c7 <= Y_18_c6;
      Y_19_c7 <= Y_19_c6;
      Y_20_c7 <= Y_20_c6;
      Y_21_c7 <= Y_21_c6;
      Y_22_c7 <= Y_22_c6;
    end
    if (ce_8) begin
      Y_1_c8 <= Y_1_c7;
      Y_2_c8 <= Y_2_c7;
      Y_3_c8 <= Y_3_c7;
      Y_4_c8 <= Y_4_c7;
      Y_5_c8 <= Y_5_c7;
      Y_6_c8 <= Y_6_c7;
      Y_7_c8 <= Y_7_c7;
      Y_8_c8 <= Y_8_c7;
      Y_9_c8 <= Y_9_c7;
      Y_10_c8 <= Y_10_c7;
      Y_11_c8 <= Y_11_c7;
      Y_12_c8 <= Y_12_c7;
      Y_13_c8 <= Y_13_c7;
      Y_14_c8 <= Y_14_c7;
      Y_15_c8 <= Y_15_c7;
      Y_16_c8 <= Y_16_c7;
      Y_17_c8 <= Y_17_c7;
      Y_18_c8 <= Y_18_c7;
      Y_19_c8 <= Y_19_c7;
      Y_20_c8 <= Y_20_c7;
      Y_21_c8 <= Y_21_c7;
      Y_22_c8 <= Y_22_c7;
    end
    if (ce_9) begin
      Y_1_c9 <= Y_1_c8;
      Y_2_c9 <= Y_2_c8;
      Y_3_c9 <= Y_3_c8;
      Y_4_c9 <= Y_4_c8;
      Y_5_c9 <= Y_5_c8;
      Y_6_c9 <= Y_6_c8;
      Y_7_c9 <= Y_7_c8;
      Y_8_c9 <= Y_8_c8;
      Y_9_c9 <= Y_9_c8;
      Y_10_c9 <= Y_10_c8;
      Y_11_c9 <= Y_11_c8;
      Y_12_c9 <= Y_12_c8;
      Y_13_c9 <= Y_13_c8;
      Y_14_c9 <= Y_14_c8;
      Y_15_c9 <= Y_15_c8;
      Y_16_c9 <= Y_16_c8;
      Y_17_c9 <= Y_17_c8;
      Y_18_c9 <= Y_18_c8;
      Y_19_c9 <= Y_19_c8;
      Y_20_c9 <= Y_20_c8;
      Y_21_c9 <= Y_21_c8;
      Y_22_c9 <= Y_22_c8;
    end
    if (ce_10) begin
      Y_1_c10 <= Y_1_c9;
      Y_2_c10 <= Y_2_c9;
      Y_3_c10 <= Y_3_c9;
      Y_4_c10 <= Y_4_c9;
      Y_5_c10 <= Y_5_c9;
      Y_6_c10 <= Y_6_c9;
      Y_7_c10 <= Y_7_c9;
      Y_8_c10 <= Y_8_c9;
      Y_9_c10 <= Y_9_c9;
      Y_10_c10 <= Y_10_c9;
      Y_11_c10 <= Y_11_c9;
      Y_12_c10 <= Y_12_c9;
      Y_13_c10 <= Y_13_c9;
      Y_14_c10 <= Y_14_c9;
      Y_15_c10 <= Y_15_c9;
      Y_16_c10 <= Y_16_c9;
      Y_17_c10 <= Y_17_c9;
      Y_18_c10 <= Y_18_c9;
      Y_19_c10 <= Y_19_c9;
      Y_20_c10 <= Y_20_c9;
      Y_21_c10 <= Y_21_c9;
      Y_22_c10 <= Y_22_c9;
    end
    if (ce_11) begin
      Y_1_c11 <= Y_1_c10;
      Y_2_c11 <= Y_2_c10;
      Y_3_c11 <= Y_3_c10;
      Y_4_c11 <= Y_4_c10;
      Y_5_c11 <= Y_5_c10;
      Y_6_c11 <= Y_6_c10;
      Y_7_c11 <= Y_7_c10;
      Y_8_c11 <= Y_8_c10;
      Y_9_c11 <= Y_9_c10;
      Y_10_c11 <= Y_10_c10;
      Y_11_c11 <= Y_11_c10;
      Y_12_c11 <= Y_12_c10;
      Y_13_c11 <= Y_13_c10;
      Y_14_c11 <= Y_14_c10;
      Y_15_c11 <= Y_15_c10;
      Y_16_c11 <= Y_16_c10;
      Y_17_c11 <= Y_17_c10;
      Y_18_c11 <= Y_18_c10;
      Y_19_c11 <= Y_19_c10;
      Y_20_c11 <= Y_20_c10;
      Y_21_c11 <= Y_21_c10;
      Y_22_c11 <= Y_22_c10;
    end
    if (ce_12) begin
      Y_1_c12 <= Y_1_c11;
      Y_2_c12 <= Y_2_c11;
      Y_3_c12 <= Y_3_c11;
      Y_4_c12 <= Y_4_c11;
      Y_5_c12 <= Y_5_c11;
      Y_6_c12 <= Y_6_c11;
      Y_7_c12 <= Y_7_c11;
      Y_8_c12 <= Y_8_c11;
      Y_9_c12 <= Y_9_c11;
      Y_10_c12 <= Y_10_c11;
      Y_11_c12 <= Y_11_c11;
      Y_12_c12 <= Y_12_c11;
      Y_13_c12 <= Y_13_c11;
      Y_14_c12 <= Y_14_c11;
      Y_15_c12 <= Y_15_c11;
      Y_16_c12 <= Y_16_c11;
      Y_17_c12 <= Y_17_c11;
      Y_18_c12 <= Y_18_c11;
      Y_19_c12 <= Y_19_c11;
      Y_20_c12 <= Y_20_c11;
      Y_21_c12 <= Y_21_c11;
      Y_22_c12 <= Y_22_c11;
    end
    if (ce_13) begin
      Y_1_c13 <= Y_1_c12;
      Y_2_c13 <= Y_2_c12;
      Y_3_c13 <= Y_3_c12;
      Y_4_c13 <= Y_4_c12;
      Y_5_c13 <= Y_5_c12;
      Y_6_c13 <= Y_6_c12;
      Y_7_c13 <= Y_7_c12;
      Y_8_c13 <= Y_8_c12;
      Y_9_c13 <= Y_9_c12;
      Y_10_c13 <= Y_10_c12;
      Y_11_c13 <= Y_11_c12;
      Y_12_c13 <= Y_12_c12;
      Y_13_c13 <= Y_13_c12;
      Y_14_c13 <= Y_14_c12;
      Y_15_c13 <= Y_15_c12;
      Y_16_c13 <= Y_16_c12;
      Y_17_c13 <= Y_17_c12;
      Y_18_c13 <= Y_18_c12;
      Y_19_c13 <= Y_19_c12;
      Y_20_c13 <= Y_20_c12;
      Y_21_c13 <= Y_21_c12;
      Y_22_c13 <= Y_22_c12;
    end
    if (ce_14) begin
      Y_1_c14 <= Y_1_c13;
      Y_2_c14 <= Y_2_c13;
      Y_3_c14 <= Y_3_c13;
      Y_4_c14 <= Y_4_c13;
      Y_5_c14 <= Y_5_c13;
      Y_6_c14 <= Y_6_c13;
      Y_7_c14 <= Y_7_c13;
      Y_8_c14 <= Y_8_c13;
      Y_9_c14 <= Y_9_c13;
      Y_10_c14 <= Y_10_c13;
      Y_11_c14 <= Y_11_c13;
      Y_12_c14 <= Y_12_c13;
      Y_13_c14 <= Y_13_c13;
      Y_14_c14 <= Y_14_c13;
      Y_15_c14 <= Y_15_c13;
      Y_16_c14 <= Y_16_c13;
      Y_17_c14 <= Y_17_c13;
      Y_18_c14 <= Y_18_c13;
      Y_19_c14 <= Y_19_c13;
      Y_20_c14 <= Y_20_c13;
      Y_21_c14 <= Y_21_c13;
      Y_22_c14 <= Y_22_c13;
    end
    if (ce_15) begin
      Y_1_c15 <= Y_1_c14;
      Y_2_c15 <= Y_2_c14;
      Y_3_c15 <= Y_3_c14;
      Y_4_c15 <= Y_4_c14;
      Y_5_c15 <= Y_5_c14;
      Y_6_c15 <= Y_6_c14;
      Y_7_c15 <= Y_7_c14;
      Y_8_c15 <= Y_8_c14;
      Y_9_c15 <= Y_9_c14;
      Y_10_c15 <= Y_10_c14;
      Y_11_c15 <= Y_11_c14;
      Y_12_c15 <= Y_12_c14;
      Y_13_c15 <= Y_13_c14;
      Y_14_c15 <= Y_14_c14;
      Y_15_c15 <= Y_15_c14;
      Y_16_c15 <= Y_16_c14;
      Y_17_c15 <= Y_17_c14;
      Y_18_c15 <= Y_18_c14;
      Y_19_c15 <= Y_19_c14;
      Y_20_c15 <= Y_20_c14;
      Y_21_c15 <= Y_21_c14;
      Y_22_c15 <= Y_22_c14;
    end
    if (ce_16) begin
      Y_1_c16 <= Y_1_c15;
      Y_2_c16 <= Y_2_c15;
      Y_3_c16 <= Y_3_c15;
      Y_4_c16 <= Y_4_c15;
      Y_5_c16 <= Y_5_c15;
      Y_6_c16 <= Y_6_c15;
      Y_7_c16 <= Y_7_c15;
      Y_8_c16 <= Y_8_c15;
      Y_9_c16 <= Y_9_c15;
      Y_10_c16 <= Y_10_c15;
      Y_11_c16 <= Y_11_c15;
      Y_12_c16 <= Y_12_c15;
      Y_13_c16 <= Y_13_c15;
      Y_14_c16 <= Y_14_c15;
      Y_15_c16 <= Y_15_c15;
      Y_16_c16 <= Y_16_c15;
      Y_17_c16 <= Y_17_c15;
      Y_18_c16 <= Y_18_c15;
      Y_19_c16 <= Y_19_c15;
      Y_20_c16 <= Y_20_c15;
      Y_21_c16 <= Y_21_c15;
      Y_22_c16 <= Y_22_c15;
    end
    if (ce_17) begin
      Y_1_c17 <= Y_1_c16;
      Y_2_c17 <= Y_2_c16;
      Y_3_c17 <= Y_3_c16;
      Y_4_c17 <= Y_4_c16;
      Y_5_c17 <= Y_5_c16;
      Y_6_c17 <= Y_6_c16;
      Y_7_c17 <= Y_7_c16;
      Y_8_c17 <= Y_8_c16;
      Y_9_c17 <= Y_9_c16;
      Y_10_c17 <= Y_10_c16;
      Y_11_c17 <= Y_11_c16;
      Y_12_c17 <= Y_12_c16;
      Y_13_c17 <= Y_13_c16;
      Y_14_c17 <= Y_14_c16;
      Y_15_c17 <= Y_15_c16;
      Y_16_c17 <= Y_16_c16;
      Y_17_c17 <= Y_17_c16;
      Y_18_c17 <= Y_18_c16;
      Y_19_c17 <= Y_19_c16;
      Y_20_c17 <= Y_20_c16;
      Y_21_c17 <= Y_21_c16;
      Y_22_c17 <= Y_22_c16;
    end
    if (ce_18) begin
      Y_1_c18 <= Y_1_c17;
      Y_2_c18 <= Y_2_c17;
      Y_3_c18 <= Y_3_c17;
      Y_4_c18 <= Y_4_c17;
      Y_5_c18 <= Y_5_c17;
      Y_6_c18 <= Y_6_c17;
      Y_7_c18 <= Y_7_c17;
      Y_8_c18 <= Y_8_c17;
      Y_9_c18 <= Y_9_c17;
      Y_10_c18 <= Y_10_c17;
      Y_11_c18 <= Y_11_c17;
      Y_12_c18 <= Y_12_c17;
      Y_13_c18 <= Y_13_c17;
      Y_14_c18 <= Y_14_c17;
      Y_15_c18 <= Y_15_c17;
      Y_16_c18 <= Y_16_c17;
      Y_17_c18 <= Y_17_c17;
      Y_18_c18 <= Y_18_c17;
      Y_19_c18 <= Y_19_c17;
      Y_20_c18 <= Y_20_c17;
      Y_21_c18 <= Y_21_c17;
      Y_22_c18 <= Y_22_c17;
    end
    if (ce_19) begin
      Y_1_c19 <= Y_1_c18;
      Y_2_c19 <= Y_2_c18;
      Y_3_c19 <= Y_3_c18;
      Y_4_c19 <= Y_4_c18;
      Y_5_c19 <= Y_5_c18;
      Y_6_c19 <= Y_6_c18;
      Y_7_c19 <= Y_7_c18;
      Y_8_c19 <= Y_8_c18;
      Y_9_c19 <= Y_9_c18;
      Y_10_c19 <= Y_10_c18;
      Y_11_c19 <= Y_11_c18;
      Y_12_c19 <= Y_12_c18;
      Y_13_c19 <= Y_13_c18;
      Y_14_c19 <= Y_14_c18;
      Y_15_c19 <= Y_15_c18;
      Y_16_c19 <= Y_16_c18;
      Y_17_c19 <= Y_17_c18;
      Y_18_c19 <= Y_18_c18;
      Y_19_c19 <= Y_19_c18;
      Y_20_c19 <= Y_20_c18;
      Y_21_c19 <= Y_21_c18;
      Y_22_c19 <= Y_22_c18;
    end
    if (ce_20) begin
      Y_1_c20 <= Y_1_c19;
      Y_2_c20 <= Y_2_c19;
      Y_3_c20 <= Y_3_c19;
      Y_4_c20 <= Y_4_c19;
      Y_5_c20 <= Y_5_c19;
      Y_6_c20 <= Y_6_c19;
      Y_7_c20 <= Y_7_c19;
      Y_8_c20 <= Y_8_c19;
      Y_9_c20 <= Y_9_c19;
      Y_10_c20 <= Y_10_c19;
      Y_11_c20 <= Y_11_c19;
      Y_12_c20 <= Y_12_c19;
      Y_13_c20 <= Y_13_c19;
      Y_14_c20 <= Y_14_c19;
      Y_15_c20 <= Y_15_c19;
      Y_16_c20 <= Y_16_c19;
      Y_17_c20 <= Y_17_c19;
      Y_18_c20 <= Y_18_c19;
      Y_19_c20 <= Y_19_c19;
      Y_20_c20 <= Y_20_c19;
      Y_21_c20 <= Y_21_c19;
      Y_22_c20 <= Y_22_c19;
    end
    if (ce_21) begin
      Y_1_c21 <= Y_1_c20;
      Y_2_c21 <= Y_2_c20;
      Y_3_c21 <= Y_3_c20;
      Y_4_c21 <= Y_4_c20;
      Y_5_c21 <= Y_5_c20;
      Y_6_c21 <= Y_6_c20;
      Y_7_c21 <= Y_7_c20;
      Y_8_c21 <= Y_8_c20;
      Y_9_c21 <= Y_9_c20;
      Y_10_c21 <= Y_10_c20;
      Y_11_c21 <= Y_11_c20;
      Y_12_c21 <= Y_12_c20;
      Y_13_c21 <= Y_13_c20;
      Y_14_c21 <= Y_14_c20;
      Y_15_c21 <= Y_15_c20;
      Y_16_c21 <= Y_16_c20;
      Y_17_c21 <= Y_17_c20;
      Y_18_c21 <= Y_18_c20;
      Y_19_c21 <= Y_19_c20;
      Y_20_c21 <= Y_20_c20;
      Y_21_c21 <= Y_21_c20;
      Y_22_c21 <= Y_22_c20;
    end
    if (ce_22) begin
      Y_1_c22 <= Y_1_c21;
      Y_2_c22 <= Y_2_c21;
      Y_3_c22 <= Y_3_c21;
      Y_4_c22 <= Y_4_c21;
      Y_5_c22 <= Y_5_c21;
      Y_6_c22 <= Y_6_c21;
      Y_7_c22 <= Y_7_c21;
      Y_8_c22 <= Y_8_c21;
      Y_9_c22 <= Y_9_c21;
      Y_10_c22 <= Y_10_c21;
      Y_11_c22 <= Y_11_c21;
      Y_12_c22 <= Y_12_c21;
      Y_13_c22 <= Y_13_c21;
      Y_14_c22 <= Y_14_c21;
      Y_15_c22 <= Y_15_c21;
      Y_16_c22 <= Y_16_c21;
      Y_17_c22 <= Y_17_c21;
      Y_18_c22 <= Y_18_c21;
      Y_19_c22 <= Y_19_c21;
      Y_20_c22 <= Y_20_c21;
      Y_21_c22 <= Y_21_c21;
      Y_22_c22 <= Y_22_c21;
    end
    if (ce_23) begin
      Y_1_c23 <= Y_1_c22;
      Y_2_c23 <= Y_2_c22;
      Y_3_c23 <= Y_3_c22;
      Y_4_c23 <= Y_4_c22;
      Y_5_c23 <= Y_5_c22;
      Y_6_c23 <= Y_6_c22;
      Y_7_c23 <= Y_7_c22;
      Y_8_c23 <= Y_8_c22;
      Y_9_c23 <= Y_9_c22;
      Y_10_c23 <= Y_10_c22;
      Y_11_c23 <= Y_11_c22;
      Y_12_c23 <= Y_12_c22;
      Y_13_c23 <= Y_13_c22;
      Y_14_c23 <= Y_14_c22;
      Y_15_c23 <= Y_15_c22;
      Y_16_c23 <= Y_16_c22;
      Y_17_c23 <= Y_17_c22;
      Y_18_c23 <= Y_18_c22;
      Y_19_c23 <= Y_19_c22;
      Y_20_c23 <= Y_20_c22;
      Y_21_c23 <= Y_21_c22;
      Y_22_c23 <= Y_22_c22;
    end
    if (ce_24) begin
      Y_1_c24 <= Y_1_c23;
      Y_2_c24 <= Y_2_c23;
      Y_3_c24 <= Y_3_c23;
      Y_4_c24 <= Y_4_c23;
      Y_5_c24 <= Y_5_c23;
      Y_6_c24 <= Y_6_c23;
      Y_7_c24 <= Y_7_c23;
      Y_8_c24 <= Y_8_c23;
      Y_9_c24 <= Y_9_c23;
      Y_10_c24 <= Y_10_c23;
      Y_11_c24 <= Y_11_c23;
      Y_12_c24 <= Y_12_c23;
      Y_13_c24 <= Y_13_c23;
      Y_14_c24 <= Y_14_c23;
      Y_15_c24 <= Y_15_c23;
      Y_16_c24 <= Y_16_c23;
      Y_17_c24 <= Y_17_c23;
      Y_18_c24 <= Y_18_c23;
      Y_19_c24 <= Y_19_c23;
      Y_20_c24 <= Y_20_c23;
      Y_21_c24 <= Y_21_c23;
      Y_22_c24 <= Y_22_c23;
    end
    if (ce_25) begin
      Y_1_c25 <= Y_1_c24;
      Y_2_c25 <= Y_2_c24;
      Y_3_c25 <= Y_3_c24;
      Y_4_c25 <= Y_4_c24;
      Y_5_c25 <= Y_5_c24;
      Y_6_c25 <= Y_6_c24;
      Y_7_c25 <= Y_7_c24;
      Y_8_c25 <= Y_8_c24;
      Y_9_c25 <= Y_9_c24;
      Y_10_c25 <= Y_10_c24;
      Y_11_c25 <= Y_11_c24;
      Y_12_c25 <= Y_12_c24;
      Y_13_c25 <= Y_13_c24;
      Y_14_c25 <= Y_14_c24;
      Y_15_c25 <= Y_15_c24;
      Y_16_c25 <= Y_16_c24;
      Y_17_c25 <= Y_17_c24;
      Y_18_c25 <= Y_18_c24;
      Y_19_c25 <= Y_19_c24;
      Y_20_c25 <= Y_20_c24;
      Y_21_c25 <= Y_21_c24;
      Y_22_c25 <= Y_22_c24;
    end
    if (ce_26) begin
      Y_1_c26 <= Y_1_c25;
      Y_2_c26 <= Y_2_c25;
      Y_3_c26 <= Y_3_c25;
      Y_4_c26 <= Y_4_c25;
      Y_5_c26 <= Y_5_c25;
      Y_6_c26 <= Y_6_c25;
      Y_7_c26 <= Y_7_c25;
      Y_8_c26 <= Y_8_c25;
      Y_9_c26 <= Y_9_c25;
      Y_10_c26 <= Y_10_c25;
      Y_11_c26 <= Y_11_c25;
      Y_12_c26 <= Y_12_c25;
      Y_13_c26 <= Y_13_c25;
      Y_14_c26 <= Y_14_c25;
      Y_15_c26 <= Y_15_c25;
      Y_16_c26 <= Y_16_c25;
      Y_17_c26 <= Y_17_c25;
      Y_18_c26 <= Y_18_c25;
      Y_19_c26 <= Y_19_c25;
      Y_20_c26 <= Y_20_c25;
      Y_21_c26 <= Y_21_c25;
      Y_22_c26 <= Y_22_c25;
    end
    if (ce_27) begin
      Y_1_c27 <= Y_1_c26;
      Y_2_c27 <= Y_2_c26;
      Y_3_c27 <= Y_3_c26;
      Y_4_c27 <= Y_4_c26;
      Y_5_c27 <= Y_5_c26;
      Y_6_c27 <= Y_6_c26;
      Y_7_c27 <= Y_7_c26;
      Y_8_c27 <= Y_8_c26;
      Y_9_c27 <= Y_9_c26;
      Y_10_c27 <= Y_10_c26;
      Y_11_c27 <= Y_11_c26;
      Y_12_c27 <= Y_12_c26;
      Y_13_c27 <= Y_13_c26;
      Y_14_c27 <= Y_14_c26;
      Y_15_c27 <= Y_15_c26;
      Y_16_c27 <= Y_16_c26;
      Y_17_c27 <= Y_17_c26;
      Y_18_c27 <= Y_18_c26;
      Y_19_c27 <= Y_19_c26;
      Y_20_c27 <= Y_20_c26;
      Y_21_c27 <= Y_21_c26;
      Y_22_c27 <= Y_22_c26;
    end
    if (ce_28) begin
      Y_1_c28 <= Y_1_c27;
      Y_2_c28 <= Y_2_c27;
      Y_3_c28 <= Y_3_c27;
      Y_4_c28 <= Y_4_c27;
      Y_5_c28 <= Y_5_c27;
      Y_6_c28 <= Y_6_c27;
      Y_7_c28 <= Y_7_c27;
      Y_8_c28 <= Y_8_c27;
      Y_9_c28 <= Y_9_c27;
      Y_10_c28 <= Y_10_c27;
      Y_11_c28 <= Y_11_c27;
      Y_12_c28 <= Y_12_c27;
      Y_13_c28 <= Y_13_c27;
      Y_14_c28 <= Y_14_c27;
      Y_15_c28 <= Y_15_c27;
      Y_16_c28 <= Y_16_c27;
      Y_17_c28 <= Y_17_c27;
      Y_18_c28 <= Y_18_c27;
      Y_19_c28 <= Y_19_c27;
      Y_20_c28 <= Y_20_c27;
      Y_21_c28 <= Y_21_c27;
      Y_22_c28 <= Y_22_c27;
    end
    if (ce_29) begin
      Y_1_c29 <= Y_1_c28;
      Y_2_c29 <= Y_2_c28;
      Y_3_c29 <= Y_3_c28;
      Y_4_c29 <= Y_4_c28;
      Y_5_c29 <= Y_5_c28;
      Y_6_c29 <= Y_6_c28;
      Y_7_c29 <= Y_7_c28;
      Y_8_c29 <= Y_8_c28;
      Y_9_c29 <= Y_9_c28;
      Y_10_c29 <= Y_10_c28;
      Y_11_c29 <= Y_11_c28;
      Y_12_c29 <= Y_12_c28;
      Y_13_c29 <= Y_13_c28;
      Y_14_c29 <= Y_14_c28;
      Y_15_c29 <= Y_15_c28;
      Y_16_c29 <= Y_16_c28;
      Y_17_c29 <= Y_17_c28;
      Y_18_c29 <= Y_18_c28;
      Y_19_c29 <= Y_19_c28;
      Y_20_c29 <= Y_20_c28;
      Y_21_c29 <= Y_21_c28;
      Y_22_c29 <= Y_22_c28;
    end
    if (ce_30) begin
      Y_1_c30 <= Y_1_c29;
      Y_2_c30 <= Y_2_c29;
      Y_3_c30 <= Y_3_c29;
      Y_4_c30 <= Y_4_c29;
      Y_5_c30 <= Y_5_c29;
      Y_6_c30 <= Y_6_c29;
      Y_7_c30 <= Y_7_c29;
      Y_8_c30 <= Y_8_c29;
      Y_9_c30 <= Y_9_c29;
      Y_10_c30 <= Y_10_c29;
      Y_11_c30 <= Y_11_c29;
      Y_12_c30 <= Y_12_c29;
      Y_13_c30 <= Y_13_c29;
      Y_14_c30 <= Y_14_c29;
      Y_15_c30 <= Y_15_c29;
      Y_16_c30 <= Y_16_c29;
      Y_17_c30 <= Y_17_c29;
      Y_18_c30 <= Y_18_c29;
      Y_19_c30 <= Y_19_c29;
      Y_20_c30 <= Y_20_c29;
      Y_21_c30 <= Y_21_c29;
      Y_22_c30 <= Y_22_c29;
    end
    if (ce_31) begin
      Y_1_c31 <= Y_1_c30;
      Y_2_c31 <= Y_2_c30;
      Y_3_c31 <= Y_3_c30;
      Y_4_c31 <= Y_4_c30;
      Y_5_c31 <= Y_5_c30;
      Y_6_c31 <= Y_6_c30;
      Y_7_c31 <= Y_7_c30;
      Y_8_c31 <= Y_8_c30;
      Y_9_c31 <= Y_9_c30;
      Y_10_c31 <= Y_10_c30;
      Y_11_c31 <= Y_11_c30;
      Y_12_c31 <= Y_12_c30;
      Y_13_c31 <= Y_13_c30;
      Y_14_c31 <= Y_14_c30;
      Y_15_c31 <= Y_15_c30;
      Y_16_c31 <= Y_16_c30;
      Y_17_c31 <= Y_17_c30;
      Y_18_c31 <= Y_18_c30;
      Y_19_c31 <= Y_19_c30;
      Y_20_c31 <= Y_20_c30;
      Y_21_c31 <= Y_21_c30;
      Y_22_c31 <= Y_22_c30;
    end
    if (ce_32) begin
      Y_1_c32 <= Y_1_c31;
      Y_2_c32 <= Y_2_c31;
      Y_3_c32 <= Y_3_c31;
      Y_4_c32 <= Y_4_c31;
      Y_5_c32 <= Y_5_c31;
      Y_6_c32 <= Y_6_c31;
      Y_7_c32 <= Y_7_c31;
      Y_8_c32 <= Y_8_c31;
      Y_9_c32 <= Y_9_c31;
      Y_10_c32 <= Y_10_c31;
      Y_11_c32 <= Y_11_c31;
      Y_12_c32 <= Y_12_c31;
      Y_13_c32 <= Y_13_c31;
      Y_14_c32 <= Y_14_c31;
      Y_15_c32 <= Y_15_c31;
      Y_16_c32 <= Y_16_c31;
      Y_17_c32 <= Y_17_c31;
      Y_18_c32 <= Y_18_c31;
      Y_19_c32 <= Y_19_c31;
      Y_20_c32 <= Y_20_c31;
      Y_21_c32 <= Y_21_c31;
      Y_22_c32 <= Y_22_c31;
    end
    if (ce_33) begin
      Y_1_c33 <= Y_1_c32;
      Y_2_c33 <= Y_2_c32;
      Y_3_c33 <= Y_3_c32;
      Y_4_c33 <= Y_4_c32;
      Y_5_c33 <= Y_5_c32;
      Y_6_c33 <= Y_6_c32;
      Y_7_c33 <= Y_7_c32;
      Y_8_c33 <= Y_8_c32;
      Y_9_c33 <= Y_9_c32;
      Y_10_c33 <= Y_10_c32;
      Y_11_c33 <= Y_11_c32;
      Y_12_c33 <= Y_12_c32;
      Y_13_c33 <= Y_13_c32;
      Y_14_c33 <= Y_14_c32;
      Y_15_c33 <= Y_15_c32;
      Y_16_c33 <= Y_16_c32;
      Y_17_c33 <= Y_17_c32;
      Y_18_c33 <= Y_18_c32;
      Y_19_c33 <= Y_19_c32;
      Y_20_c33 <= Y_20_c32;
      Y_21_c33 <= Y_21_c32;
      Y_22_c33 <= Y_22_c32;
    end
    if (ce_34) begin
      X_1_c34 <= X_1_c33;
      Y_1_c34 <= Y_1_c33;
      X_2_c34 <= X_2_c33;
      Y_2_c34 <= Y_2_c33;
      X_3_c34 <= X_3_c33;
      Y_3_c34 <= Y_3_c33;
      X_4_c34 <= X_4_c33;
      Y_4_c34 <= Y_4_c33;
      X_5_c34 <= X_5_c33;
      Y_5_c34 <= Y_5_c33;
      X_6_c34 <= X_6_c33;
      Y_6_c34 <= Y_6_c33;
      X_7_c34 <= X_7_c33;
      Y_7_c34 <= Y_7_c33;
      X_8_c34 <= X_8_c33;
      Y_8_c34 <= Y_8_c33;
      X_9_c34 <= X_9_c33;
      Y_9_c34 <= Y_9_c33;
      X_10_c34 <= X_10_c33;
      Y_10_c34 <= Y_10_c33;
      X_11_c34 <= X_11_c33;
      Y_11_c34 <= Y_11_c33;
      X_12_c34 <= X_12_c33;
      Y_12_c34 <= Y_12_c33;
      X_13_c34 <= X_13_c33;
      Y_13_c34 <= Y_13_c33;
      X_14_c34 <= X_14_c33;
      Y_14_c34 <= Y_14_c33;
      X_15_c34 <= X_15_c33;
      Y_15_c34 <= Y_15_c33;
      X_16_c34 <= X_16_c33;
      Y_16_c34 <= Y_16_c33;
      X_17_c34 <= X_17_c33;
      Y_17_c34 <= Y_17_c33;
      X_18_c34 <= X_18_c33;
      Y_18_c34 <= Y_18_c33;
      X_19_c34 <= X_19_c33;
      Y_19_c34 <= Y_19_c33;
      X_20_c34 <= X_20_c33;
      Y_20_c34 <= Y_20_c33;
      X_21_c34 <= X_21_c33;
      Y_21_c34 <= Y_21_c33;
      X_22_c34 <= X_22_c33;
      Y_22_c34 <= Y_22_c33;
    end
    if (ce_35) begin
      Cin_1_c35 <= Cin_1_c34;
      X_1_c35 <= X_1_c34;
      Y_1_c35 <= Y_1_c34;
      X_2_c35 <= X_2_c34;
      Y_2_c35 <= Y_2_c34;
      X_3_c35 <= X_3_c34;
      Y_3_c35 <= Y_3_c34;
      X_4_c35 <= X_4_c34;
      Y_4_c35 <= Y_4_c34;
      X_5_c35 <= X_5_c34;
      Y_5_c35 <= Y_5_c34;
      X_6_c35 <= X_6_c34;
      Y_6_c35 <= Y_6_c34;
      X_7_c35 <= X_7_c34;
      Y_7_c35 <= Y_7_c34;
      X_8_c35 <= X_8_c34;
      Y_8_c35 <= Y_8_c34;
      X_9_c35 <= X_9_c34;
      Y_9_c35 <= Y_9_c34;
      X_10_c35 <= X_10_c34;
      Y_10_c35 <= Y_10_c34;
      X_11_c35 <= X_11_c34;
      Y_11_c35 <= Y_11_c34;
      X_12_c35 <= X_12_c34;
      Y_12_c35 <= Y_12_c34;
      X_13_c35 <= X_13_c34;
      Y_13_c35 <= Y_13_c34;
      X_14_c35 <= X_14_c34;
      Y_14_c35 <= Y_14_c34;
      X_15_c35 <= X_15_c34;
      Y_15_c35 <= Y_15_c34;
      X_16_c35 <= X_16_c34;
      Y_16_c35 <= Y_16_c34;
      X_17_c35 <= X_17_c34;
      Y_17_c35 <= Y_17_c34;
      X_18_c35 <= X_18_c34;
      Y_18_c35 <= Y_18_c34;
      X_19_c35 <= X_19_c34;
      Y_19_c35 <= Y_19_c34;
      X_20_c35 <= X_20_c34;
      Y_20_c35 <= Y_20_c34;
      X_21_c35 <= X_21_c34;
      Y_21_c35 <= Y_21_c34;
      X_22_c35 <= X_22_c34;
      Y_22_c35 <= Y_22_c34;
    end
    if (ce_36) begin
      R_1_c36 <= R_1_c35;
      Cin_2_c36 <= Cin_2_c35;
      X_2_c36 <= X_2_c35;
      Y_2_c36 <= Y_2_c35;
      X_3_c36 <= X_3_c35;
      Y_3_c36 <= Y_3_c35;
      X_4_c36 <= X_4_c35;
      Y_4_c36 <= Y_4_c35;
      X_5_c36 <= X_5_c35;
      Y_5_c36 <= Y_5_c35;
      X_6_c36 <= X_6_c35;
      Y_6_c36 <= Y_6_c35;
      X_7_c36 <= X_7_c35;
      Y_7_c36 <= Y_7_c35;
      X_8_c36 <= X_8_c35;
      Y_8_c36 <= Y_8_c35;
      X_9_c36 <= X_9_c35;
      Y_9_c36 <= Y_9_c35;
      X_10_c36 <= X_10_c35;
      Y_10_c36 <= Y_10_c35;
      X_11_c36 <= X_11_c35;
      Y_11_c36 <= Y_11_c35;
      X_12_c36 <= X_12_c35;
      Y_12_c36 <= Y_12_c35;
      X_13_c36 <= X_13_c35;
      Y_13_c36 <= Y_13_c35;
      X_14_c36 <= X_14_c35;
      Y_14_c36 <= Y_14_c35;
      X_15_c36 <= X_15_c35;
      Y_15_c36 <= Y_15_c35;
      X_16_c36 <= X_16_c35;
      Y_16_c36 <= Y_16_c35;
      X_17_c36 <= X_17_c35;
      Y_17_c36 <= Y_17_c35;
      X_18_c36 <= X_18_c35;
      Y_18_c36 <= Y_18_c35;
      X_19_c36 <= X_19_c35;
      Y_19_c36 <= Y_19_c35;
      X_20_c36 <= X_20_c35;
      Y_20_c36 <= Y_20_c35;
      X_21_c36 <= X_21_c35;
      Y_21_c36 <= Y_21_c35;
      X_22_c36 <= X_22_c35;
      Y_22_c36 <= Y_22_c35;
    end
    if (ce_37) begin
      R_1_c37 <= R_1_c36;
      R_2_c37 <= R_2_c36;
      Cin_3_c37 <= Cin_3_c36;
      X_3_c37 <= X_3_c36;
      Y_3_c37 <= Y_3_c36;
      X_4_c37 <= X_4_c36;
      Y_4_c37 <= Y_4_c36;
      X_5_c37 <= X_5_c36;
      Y_5_c37 <= Y_5_c36;
      X_6_c37 <= X_6_c36;
      Y_6_c37 <= Y_6_c36;
      X_7_c37 <= X_7_c36;
      Y_7_c37 <= Y_7_c36;
      X_8_c37 <= X_8_c36;
      Y_8_c37 <= Y_8_c36;
      X_9_c37 <= X_9_c36;
      Y_9_c37 <= Y_9_c36;
      X_10_c37 <= X_10_c36;
      Y_10_c37 <= Y_10_c36;
      X_11_c37 <= X_11_c36;
      Y_11_c37 <= Y_11_c36;
      X_12_c37 <= X_12_c36;
      Y_12_c37 <= Y_12_c36;
      X_13_c37 <= X_13_c36;
      Y_13_c37 <= Y_13_c36;
      X_14_c37 <= X_14_c36;
      Y_14_c37 <= Y_14_c36;
      X_15_c37 <= X_15_c36;
      Y_15_c37 <= Y_15_c36;
      X_16_c37 <= X_16_c36;
      Y_16_c37 <= Y_16_c36;
      X_17_c37 <= X_17_c36;
      Y_17_c37 <= Y_17_c36;
      X_18_c37 <= X_18_c36;
      Y_18_c37 <= Y_18_c36;
      X_19_c37 <= X_19_c36;
      Y_19_c37 <= Y_19_c36;
      X_20_c37 <= X_20_c36;
      Y_20_c37 <= Y_20_c36;
      X_21_c37 <= X_21_c36;
      Y_21_c37 <= Y_21_c36;
      X_22_c37 <= X_22_c36;
      Y_22_c37 <= Y_22_c36;
    end
    if (ce_38) begin
      R_1_c38 <= R_1_c37;
      R_2_c38 <= R_2_c37;
      R_3_c38 <= R_3_c37;
      Cin_4_c38 <= Cin_4_c37;
      X_4_c38 <= X_4_c37;
      Y_4_c38 <= Y_4_c37;
      X_5_c38 <= X_5_c37;
      Y_5_c38 <= Y_5_c37;
      X_6_c38 <= X_6_c37;
      Y_6_c38 <= Y_6_c37;
      X_7_c38 <= X_7_c37;
      Y_7_c38 <= Y_7_c37;
      X_8_c38 <= X_8_c37;
      Y_8_c38 <= Y_8_c37;
      X_9_c38 <= X_9_c37;
      Y_9_c38 <= Y_9_c37;
      X_10_c38 <= X_10_c37;
      Y_10_c38 <= Y_10_c37;
      X_11_c38 <= X_11_c37;
      Y_11_c38 <= Y_11_c37;
      X_12_c38 <= X_12_c37;
      Y_12_c38 <= Y_12_c37;
      X_13_c38 <= X_13_c37;
      Y_13_c38 <= Y_13_c37;
      X_14_c38 <= X_14_c37;
      Y_14_c38 <= Y_14_c37;
      X_15_c38 <= X_15_c37;
      Y_15_c38 <= Y_15_c37;
      X_16_c38 <= X_16_c37;
      Y_16_c38 <= Y_16_c37;
      X_17_c38 <= X_17_c37;
      Y_17_c38 <= Y_17_c37;
      X_18_c38 <= X_18_c37;
      Y_18_c38 <= Y_18_c37;
      X_19_c38 <= X_19_c37;
      Y_19_c38 <= Y_19_c37;
      X_20_c38 <= X_20_c37;
      Y_20_c38 <= Y_20_c37;
      X_21_c38 <= X_21_c37;
      Y_21_c38 <= Y_21_c37;
      X_22_c38 <= X_22_c37;
      Y_22_c38 <= Y_22_c37;
    end
    if (ce_39) begin
      R_1_c39 <= R_1_c38;
      R_2_c39 <= R_2_c38;
      R_3_c39 <= R_3_c38;
      R_4_c39 <= R_4_c38;
      Cin_5_c39 <= Cin_5_c38;
      X_5_c39 <= X_5_c38;
      Y_5_c39 <= Y_5_c38;
      X_6_c39 <= X_6_c38;
      Y_6_c39 <= Y_6_c38;
      X_7_c39 <= X_7_c38;
      Y_7_c39 <= Y_7_c38;
      X_8_c39 <= X_8_c38;
      Y_8_c39 <= Y_8_c38;
      X_9_c39 <= X_9_c38;
      Y_9_c39 <= Y_9_c38;
      X_10_c39 <= X_10_c38;
      Y_10_c39 <= Y_10_c38;
      X_11_c39 <= X_11_c38;
      Y_11_c39 <= Y_11_c38;
      X_12_c39 <= X_12_c38;
      Y_12_c39 <= Y_12_c38;
      X_13_c39 <= X_13_c38;
      Y_13_c39 <= Y_13_c38;
      X_14_c39 <= X_14_c38;
      Y_14_c39 <= Y_14_c38;
      X_15_c39 <= X_15_c38;
      Y_15_c39 <= Y_15_c38;
      X_16_c39 <= X_16_c38;
      Y_16_c39 <= Y_16_c38;
      X_17_c39 <= X_17_c38;
      Y_17_c39 <= Y_17_c38;
      X_18_c39 <= X_18_c38;
      Y_18_c39 <= Y_18_c38;
      X_19_c39 <= X_19_c38;
      Y_19_c39 <= Y_19_c38;
      X_20_c39 <= X_20_c38;
      Y_20_c39 <= Y_20_c38;
      X_21_c39 <= X_21_c38;
      Y_21_c39 <= Y_21_c38;
      X_22_c39 <= X_22_c38;
      Y_22_c39 <= Y_22_c38;
    end
    if (ce_40) begin
      R_1_c40 <= R_1_c39;
      R_2_c40 <= R_2_c39;
      R_3_c40 <= R_3_c39;
      R_4_c40 <= R_4_c39;
      R_5_c40 <= R_5_c39;
      Cin_6_c40 <= Cin_6_c39;
      X_6_c40 <= X_6_c39;
      Y_6_c40 <= Y_6_c39;
      X_7_c40 <= X_7_c39;
      Y_7_c40 <= Y_7_c39;
      X_8_c40 <= X_8_c39;
      Y_8_c40 <= Y_8_c39;
      X_9_c40 <= X_9_c39;
      Y_9_c40 <= Y_9_c39;
      X_10_c40 <= X_10_c39;
      Y_10_c40 <= Y_10_c39;
      X_11_c40 <= X_11_c39;
      Y_11_c40 <= Y_11_c39;
      X_12_c40 <= X_12_c39;
      Y_12_c40 <= Y_12_c39;
      X_13_c40 <= X_13_c39;
      Y_13_c40 <= Y_13_c39;
      X_14_c40 <= X_14_c39;
      Y_14_c40 <= Y_14_c39;
      X_15_c40 <= X_15_c39;
      Y_15_c40 <= Y_15_c39;
      X_16_c40 <= X_16_c39;
      Y_16_c40 <= Y_16_c39;
      X_17_c40 <= X_17_c39;
      Y_17_c40 <= Y_17_c39;
      X_18_c40 <= X_18_c39;
      Y_18_c40 <= Y_18_c39;
      X_19_c40 <= X_19_c39;
      Y_19_c40 <= Y_19_c39;
      X_20_c40 <= X_20_c39;
      Y_20_c40 <= Y_20_c39;
      X_21_c40 <= X_21_c39;
      Y_21_c40 <= Y_21_c39;
      X_22_c40 <= X_22_c39;
      Y_22_c40 <= Y_22_c39;
    end
    if (ce_41) begin
      R_1_c41 <= R_1_c40;
      R_2_c41 <= R_2_c40;
      R_3_c41 <= R_3_c40;
      R_4_c41 <= R_4_c40;
      R_5_c41 <= R_5_c40;
      R_6_c41 <= R_6_c40;
      Cin_7_c41 <= Cin_7_c40;
      X_7_c41 <= X_7_c40;
      Y_7_c41 <= Y_7_c40;
      X_8_c41 <= X_8_c40;
      Y_8_c41 <= Y_8_c40;
      X_9_c41 <= X_9_c40;
      Y_9_c41 <= Y_9_c40;
      X_10_c41 <= X_10_c40;
      Y_10_c41 <= Y_10_c40;
      X_11_c41 <= X_11_c40;
      Y_11_c41 <= Y_11_c40;
      X_12_c41 <= X_12_c40;
      Y_12_c41 <= Y_12_c40;
      X_13_c41 <= X_13_c40;
      Y_13_c41 <= Y_13_c40;
      X_14_c41 <= X_14_c40;
      Y_14_c41 <= Y_14_c40;
      X_15_c41 <= X_15_c40;
      Y_15_c41 <= Y_15_c40;
      X_16_c41 <= X_16_c40;
      Y_16_c41 <= Y_16_c40;
      X_17_c41 <= X_17_c40;
      Y_17_c41 <= Y_17_c40;
      X_18_c41 <= X_18_c40;
      Y_18_c41 <= Y_18_c40;
      X_19_c41 <= X_19_c40;
      Y_19_c41 <= Y_19_c40;
      X_20_c41 <= X_20_c40;
      Y_20_c41 <= Y_20_c40;
      X_21_c41 <= X_21_c40;
      Y_21_c41 <= Y_21_c40;
      X_22_c41 <= X_22_c40;
      Y_22_c41 <= Y_22_c40;
    end
    if (ce_42) begin
      R_1_c42 <= R_1_c41;
      R_2_c42 <= R_2_c41;
      R_3_c42 <= R_3_c41;
      R_4_c42 <= R_4_c41;
      R_5_c42 <= R_5_c41;
      R_6_c42 <= R_6_c41;
      R_7_c42 <= R_7_c41;
      Cin_8_c42 <= Cin_8_c41;
      X_8_c42 <= X_8_c41;
      Y_8_c42 <= Y_8_c41;
      X_9_c42 <= X_9_c41;
      Y_9_c42 <= Y_9_c41;
      X_10_c42 <= X_10_c41;
      Y_10_c42 <= Y_10_c41;
      X_11_c42 <= X_11_c41;
      Y_11_c42 <= Y_11_c41;
      X_12_c42 <= X_12_c41;
      Y_12_c42 <= Y_12_c41;
      X_13_c42 <= X_13_c41;
      Y_13_c42 <= Y_13_c41;
      X_14_c42 <= X_14_c41;
      Y_14_c42 <= Y_14_c41;
      X_15_c42 <= X_15_c41;
      Y_15_c42 <= Y_15_c41;
      X_16_c42 <= X_16_c41;
      Y_16_c42 <= Y_16_c41;
      X_17_c42 <= X_17_c41;
      Y_17_c42 <= Y_17_c41;
      X_18_c42 <= X_18_c41;
      Y_18_c42 <= Y_18_c41;
      X_19_c42 <= X_19_c41;
      Y_19_c42 <= Y_19_c41;
      X_20_c42 <= X_20_c41;
      Y_20_c42 <= Y_20_c41;
      X_21_c42 <= X_21_c41;
      Y_21_c42 <= Y_21_c41;
      X_22_c42 <= X_22_c41;
      Y_22_c42 <= Y_22_c41;
    end
    if (ce_43) begin
      R_1_c43 <= R_1_c42;
      R_2_c43 <= R_2_c42;
      R_3_c43 <= R_3_c42;
      R_4_c43 <= R_4_c42;
      R_5_c43 <= R_5_c42;
      R_6_c43 <= R_6_c42;
      R_7_c43 <= R_7_c42;
      R_8_c43 <= R_8_c42;
      Cin_9_c43 <= Cin_9_c42;
      X_9_c43 <= X_9_c42;
      Y_9_c43 <= Y_9_c42;
      X_10_c43 <= X_10_c42;
      Y_10_c43 <= Y_10_c42;
      X_11_c43 <= X_11_c42;
      Y_11_c43 <= Y_11_c42;
      X_12_c43 <= X_12_c42;
      Y_12_c43 <= Y_12_c42;
      X_13_c43 <= X_13_c42;
      Y_13_c43 <= Y_13_c42;
      X_14_c43 <= X_14_c42;
      Y_14_c43 <= Y_14_c42;
      X_15_c43 <= X_15_c42;
      Y_15_c43 <= Y_15_c42;
      X_16_c43 <= X_16_c42;
      Y_16_c43 <= Y_16_c42;
      X_17_c43 <= X_17_c42;
      Y_17_c43 <= Y_17_c42;
      X_18_c43 <= X_18_c42;
      Y_18_c43 <= Y_18_c42;
      X_19_c43 <= X_19_c42;
      Y_19_c43 <= Y_19_c42;
      X_20_c43 <= X_20_c42;
      Y_20_c43 <= Y_20_c42;
      X_21_c43 <= X_21_c42;
      Y_21_c43 <= Y_21_c42;
      X_22_c43 <= X_22_c42;
      Y_22_c43 <= Y_22_c42;
    end
    if (ce_44) begin
      R_1_c44 <= R_1_c43;
      R_2_c44 <= R_2_c43;
      R_3_c44 <= R_3_c43;
      R_4_c44 <= R_4_c43;
      R_5_c44 <= R_5_c43;
      R_6_c44 <= R_6_c43;
      R_7_c44 <= R_7_c43;
      R_8_c44 <= R_8_c43;
      R_9_c44 <= R_9_c43;
      Cin_10_c44 <= Cin_10_c43;
      X_10_c44 <= X_10_c43;
      Y_10_c44 <= Y_10_c43;
      X_11_c44 <= X_11_c43;
      Y_11_c44 <= Y_11_c43;
      X_12_c44 <= X_12_c43;
      Y_12_c44 <= Y_12_c43;
      X_13_c44 <= X_13_c43;
      Y_13_c44 <= Y_13_c43;
      X_14_c44 <= X_14_c43;
      Y_14_c44 <= Y_14_c43;
      X_15_c44 <= X_15_c43;
      Y_15_c44 <= Y_15_c43;
      X_16_c44 <= X_16_c43;
      Y_16_c44 <= Y_16_c43;
      X_17_c44 <= X_17_c43;
      Y_17_c44 <= Y_17_c43;
      X_18_c44 <= X_18_c43;
      Y_18_c44 <= Y_18_c43;
      X_19_c44 <= X_19_c43;
      Y_19_c44 <= Y_19_c43;
      X_20_c44 <= X_20_c43;
      Y_20_c44 <= Y_20_c43;
      X_21_c44 <= X_21_c43;
      Y_21_c44 <= Y_21_c43;
      X_22_c44 <= X_22_c43;
      Y_22_c44 <= Y_22_c43;
    end
    if (ce_45) begin
      R_1_c45 <= R_1_c44;
      R_2_c45 <= R_2_c44;
      R_3_c45 <= R_3_c44;
      R_4_c45 <= R_4_c44;
      R_5_c45 <= R_5_c44;
      R_6_c45 <= R_6_c44;
      R_7_c45 <= R_7_c44;
      R_8_c45 <= R_8_c44;
      R_9_c45 <= R_9_c44;
      R_10_c45 <= R_10_c44;
      Cin_11_c45 <= Cin_11_c44;
      X_11_c45 <= X_11_c44;
      Y_11_c45 <= Y_11_c44;
      X_12_c45 <= X_12_c44;
      Y_12_c45 <= Y_12_c44;
      X_13_c45 <= X_13_c44;
      Y_13_c45 <= Y_13_c44;
      X_14_c45 <= X_14_c44;
      Y_14_c45 <= Y_14_c44;
      X_15_c45 <= X_15_c44;
      Y_15_c45 <= Y_15_c44;
      X_16_c45 <= X_16_c44;
      Y_16_c45 <= Y_16_c44;
      X_17_c45 <= X_17_c44;
      Y_17_c45 <= Y_17_c44;
      X_18_c45 <= X_18_c44;
      Y_18_c45 <= Y_18_c44;
      X_19_c45 <= X_19_c44;
      Y_19_c45 <= Y_19_c44;
      X_20_c45 <= X_20_c44;
      Y_20_c45 <= Y_20_c44;
      X_21_c45 <= X_21_c44;
      Y_21_c45 <= Y_21_c44;
      X_22_c45 <= X_22_c44;
      Y_22_c45 <= Y_22_c44;
    end
    if (ce_46) begin
      R_1_c46 <= R_1_c45;
      R_2_c46 <= R_2_c45;
      R_3_c46 <= R_3_c45;
      R_4_c46 <= R_4_c45;
      R_5_c46 <= R_5_c45;
      R_6_c46 <= R_6_c45;
      R_7_c46 <= R_7_c45;
      R_8_c46 <= R_8_c45;
      R_9_c46 <= R_9_c45;
      R_10_c46 <= R_10_c45;
      R_11_c46 <= R_11_c45;
      Cin_12_c46 <= Cin_12_c45;
      X_12_c46 <= X_12_c45;
      Y_12_c46 <= Y_12_c45;
      X_13_c46 <= X_13_c45;
      Y_13_c46 <= Y_13_c45;
      X_14_c46 <= X_14_c45;
      Y_14_c46 <= Y_14_c45;
      X_15_c46 <= X_15_c45;
      Y_15_c46 <= Y_15_c45;
      X_16_c46 <= X_16_c45;
      Y_16_c46 <= Y_16_c45;
      X_17_c46 <= X_17_c45;
      Y_17_c46 <= Y_17_c45;
      X_18_c46 <= X_18_c45;
      Y_18_c46 <= Y_18_c45;
      X_19_c46 <= X_19_c45;
      Y_19_c46 <= Y_19_c45;
      X_20_c46 <= X_20_c45;
      Y_20_c46 <= Y_20_c45;
      X_21_c46 <= X_21_c45;
      Y_21_c46 <= Y_21_c45;
      X_22_c46 <= X_22_c45;
      Y_22_c46 <= Y_22_c45;
    end
    if (ce_47) begin
      R_1_c47 <= R_1_c46;
      R_2_c47 <= R_2_c46;
      R_3_c47 <= R_3_c46;
      R_4_c47 <= R_4_c46;
      R_5_c47 <= R_5_c46;
      R_6_c47 <= R_6_c46;
      R_7_c47 <= R_7_c46;
      R_8_c47 <= R_8_c46;
      R_9_c47 <= R_9_c46;
      R_10_c47 <= R_10_c46;
      R_11_c47 <= R_11_c46;
      R_12_c47 <= R_12_c46;
      Cin_13_c47 <= Cin_13_c46;
      X_13_c47 <= X_13_c46;
      Y_13_c47 <= Y_13_c46;
      X_14_c47 <= X_14_c46;
      Y_14_c47 <= Y_14_c46;
      X_15_c47 <= X_15_c46;
      Y_15_c47 <= Y_15_c46;
      X_16_c47 <= X_16_c46;
      Y_16_c47 <= Y_16_c46;
      X_17_c47 <= X_17_c46;
      Y_17_c47 <= Y_17_c46;
      X_18_c47 <= X_18_c46;
      Y_18_c47 <= Y_18_c46;
      X_19_c47 <= X_19_c46;
      Y_19_c47 <= Y_19_c46;
      X_20_c47 <= X_20_c46;
      Y_20_c47 <= Y_20_c46;
      X_21_c47 <= X_21_c46;
      Y_21_c47 <= Y_21_c46;
      X_22_c47 <= X_22_c46;
      Y_22_c47 <= Y_22_c46;
    end
    if (ce_48) begin
      R_1_c48 <= R_1_c47;
      R_2_c48 <= R_2_c47;
      R_3_c48 <= R_3_c47;
      R_4_c48 <= R_4_c47;
      R_5_c48 <= R_5_c47;
      R_6_c48 <= R_6_c47;
      R_7_c48 <= R_7_c47;
      R_8_c48 <= R_8_c47;
      R_9_c48 <= R_9_c47;
      R_10_c48 <= R_10_c47;
      R_11_c48 <= R_11_c47;
      R_12_c48 <= R_12_c47;
      R_13_c48 <= R_13_c47;
      Cin_14_c48 <= Cin_14_c47;
      X_14_c48 <= X_14_c47;
      Y_14_c48 <= Y_14_c47;
      X_15_c48 <= X_15_c47;
      Y_15_c48 <= Y_15_c47;
      X_16_c48 <= X_16_c47;
      Y_16_c48 <= Y_16_c47;
      X_17_c48 <= X_17_c47;
      Y_17_c48 <= Y_17_c47;
      X_18_c48 <= X_18_c47;
      Y_18_c48 <= Y_18_c47;
      X_19_c48 <= X_19_c47;
      Y_19_c48 <= Y_19_c47;
      X_20_c48 <= X_20_c47;
      Y_20_c48 <= Y_20_c47;
      X_21_c48 <= X_21_c47;
      Y_21_c48 <= Y_21_c47;
      X_22_c48 <= X_22_c47;
      Y_22_c48 <= Y_22_c47;
    end
    if (ce_49) begin
      R_1_c49 <= R_1_c48;
      R_2_c49 <= R_2_c48;
      R_3_c49 <= R_3_c48;
      R_4_c49 <= R_4_c48;
      R_5_c49 <= R_5_c48;
      R_6_c49 <= R_6_c48;
      R_7_c49 <= R_7_c48;
      R_8_c49 <= R_8_c48;
      R_9_c49 <= R_9_c48;
      R_10_c49 <= R_10_c48;
      R_11_c49 <= R_11_c48;
      R_12_c49 <= R_12_c48;
      R_13_c49 <= R_13_c48;
      R_14_c49 <= R_14_c48;
      Cin_15_c49 <= Cin_15_c48;
      X_15_c49 <= X_15_c48;
      Y_15_c49 <= Y_15_c48;
      X_16_c49 <= X_16_c48;
      Y_16_c49 <= Y_16_c48;
      X_17_c49 <= X_17_c48;
      Y_17_c49 <= Y_17_c48;
      X_18_c49 <= X_18_c48;
      Y_18_c49 <= Y_18_c48;
      X_19_c49 <= X_19_c48;
      Y_19_c49 <= Y_19_c48;
      X_20_c49 <= X_20_c48;
      Y_20_c49 <= Y_20_c48;
      X_21_c49 <= X_21_c48;
      Y_21_c49 <= Y_21_c48;
      X_22_c49 <= X_22_c48;
      Y_22_c49 <= Y_22_c48;
    end
    if (ce_50) begin
      R_1_c50 <= R_1_c49;
      R_2_c50 <= R_2_c49;
      R_3_c50 <= R_3_c49;
      R_4_c50 <= R_4_c49;
      R_5_c50 <= R_5_c49;
      R_6_c50 <= R_6_c49;
      R_7_c50 <= R_7_c49;
      R_8_c50 <= R_8_c49;
      R_9_c50 <= R_9_c49;
      R_10_c50 <= R_10_c49;
      R_11_c50 <= R_11_c49;
      R_12_c50 <= R_12_c49;
      R_13_c50 <= R_13_c49;
      R_14_c50 <= R_14_c49;
      R_15_c50 <= R_15_c49;
      Cin_16_c50 <= Cin_16_c49;
      X_16_c50 <= X_16_c49;
      Y_16_c50 <= Y_16_c49;
      X_17_c50 <= X_17_c49;
      Y_17_c50 <= Y_17_c49;
      X_18_c50 <= X_18_c49;
      Y_18_c50 <= Y_18_c49;
      X_19_c50 <= X_19_c49;
      Y_19_c50 <= Y_19_c49;
      X_20_c50 <= X_20_c49;
      Y_20_c50 <= Y_20_c49;
      X_21_c50 <= X_21_c49;
      Y_21_c50 <= Y_21_c49;
      X_22_c50 <= X_22_c49;
      Y_22_c50 <= Y_22_c49;
    end
    if (ce_51) begin
      R_1_c51 <= R_1_c50;
      R_2_c51 <= R_2_c50;
      R_3_c51 <= R_3_c50;
      R_4_c51 <= R_4_c50;
      R_5_c51 <= R_5_c50;
      R_6_c51 <= R_6_c50;
      R_7_c51 <= R_7_c50;
      R_8_c51 <= R_8_c50;
      R_9_c51 <= R_9_c50;
      R_10_c51 <= R_10_c50;
      R_11_c51 <= R_11_c50;
      R_12_c51 <= R_12_c50;
      R_13_c51 <= R_13_c50;
      R_14_c51 <= R_14_c50;
      R_15_c51 <= R_15_c50;
      R_16_c51 <= R_16_c50;
      Cin_17_c51 <= Cin_17_c50;
      X_17_c51 <= X_17_c50;
      Y_17_c51 <= Y_17_c50;
      X_18_c51 <= X_18_c50;
      Y_18_c51 <= Y_18_c50;
      X_19_c51 <= X_19_c50;
      Y_19_c51 <= Y_19_c50;
      X_20_c51 <= X_20_c50;
      Y_20_c51 <= Y_20_c50;
      X_21_c51 <= X_21_c50;
      Y_21_c51 <= Y_21_c50;
      X_22_c51 <= X_22_c50;
      Y_22_c51 <= Y_22_c50;
    end
    if (ce_52) begin
      R_1_c52 <= R_1_c51;
      R_2_c52 <= R_2_c51;
      R_3_c52 <= R_3_c51;
      R_4_c52 <= R_4_c51;
      R_5_c52 <= R_5_c51;
      R_6_c52 <= R_6_c51;
      R_7_c52 <= R_7_c51;
      R_8_c52 <= R_8_c51;
      R_9_c52 <= R_9_c51;
      R_10_c52 <= R_10_c51;
      R_11_c52 <= R_11_c51;
      R_12_c52 <= R_12_c51;
      R_13_c52 <= R_13_c51;
      R_14_c52 <= R_14_c51;
      R_15_c52 <= R_15_c51;
      R_16_c52 <= R_16_c51;
      R_17_c52 <= R_17_c51;
      Cin_18_c52 <= Cin_18_c51;
      X_18_c52 <= X_18_c51;
      Y_18_c52 <= Y_18_c51;
      X_19_c52 <= X_19_c51;
      Y_19_c52 <= Y_19_c51;
      X_20_c52 <= X_20_c51;
      Y_20_c52 <= Y_20_c51;
      X_21_c52 <= X_21_c51;
      Y_21_c52 <= Y_21_c51;
      X_22_c52 <= X_22_c51;
      Y_22_c52 <= Y_22_c51;
    end
    if (ce_53) begin
      R_1_c53 <= R_1_c52;
      R_2_c53 <= R_2_c52;
      R_3_c53 <= R_3_c52;
      R_4_c53 <= R_4_c52;
      R_5_c53 <= R_5_c52;
      R_6_c53 <= R_6_c52;
      R_7_c53 <= R_7_c52;
      R_8_c53 <= R_8_c52;
      R_9_c53 <= R_9_c52;
      R_10_c53 <= R_10_c52;
      R_11_c53 <= R_11_c52;
      R_12_c53 <= R_12_c52;
      R_13_c53 <= R_13_c52;
      R_14_c53 <= R_14_c52;
      R_15_c53 <= R_15_c52;
      R_16_c53 <= R_16_c52;
      R_17_c53 <= R_17_c52;
      R_18_c53 <= R_18_c52;
      Cin_19_c53 <= Cin_19_c52;
      X_19_c53 <= X_19_c52;
      Y_19_c53 <= Y_19_c52;
      X_20_c53 <= X_20_c52;
      Y_20_c53 <= Y_20_c52;
      X_21_c53 <= X_21_c52;
      Y_21_c53 <= Y_21_c52;
      X_22_c53 <= X_22_c52;
      Y_22_c53 <= Y_22_c52;
    end
    if (ce_54) begin
      R_1_c54 <= R_1_c53;
      R_2_c54 <= R_2_c53;
      R_3_c54 <= R_3_c53;
      R_4_c54 <= R_4_c53;
      R_5_c54 <= R_5_c53;
      R_6_c54 <= R_6_c53;
      R_7_c54 <= R_7_c53;
      R_8_c54 <= R_8_c53;
      R_9_c54 <= R_9_c53;
      R_10_c54 <= R_10_c53;
      R_11_c54 <= R_11_c53;
      R_12_c54 <= R_12_c53;
      R_13_c54 <= R_13_c53;
      R_14_c54 <= R_14_c53;
      R_15_c54 <= R_15_c53;
      R_16_c54 <= R_16_c53;
      R_17_c54 <= R_17_c53;
      R_18_c54 <= R_18_c53;
      R_19_c54 <= R_19_c53;
      Cin_20_c54 <= Cin_20_c53;
      X_20_c54 <= X_20_c53;
      Y_20_c54 <= Y_20_c53;
      X_21_c54 <= X_21_c53;
      Y_21_c54 <= Y_21_c53;
      X_22_c54 <= X_22_c53;
      Y_22_c54 <= Y_22_c53;
    end
    if (ce_55) begin
      R_1_c55 <= R_1_c54;
      R_2_c55 <= R_2_c54;
      R_3_c55 <= R_3_c54;
      R_4_c55 <= R_4_c54;
      R_5_c55 <= R_5_c54;
      R_6_c55 <= R_6_c54;
      R_7_c55 <= R_7_c54;
      R_8_c55 <= R_8_c54;
      R_9_c55 <= R_9_c54;
      R_10_c55 <= R_10_c54;
      R_11_c55 <= R_11_c54;
      R_12_c55 <= R_12_c54;
      R_13_c55 <= R_13_c54;
      R_14_c55 <= R_14_c54;
      R_15_c55 <= R_15_c54;
      R_16_c55 <= R_16_c54;
      R_17_c55 <= R_17_c54;
      R_18_c55 <= R_18_c54;
      R_19_c55 <= R_19_c54;
      R_20_c55 <= R_20_c54;
      Cin_21_c55 <= Cin_21_c54;
      X_21_c55 <= X_21_c54;
      Y_21_c55 <= Y_21_c54;
      X_22_c55 <= X_22_c54;
      Y_22_c55 <= Y_22_c54;
    end
    if (ce_56) begin
      R_1_c56 <= R_1_c55;
      R_2_c56 <= R_2_c55;
      R_3_c56 <= R_3_c55;
      R_4_c56 <= R_4_c55;
      R_5_c56 <= R_5_c55;
      R_6_c56 <= R_6_c55;
      R_7_c56 <= R_7_c55;
      R_8_c56 <= R_8_c55;
      R_9_c56 <= R_9_c55;
      R_10_c56 <= R_10_c55;
      R_11_c56 <= R_11_c55;
      R_12_c56 <= R_12_c55;
      R_13_c56 <= R_13_c55;
      R_14_c56 <= R_14_c55;
      R_15_c56 <= R_15_c55;
      R_16_c56 <= R_16_c55;
      R_17_c56 <= R_17_c55;
      R_18_c56 <= R_18_c55;
      R_19_c56 <= R_19_c55;
      R_20_c56 <= R_20_c55;
      Cin_21_c56 <= Cin_21_c55;
      X_21_c56 <= X_21_c55;
      Y_21_c56 <= Y_21_c55;
      X_22_c56 <= X_22_c55;
      Y_22_c56 <= Y_22_c55;
    end
  end
endmodule

// X * Y, rounded to nearest even. Pipeline depth 56 cycles (FloPoCo's target:
// Kintex7 at 800 MHz). FloPoCo operator by Bogdan Pasca, Florent de Dinechin
// 2008-2021.
module FloatingPointMultiplier_64_2_046000 (
  input clk, input ce_1, input ce_2, input ce_3, input ce_4, input ce_5, input ce_6, input ce_7, input ce_8, input ce_9, input ce_10, input ce_11, input ce_12, input ce_13, input ce_14, input ce_15, input ce_16, input ce_17, input ce_18, input ce_19, input ce_20, input ce_21, input ce_22, input ce_23, input ce_24, input ce_25, input ce_26, input ce_27, input ce_28, input ce_29, input ce_30, input ce_31, input ce_32, input ce_33, input ce_34, input ce_35, input ce_36, input ce_37, input ce_38, input ce_39, input ce_40, input ce_41, input ce_42, input ce_43, input ce_44, input ce_45, input ce_46, input ce_47, input ce_48, input ce_49, input ce_50, input ce_51, input ce_52, input ce_53, input ce_54, input ce_55, input ce_56,
  input [65:0] X,
  input [65:0] Y,
  output [65:0] R
);
  wire sign_c0;
  reg sign_c1, sign_c2, sign_c3, sign_c4, sign_c5, sign_c6, sign_c7, sign_c8, sign_c9, sign_c10, sign_c11, sign_c12, sign_c13, sign_c14, sign_c15, sign_c16, sign_c17, sign_c18, sign_c19, sign_c20, sign_c21, sign_c22, sign_c23, sign_c24, sign_c25, sign_c26, sign_c27, sign_c28, sign_c29, sign_c30, sign_c31, sign_c32, sign_c33, sign_c34, sign_c35, sign_c36, sign_c37, sign_c38, sign_c39, sign_c40, sign_c41, sign_c42, sign_c43, sign_c44, sign_c45, sign_c46, sign_c47, sign_c48, sign_c49, sign_c50, sign_c51, sign_c52, sign_c53, sign_c54, sign_c55, sign_c56;
  wire [10:0] expX_c0;
  reg [10:0] expX_c1;
  wire [10:0] expY_c0;
  reg [10:0] expY_c1;
  wire [12:0] expSumPreSub_c1;
  reg [12:0] expSumPreSub_c2;
  wire [12:0] bias_c0;
  reg [12:0] bias_c1, bias_c2;
  wire [12:0] expSum_c2;
  reg [12:0] expSum_c3, expSum_c4, expSum_c5, expSum_c6, expSum_c7, expSum_c8, expSum_c9, expSum_c10, expSum_c11, expSum_c12, expSum_c13, expSum_c14, expSum_c15, expSum_c16, expSum_c17, expSum_c18, expSum_c19, expSum_c20, expSum_c21, expSum_c22, expSum_c23, expSum_c24, expSum_c25, expSum_c26, expSum_c27, expSum_c28, expSum_c29, expSum_c30, expSum_c31, expSum_c32, expSum_c33;
  wire [52:0] sigX_c0;
  wire [52:0] sigY_c0;
  wire [105:0] sigProd_c33;
  wire [3:0] excSel_c0;
  reg [1:0] exc_c0, exc_c1, exc_c2, exc_c3, exc_c4, exc_c5, exc_c6, exc_c7, exc_c8, exc_c9, exc_c10, exc_c11, exc_c12, exc_c13, exc_c14, exc_c15, exc_c16, exc_c17, exc_c18, exc_c19, exc_c20, exc_c21, exc_c22, exc_c23, exc_c24, exc_c25, exc_c26, exc_c27, exc_c28, exc_c29, exc_c30, exc_c31, exc_c32, exc_c33, exc_c34, exc_c35, exc_c36, exc_c37, exc_c38, exc_c39, exc_c40, exc_c41, exc_c42, exc_c43, exc_c44, exc_c45, exc_c46, exc_c47, exc_c48, exc_c49, exc_c50, exc_c51, exc_c52, exc_c53, exc_c54, exc_c55, exc_c56;
  wire norm_c33;
  wire [12:0] expPostNorm_c33;
  wire [105:0] sigProdExt_c33;
  reg [105:0] sigProdExt_c34;
  wire [64:0] expSig_c33;
  wire sticky_c33;
  reg sticky_c34;
  wire guard_c34;
  wire round_c34;
  wire [64:0] expSigPostRound_c56;
  reg [1:0] excPostNorm_c56;
  wire [1:0] finalExc_c56;
  assign sign_c0 = X[63] ^ Y[63];
  assign expX_c0 = X[62:52];
  assign expY_c0 = Y[62:52];
  assign expSumPreSub_c1 = ({2'b00, expX_c1}) + ({2'b00, expY_c1});
  assign bias_c0 = 13'd1023;
  assign expSum_c2 = expSumPreSub_c2 - bias_c2;
  assign sigX_c0 = {1'b1, X[51:0]};
  assign sigY_c0 = {1'b1, Y[51:0]};
  IntMultiplier_53x53_106_Freq800_uid5 SignificandMultiplication (
    .clk(clk), .ce_1(ce_1), .ce_2(ce_2), .ce_3(ce_3), .ce_4(ce_4), .ce_5(ce_5), .ce_6(ce_6), .ce_7(ce_7), .ce_8(ce_8), .ce_9(ce_9), .ce_10(ce_10), .ce_11(ce_11), .ce_12(ce_12), .ce_13(ce_13), .ce_14(ce_14), .ce_15(ce_15), .ce_16(ce_16), .ce_17(ce_17), .ce_18(ce_18), .ce_19(ce_19), .ce_20(ce_20), .ce_21(ce_21), .ce_22(ce_22), .ce_23(ce_23), .ce_24(ce_24), .ce_25(ce_25), .ce_26(ce_26), .ce_27(ce_27), .ce_28(ce_28), .ce_29(ce_29), .ce_30(ce_30), .ce_31(ce_31), .ce_32(ce_32), .ce_33(ce_33),
    .X(sigX_c0),
    .Y(sigY_c0),
    .R(sigProd_c33)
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
  assign norm_c33 = sigProd_c33[105];
  // exponent update
  assign expPostNorm_c33 = expSum_c33 + ({12'b0, norm_c33});
  // significand normalization shift
  assign sigProdExt_c33 = (norm_c33 == 1'b1) ? {sigProd_c33[104:0], 1'b0} : {sigProd_c33[103:0], 2'b00};
  assign expSig_c33 = {expPostNorm_c33, sigProdExt_c33[105:54]};
  assign sticky_c33 = sigProdExt_c33[53];
  assign guard_c34 = (sigProdExt_c34[52:0] == 53'b0) ? 1'b0 : 1'b1;
  assign round_c34 = sticky_c34 & ((guard_c34 & (~(sigProdExt_c34[54]))) | (sigProdExt_c34[54]));
  IntAdder_65_Freq800_uid975 RoundingAdder (
    .clk(clk), .ce_1(ce_1), .ce_2(ce_2), .ce_3(ce_3), .ce_4(ce_4), .ce_5(ce_5), .ce_6(ce_6), .ce_7(ce_7), .ce_8(ce_8), .ce_9(ce_9), .ce_10(ce_10), .ce_11(ce_11), .ce_12(ce_12), .ce_13(ce_13), .ce_14(ce_14), .ce_15(ce_15), .ce_16(ce_16), .ce_17(ce_17), .ce_18(ce_18), .ce_19(ce_19), .ce_20(ce_20), .ce_21(ce_21), .ce_22(ce_22), .ce_23(ce_23), .ce_24(ce_24), .ce_25(ce_25), .ce_26(ce_26), .ce_27(ce_27), .ce_28(ce_28), .ce_29(ce_29), .ce_30(ce_30), .ce_31(ce_31), .ce_32(ce_32), .ce_33(ce_33), .ce_34(ce_34), .ce_35(ce_35), .ce_36(ce_36), .ce_37(ce_37), .ce_38(ce_38), .ce_39(ce_39), .ce_40(ce_40), .ce_41(ce_41), .ce_42(ce_42), .ce_43(ce_43), .ce_44(ce_44), .ce_45(ce_45), .ce_46(ce_46), .ce_47(ce_47), .ce_48(ce_48), .ce_49(ce_49), .ce_50(ce_50), .ce_51(ce_51), .ce_52(ce_52), .ce_53(ce_53), .ce_54(ce_54), .ce_55(ce_55), .ce_56(ce_56),
    .Cin(round_c34),
    .X(expSig_c33),
    .Y(65'b0),
    .R(expSigPostRound_c56)
  );
  always @(*) begin
    case (expSigPostRound_c56[64:63])
      2'b00: excPostNorm_c56 = 2'b01;
      2'b01: excPostNorm_c56 = 2'b10;
      2'b11, 2'b10: excPostNorm_c56 = 2'b00;
      default: excPostNorm_c56 = 2'b11;
    endcase
  end
  assign finalExc_c56 = ((exc_c56 == 2'b11) || (exc_c56 == 2'b10) || (exc_c56 == 2'b00)) ? exc_c56 : excPostNorm_c56;
  assign R = {finalExc_c56, sign_c56, expSigPostRound_c56[62:0]};

  always @(posedge clk) begin
    if (ce_1) begin
      sign_c1 <= sign_c0;
      expX_c1 <= expX_c0;
      expY_c1 <= expY_c0;
      bias_c1 <= bias_c0;
      exc_c1 <= exc_c0;
    end
    if (ce_2) begin
      sign_c2 <= sign_c1;
      expSumPreSub_c2 <= expSumPreSub_c1;
      bias_c2 <= bias_c1;
      exc_c2 <= exc_c1;
    end
    if (ce_3) begin
      sign_c3 <= sign_c2;
      expSum_c3 <= expSum_c2;
      exc_c3 <= exc_c2;
    end
    if (ce_4) begin
      sign_c4 <= sign_c3;
      expSum_c4 <= expSum_c3;
      exc_c4 <= exc_c3;
    end
    if (ce_5) begin
      sign_c5 <= sign_c4;
      expSum_c5 <= expSum_c4;
      exc_c5 <= exc_c4;
    end
    if (ce_6) begin
      sign_c6 <= sign_c5;
      expSum_c6 <= expSum_c5;
      exc_c6 <= exc_c5;
    end
    if (ce_7) begin
      sign_c7 <= sign_c6;
      expSum_c7 <= expSum_c6;
      exc_c7 <= exc_c6;
    end
    if (ce_8) begin
      sign_c8 <= sign_c7;
      expSum_c8 <= expSum_c7;
      exc_c8 <= exc_c7;
    end
    if (ce_9) begin
      sign_c9 <= sign_c8;
      expSum_c9 <= expSum_c8;
      exc_c9 <= exc_c8;
    end
    if (ce_10) begin
      sign_c10 <= sign_c9;
      expSum_c10 <= expSum_c9;
      exc_c10 <= exc_c9;
    end
    if (ce_11) begin
      sign_c11 <= sign_c10;
      expSum_c11 <= expSum_c10;
      exc_c11 <= exc_c10;
    end
    if (ce_12) begin
      sign_c12 <= sign_c11;
      expSum_c12 <= expSum_c11;
      exc_c12 <= exc_c11;
    end
    if (ce_13) begin
      sign_c13 <= sign_c12;
      expSum_c13 <= expSum_c12;
      exc_c13 <= exc_c12;
    end
    if (ce_14) begin
      sign_c14 <= sign_c13;
      expSum_c14 <= expSum_c13;
      exc_c14 <= exc_c13;
    end
    if (ce_15) begin
      sign_c15 <= sign_c14;
      expSum_c15 <= expSum_c14;
      exc_c15 <= exc_c14;
    end
    if (ce_16) begin
      sign_c16 <= sign_c15;
      expSum_c16 <= expSum_c15;
      exc_c16 <= exc_c15;
    end
    if (ce_17) begin
      sign_c17 <= sign_c16;
      expSum_c17 <= expSum_c16;
      exc_c17 <= exc_c16;
    end
    if (ce_18) begin
      sign_c18 <= sign_c17;
      expSum_c18 <= expSum_c17;
      exc_c18 <= exc_c17;
    end
    if (ce_19) begin
      sign_c19 <= sign_c18;
      expSum_c19 <= expSum_c18;
      exc_c19 <= exc_c18;
    end
    if (ce_20) begin
      sign_c20 <= sign_c19;
      expSum_c20 <= expSum_c19;
      exc_c20 <= exc_c19;
    end
    if (ce_21) begin
      sign_c21 <= sign_c20;
      expSum_c21 <= expSum_c20;
      exc_c21 <= exc_c20;
    end
    if (ce_22) begin
      sign_c22 <= sign_c21;
      expSum_c22 <= expSum_c21;
      exc_c22 <= exc_c21;
    end
    if (ce_23) begin
      sign_c23 <= sign_c22;
      expSum_c23 <= expSum_c22;
      exc_c23 <= exc_c22;
    end
    if (ce_24) begin
      sign_c24 <= sign_c23;
      expSum_c24 <= expSum_c23;
      exc_c24 <= exc_c23;
    end
    if (ce_25) begin
      sign_c25 <= sign_c24;
      expSum_c25 <= expSum_c24;
      exc_c25 <= exc_c24;
    end
    if (ce_26) begin
      sign_c26 <= sign_c25;
      expSum_c26 <= expSum_c25;
      exc_c26 <= exc_c25;
    end
    if (ce_27) begin
      sign_c27 <= sign_c26;
      expSum_c27 <= expSum_c26;
      exc_c27 <= exc_c26;
    end
    if (ce_28) begin
      sign_c28 <= sign_c27;
      expSum_c28 <= expSum_c27;
      exc_c28 <= exc_c27;
    end
    if (ce_29) begin
      sign_c29 <= sign_c28;
      expSum_c29 <= expSum_c28;
      exc_c29 <= exc_c28;
    end
    if (ce_30) begin
      sign_c30 <= sign_c29;
      expSum_c30 <= expSum_c29;
      exc_c30 <= exc_c29;
    end
    if (ce_31) begin
      sign_c31 <= sign_c30;
      expSum_c31 <= expSum_c30;
      exc_c31 <= exc_c30;
    end
    if (ce_32) begin
      sign_c32 <= sign_c31;
      expSum_c32 <= expSum_c31;
      exc_c32 <= exc_c31;
    end
    if (ce_33) begin
      sign_c33 <= sign_c32;
      expSum_c33 <= expSum_c32;
      exc_c33 <= exc_c32;
    end
    if (ce_34) begin
      sign_c34 <= sign_c33;
      exc_c34 <= exc_c33;
      sigProdExt_c34 <= sigProdExt_c33;
      sticky_c34 <= sticky_c33;
    end
    if (ce_35) begin
      sign_c35 <= sign_c34;
      exc_c35 <= exc_c34;
    end
    if (ce_36) begin
      sign_c36 <= sign_c35;
      exc_c36 <= exc_c35;
    end
    if (ce_37) begin
      sign_c37 <= sign_c36;
      exc_c37 <= exc_c36;
    end
    if (ce_38) begin
      sign_c38 <= sign_c37;
      exc_c38 <= exc_c37;
    end
    if (ce_39) begin
      sign_c39 <= sign_c38;
      exc_c39 <= exc_c38;
    end
    if (ce_40) begin
      sign_c40 <= sign_c39;
      exc_c40 <= exc_c39;
    end
    if (ce_41) begin
      sign_c41 <= sign_c40;
      exc_c41 <= exc_c40;
    end
    if (ce_42) begin
      sign_c42 <= sign_c41;
      exc_c42 <= exc_c41;
    end
    if (ce_43) begin
      sign_c43 <= sign_c42;
      exc_c43 <= exc_c42;
    end
    if (ce_44) begin
      sign_c44 <= sign_c43;
      exc_c44 <= exc_c43;
    end
    if (ce_45) begin
      sign_c45 <= sign_c44;
      exc_c45 <= exc_c44;
    end
    if (ce_46) begin
      sign_c46 <= sign_c45;
      exc_c46 <= exc_c45;
    end
    if (ce_47) begin
      sign_c47 <= sign_c46;
      exc_c47 <= exc_c46;
    end
    if (ce_48) begin
      sign_c48 <= sign_c47;
      exc_c48 <= exc_c47;
    end
    if (ce_49) begin
      sign_c49 <= sign_c48;
      exc_c49 <= exc_c48;
    end
    if (ce_50) begin
      sign_c50 <= sign_c49;
      exc_c50 <= exc_c49;
    end
    if (ce_51) begin
      sign_c51 <= sign_c50;
      exc_c51 <= exc_c50;
    end
    if (ce_52) begin
      sign_c52 <= sign_c51;
      exc_c52 <= exc_c51;
    end
    if (ce_53) begin
      sign_c53 <= sign_c52;
      exc_c53 <= exc_c52;
    end
    if (ce_54) begin
      sign_c54 <= sign_c53;
      exc_c54 <= exc_c53;
    end
    if (ce_55) begin
      sign_c55 <= sign_c54;
      exc_c55 <= exc_c54;
    end
    if (ce_56) begin
      sign_c56 <= sign_c55;
      exc_c56 <= exc_c55;
    end
  end
endmodule
