`timescale 1ns/1ps
// FloPoCo's single-precision multiplier of the VHDL route, 26 stages
// (FloatingPointMultiplier_32_2_034000 and the entities it instantiates,
// data/vhdl/support/flopoco_ip_cores.vhd, as GHDL binds them), translated
// from the VHDL source to Verilog entity for entity and signal for signal: a
// signal name's _cN is its pipeline stage, a register of stage N takes its
// _c(N-1) value under ce_N, and no register is reset (as in the VHDL). The
// significand product, FloPoCo's bit heap in the VHDL, is written with
// multiplies here, over the same stages (its module says how). Operands and
// result are FloPoCo's format: two exception bits, sign, exponent, fraction.

// The 24x24-bit product of the significands in 13 stages: the VHDL entity's
// bit heap (DSP blocks and LUT multipliers summed by compressors and a
// pipelined adder, the whole of it 13 stages deep) written as multiplies: X
// times each 17-bit slice of Y (2 slices, the last the bits left) at stage 0,
// the partial products registered at stage 1 and summed there, the sum
// registered at stage 2 and delayed to stage 13.
module IntMultiplier_24x24_48_Freq800_uid5 (
  input clk, input ce_1, input ce_2, input ce_3, input ce_4, input ce_5, input ce_6, input ce_7, input ce_8, input ce_9, input ce_10, input ce_11, input ce_12, input ce_13,
  input [23:0] X,
  input [23:0] Y,
  output [47:0] R
);
  wire [40:0] pp0_c0 = X * Y[16:0];
  wire [30:0] pp1_c0 = X * Y[23:17];
  reg [40:0] pp0_c1;
  reg [30:0] pp1_c1;
  wire [47:0] prod_c1 = {7'd0, pp0_c1} + {pp1_c1, 17'd0};
  reg [47:0] prod_c2, prod_c3, prod_c4, prod_c5, prod_c6, prod_c7, prod_c8, prod_c9, prod_c10, prod_c11, prod_c12, prod_c13;

  always @(posedge clk) begin
    if (ce_1) begin
      pp0_c1 <= pp0_c0;
      pp1_c1 <= pp1_c0;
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
  end

  assign R = prod_c13;
endmodule

// X + Y + Cin on 33 bits, pipelined as the VHDL: in chunks, each chunk summed
// at its stage with the carry of the one below. Pipeline depth 26 cycles
// (FloPoCo's target: Kintex7 at 800 MHz). FloPoCo operator by Bogdan Pasca,
// Florent de Dinechin (2008-2016).
module IntAdder_33_Freq800_uid355 (
  input clk, input ce_1, input ce_2, input ce_3, input ce_4, input ce_5, input ce_6, input ce_7, input ce_8, input ce_9, input ce_10, input ce_11, input ce_12, input ce_13, input ce_14, input ce_15, input ce_16, input ce_17, input ce_18, input ce_19, input ce_20, input ce_21, input ce_22, input ce_23, input ce_24, input ce_25, input ce_26,
  input [32:0] X,
  input [32:0] Y,
  input Cin,
  output [32:0] R
);
  wire Cin_1_c15;
  reg Cin_1_c16;
  wire [3:0] X_1_c14;
  reg [3:0] X_1_c15, X_1_c16;
  wire [3:0] Y_1_c0;
  reg [3:0] Y_1_c1, Y_1_c2, Y_1_c3, Y_1_c4, Y_1_c5, Y_1_c6, Y_1_c7, Y_1_c8, Y_1_c9, Y_1_c10, Y_1_c11, Y_1_c12, Y_1_c13, Y_1_c14, Y_1_c15, Y_1_c16;
  wire [3:0] S_1_c16;
  wire [2:0] R_1_c16;
  reg [2:0] R_1_c17, R_1_c18, R_1_c19, R_1_c20, R_1_c21, R_1_c22, R_1_c23, R_1_c24, R_1_c25, R_1_c26;
  wire Cin_2_c16;
  reg Cin_2_c17;
  wire [3:0] X_2_c14;
  reg [3:0] X_2_c15, X_2_c16, X_2_c17;
  wire [3:0] Y_2_c0;
  reg [3:0] Y_2_c1, Y_2_c2, Y_2_c3, Y_2_c4, Y_2_c5, Y_2_c6, Y_2_c7, Y_2_c8, Y_2_c9, Y_2_c10, Y_2_c11, Y_2_c12, Y_2_c13, Y_2_c14, Y_2_c15, Y_2_c16, Y_2_c17;
  wire [3:0] S_2_c17;
  wire [2:0] R_2_c17;
  reg [2:0] R_2_c18, R_2_c19, R_2_c20, R_2_c21, R_2_c22, R_2_c23, R_2_c24, R_2_c25, R_2_c26;
  wire Cin_3_c17;
  reg Cin_3_c18;
  wire [3:0] X_3_c14;
  reg [3:0] X_3_c15, X_3_c16, X_3_c17, X_3_c18;
  wire [3:0] Y_3_c0;
  reg [3:0] Y_3_c1, Y_3_c2, Y_3_c3, Y_3_c4, Y_3_c5, Y_3_c6, Y_3_c7, Y_3_c8, Y_3_c9, Y_3_c10, Y_3_c11, Y_3_c12, Y_3_c13, Y_3_c14, Y_3_c15, Y_3_c16, Y_3_c17, Y_3_c18;
  wire [3:0] S_3_c18;
  wire [2:0] R_3_c18;
  reg [2:0] R_3_c19, R_3_c20, R_3_c21, R_3_c22, R_3_c23, R_3_c24, R_3_c25, R_3_c26;
  wire Cin_4_c18;
  reg Cin_4_c19;
  wire [3:0] X_4_c14;
  reg [3:0] X_4_c15, X_4_c16, X_4_c17, X_4_c18, X_4_c19;
  wire [3:0] Y_4_c0;
  reg [3:0] Y_4_c1, Y_4_c2, Y_4_c3, Y_4_c4, Y_4_c5, Y_4_c6, Y_4_c7, Y_4_c8, Y_4_c9, Y_4_c10, Y_4_c11, Y_4_c12, Y_4_c13, Y_4_c14, Y_4_c15, Y_4_c16, Y_4_c17, Y_4_c18, Y_4_c19;
  wire [3:0] S_4_c19;
  wire [2:0] R_4_c19;
  reg [2:0] R_4_c20, R_4_c21, R_4_c22, R_4_c23, R_4_c24, R_4_c25, R_4_c26;
  wire Cin_5_c19;
  reg Cin_5_c20;
  wire [3:0] X_5_c14;
  reg [3:0] X_5_c15, X_5_c16, X_5_c17, X_5_c18, X_5_c19, X_5_c20;
  wire [3:0] Y_5_c0;
  reg [3:0] Y_5_c1, Y_5_c2, Y_5_c3, Y_5_c4, Y_5_c5, Y_5_c6, Y_5_c7, Y_5_c8, Y_5_c9, Y_5_c10, Y_5_c11, Y_5_c12, Y_5_c13, Y_5_c14, Y_5_c15, Y_5_c16, Y_5_c17, Y_5_c18, Y_5_c19, Y_5_c20;
  wire [3:0] S_5_c20;
  wire [2:0] R_5_c20;
  reg [2:0] R_5_c21, R_5_c22, R_5_c23, R_5_c24, R_5_c25, R_5_c26;
  wire Cin_6_c20;
  reg Cin_6_c21;
  wire [3:0] X_6_c14;
  reg [3:0] X_6_c15, X_6_c16, X_6_c17, X_6_c18, X_6_c19, X_6_c20, X_6_c21;
  wire [3:0] Y_6_c0;
  reg [3:0] Y_6_c1, Y_6_c2, Y_6_c3, Y_6_c4, Y_6_c5, Y_6_c6, Y_6_c7, Y_6_c8, Y_6_c9, Y_6_c10, Y_6_c11, Y_6_c12, Y_6_c13, Y_6_c14, Y_6_c15, Y_6_c16, Y_6_c17, Y_6_c18, Y_6_c19, Y_6_c20, Y_6_c21;
  wire [3:0] S_6_c21;
  wire [2:0] R_6_c21;
  reg [2:0] R_6_c22, R_6_c23, R_6_c24, R_6_c25, R_6_c26;
  wire Cin_7_c21;
  reg Cin_7_c22;
  wire [3:0] X_7_c14;
  reg [3:0] X_7_c15, X_7_c16, X_7_c17, X_7_c18, X_7_c19, X_7_c20, X_7_c21, X_7_c22;
  wire [3:0] Y_7_c0;
  reg [3:0] Y_7_c1, Y_7_c2, Y_7_c3, Y_7_c4, Y_7_c5, Y_7_c6, Y_7_c7, Y_7_c8, Y_7_c9, Y_7_c10, Y_7_c11, Y_7_c12, Y_7_c13, Y_7_c14, Y_7_c15, Y_7_c16, Y_7_c17, Y_7_c18, Y_7_c19, Y_7_c20, Y_7_c21, Y_7_c22;
  wire [3:0] S_7_c22;
  wire [2:0] R_7_c22;
  reg [2:0] R_7_c23, R_7_c24, R_7_c25, R_7_c26;
  wire Cin_8_c22;
  reg Cin_8_c23;
  wire [3:0] X_8_c14;
  reg [3:0] X_8_c15, X_8_c16, X_8_c17, X_8_c18, X_8_c19, X_8_c20, X_8_c21, X_8_c22, X_8_c23;
  wire [3:0] Y_8_c0;
  reg [3:0] Y_8_c1, Y_8_c2, Y_8_c3, Y_8_c4, Y_8_c5, Y_8_c6, Y_8_c7, Y_8_c8, Y_8_c9, Y_8_c10, Y_8_c11, Y_8_c12, Y_8_c13, Y_8_c14, Y_8_c15, Y_8_c16, Y_8_c17, Y_8_c18, Y_8_c19, Y_8_c20, Y_8_c21, Y_8_c22, Y_8_c23;
  wire [3:0] S_8_c23;
  wire [2:0] R_8_c23;
  reg [2:0] R_8_c24, R_8_c25, R_8_c26;
  wire Cin_9_c23;
  reg Cin_9_c24;
  wire [3:0] X_9_c14;
  reg [3:0] X_9_c15, X_9_c16, X_9_c17, X_9_c18, X_9_c19, X_9_c20, X_9_c21, X_9_c22, X_9_c23, X_9_c24;
  wire [3:0] Y_9_c0;
  reg [3:0] Y_9_c1, Y_9_c2, Y_9_c3, Y_9_c4, Y_9_c5, Y_9_c6, Y_9_c7, Y_9_c8, Y_9_c9, Y_9_c10, Y_9_c11, Y_9_c12, Y_9_c13, Y_9_c14, Y_9_c15, Y_9_c16, Y_9_c17, Y_9_c18, Y_9_c19, Y_9_c20, Y_9_c21, Y_9_c22, Y_9_c23, Y_9_c24;
  wire [3:0] S_9_c24;
  wire [2:0] R_9_c24;
  reg [2:0] R_9_c25, R_9_c26;
  wire Cin_10_c24;
  reg Cin_10_c25;
  wire [3:0] X_10_c14;
  reg [3:0] X_10_c15, X_10_c16, X_10_c17, X_10_c18, X_10_c19, X_10_c20, X_10_c21, X_10_c22, X_10_c23, X_10_c24, X_10_c25;
  wire [3:0] Y_10_c0;
  reg [3:0] Y_10_c1, Y_10_c2, Y_10_c3, Y_10_c4, Y_10_c5, Y_10_c6, Y_10_c7, Y_10_c8, Y_10_c9, Y_10_c10, Y_10_c11, Y_10_c12, Y_10_c13, Y_10_c14, Y_10_c15, Y_10_c16, Y_10_c17, Y_10_c18, Y_10_c19, Y_10_c20, Y_10_c21, Y_10_c22, Y_10_c23, Y_10_c24, Y_10_c25;
  wire [3:0] S_10_c25;
  wire [2:0] R_10_c25;
  reg [2:0] R_10_c26;
  wire Cin_11_c25;
  reg Cin_11_c26;
  wire [3:0] X_11_c14;
  reg [3:0] X_11_c15, X_11_c16, X_11_c17, X_11_c18, X_11_c19, X_11_c20, X_11_c21, X_11_c22, X_11_c23, X_11_c24, X_11_c25, X_11_c26;
  wire [3:0] Y_11_c0;
  reg [3:0] Y_11_c1, Y_11_c2, Y_11_c3, Y_11_c4, Y_11_c5, Y_11_c6, Y_11_c7, Y_11_c8, Y_11_c9, Y_11_c10, Y_11_c11, Y_11_c12, Y_11_c13, Y_11_c14, Y_11_c15, Y_11_c16, Y_11_c17, Y_11_c18, Y_11_c19, Y_11_c20, Y_11_c21, Y_11_c22, Y_11_c23, Y_11_c24, Y_11_c25, Y_11_c26;
  wire [3:0] S_11_c26;
  wire [2:0] R_11_c26;
  assign Cin_1_c15 = Cin;
  assign X_1_c14 = {1'b0, X[2:0]};
  assign Y_1_c0 = {1'b0, Y[2:0]};
  assign S_1_c16 = X_1_c16 + Y_1_c16 + {3'b0, Cin_1_c16};
  assign R_1_c16 = S_1_c16[2:0];
  assign Cin_2_c16 = S_1_c16[3];
  assign X_2_c14 = {1'b0, X[5:3]};
  assign Y_2_c0 = {1'b0, Y[5:3]};
  assign S_2_c17 = X_2_c17 + Y_2_c17 + {3'b0, Cin_2_c17};
  assign R_2_c17 = S_2_c17[2:0];
  assign Cin_3_c17 = S_2_c17[3];
  assign X_3_c14 = {1'b0, X[8:6]};
  assign Y_3_c0 = {1'b0, Y[8:6]};
  assign S_3_c18 = X_3_c18 + Y_3_c18 + {3'b0, Cin_3_c18};
  assign R_3_c18 = S_3_c18[2:0];
  assign Cin_4_c18 = S_3_c18[3];
  assign X_4_c14 = {1'b0, X[11:9]};
  assign Y_4_c0 = {1'b0, Y[11:9]};
  assign S_4_c19 = X_4_c19 + Y_4_c19 + {3'b0, Cin_4_c19};
  assign R_4_c19 = S_4_c19[2:0];
  assign Cin_5_c19 = S_4_c19[3];
  assign X_5_c14 = {1'b0, X[14:12]};
  assign Y_5_c0 = {1'b0, Y[14:12]};
  assign S_5_c20 = X_5_c20 + Y_5_c20 + {3'b0, Cin_5_c20};
  assign R_5_c20 = S_5_c20[2:0];
  assign Cin_6_c20 = S_5_c20[3];
  assign X_6_c14 = {1'b0, X[17:15]};
  assign Y_6_c0 = {1'b0, Y[17:15]};
  assign S_6_c21 = X_6_c21 + Y_6_c21 + {3'b0, Cin_6_c21};
  assign R_6_c21 = S_6_c21[2:0];
  assign Cin_7_c21 = S_6_c21[3];
  assign X_7_c14 = {1'b0, X[20:18]};
  assign Y_7_c0 = {1'b0, Y[20:18]};
  assign S_7_c22 = X_7_c22 + Y_7_c22 + {3'b0, Cin_7_c22};
  assign R_7_c22 = S_7_c22[2:0];
  assign Cin_8_c22 = S_7_c22[3];
  assign X_8_c14 = {1'b0, X[23:21]};
  assign Y_8_c0 = {1'b0, Y[23:21]};
  assign S_8_c23 = X_8_c23 + Y_8_c23 + {3'b0, Cin_8_c23};
  assign R_8_c23 = S_8_c23[2:0];
  assign Cin_9_c23 = S_8_c23[3];
  assign X_9_c14 = {1'b0, X[26:24]};
  assign Y_9_c0 = {1'b0, Y[26:24]};
  assign S_9_c24 = X_9_c24 + Y_9_c24 + {3'b0, Cin_9_c24};
  assign R_9_c24 = S_9_c24[2:0];
  assign Cin_10_c24 = S_9_c24[3];
  assign X_10_c14 = {1'b0, X[29:27]};
  assign Y_10_c0 = {1'b0, Y[29:27]};
  assign S_10_c25 = X_10_c25 + Y_10_c25 + {3'b0, Cin_10_c25};
  assign R_10_c25 = S_10_c25[2:0];
  assign Cin_11_c25 = S_10_c25[3];
  assign X_11_c14 = {1'b0, X[32:30]};
  assign Y_11_c0 = {1'b0, Y[32:30]};
  assign S_11_c26 = X_11_c26 + Y_11_c26 + {3'b0, Cin_11_c26};
  assign R_11_c26 = S_11_c26[2:0];
  assign R = {R_11_c26, R_10_c26, R_9_c26, R_8_c26, R_7_c26, R_6_c26, R_5_c26, R_4_c26, R_3_c26, R_2_c26, R_1_c26};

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
    end
    if (ce_15) begin
      X_1_c15 <= X_1_c14;
      Y_1_c15 <= Y_1_c14;
      X_2_c15 <= X_2_c14;
      Y_2_c15 <= Y_2_c14;
      X_3_c15 <= X_3_c14;
      Y_3_c15 <= Y_3_c14;
      X_4_c15 <= X_4_c14;
      Y_4_c15 <= Y_4_c14;
      X_5_c15 <= X_5_c14;
      Y_5_c15 <= Y_5_c14;
      X_6_c15 <= X_6_c14;
      Y_6_c15 <= Y_6_c14;
      X_7_c15 <= X_7_c14;
      Y_7_c15 <= Y_7_c14;
      X_8_c15 <= X_8_c14;
      Y_8_c15 <= Y_8_c14;
      X_9_c15 <= X_9_c14;
      Y_9_c15 <= Y_9_c14;
      X_10_c15 <= X_10_c14;
      Y_10_c15 <= Y_10_c14;
      X_11_c15 <= X_11_c14;
      Y_11_c15 <= Y_11_c14;
    end
    if (ce_16) begin
      Cin_1_c16 <= Cin_1_c15;
      X_1_c16 <= X_1_c15;
      Y_1_c16 <= Y_1_c15;
      X_2_c16 <= X_2_c15;
      Y_2_c16 <= Y_2_c15;
      X_3_c16 <= X_3_c15;
      Y_3_c16 <= Y_3_c15;
      X_4_c16 <= X_4_c15;
      Y_4_c16 <= Y_4_c15;
      X_5_c16 <= X_5_c15;
      Y_5_c16 <= Y_5_c15;
      X_6_c16 <= X_6_c15;
      Y_6_c16 <= Y_6_c15;
      X_7_c16 <= X_7_c15;
      Y_7_c16 <= Y_7_c15;
      X_8_c16 <= X_8_c15;
      Y_8_c16 <= Y_8_c15;
      X_9_c16 <= X_9_c15;
      Y_9_c16 <= Y_9_c15;
      X_10_c16 <= X_10_c15;
      Y_10_c16 <= Y_10_c15;
      X_11_c16 <= X_11_c15;
      Y_11_c16 <= Y_11_c15;
    end
    if (ce_17) begin
      R_1_c17 <= R_1_c16;
      Cin_2_c17 <= Cin_2_c16;
      X_2_c17 <= X_2_c16;
      Y_2_c17 <= Y_2_c16;
      X_3_c17 <= X_3_c16;
      Y_3_c17 <= Y_3_c16;
      X_4_c17 <= X_4_c16;
      Y_4_c17 <= Y_4_c16;
      X_5_c17 <= X_5_c16;
      Y_5_c17 <= Y_5_c16;
      X_6_c17 <= X_6_c16;
      Y_6_c17 <= Y_6_c16;
      X_7_c17 <= X_7_c16;
      Y_7_c17 <= Y_7_c16;
      X_8_c17 <= X_8_c16;
      Y_8_c17 <= Y_8_c16;
      X_9_c17 <= X_9_c16;
      Y_9_c17 <= Y_9_c16;
      X_10_c17 <= X_10_c16;
      Y_10_c17 <= Y_10_c16;
      X_11_c17 <= X_11_c16;
      Y_11_c17 <= Y_11_c16;
    end
    if (ce_18) begin
      R_1_c18 <= R_1_c17;
      R_2_c18 <= R_2_c17;
      Cin_3_c18 <= Cin_3_c17;
      X_3_c18 <= X_3_c17;
      Y_3_c18 <= Y_3_c17;
      X_4_c18 <= X_4_c17;
      Y_4_c18 <= Y_4_c17;
      X_5_c18 <= X_5_c17;
      Y_5_c18 <= Y_5_c17;
      X_6_c18 <= X_6_c17;
      Y_6_c18 <= Y_6_c17;
      X_7_c18 <= X_7_c17;
      Y_7_c18 <= Y_7_c17;
      X_8_c18 <= X_8_c17;
      Y_8_c18 <= Y_8_c17;
      X_9_c18 <= X_9_c17;
      Y_9_c18 <= Y_9_c17;
      X_10_c18 <= X_10_c17;
      Y_10_c18 <= Y_10_c17;
      X_11_c18 <= X_11_c17;
      Y_11_c18 <= Y_11_c17;
    end
    if (ce_19) begin
      R_1_c19 <= R_1_c18;
      R_2_c19 <= R_2_c18;
      R_3_c19 <= R_3_c18;
      Cin_4_c19 <= Cin_4_c18;
      X_4_c19 <= X_4_c18;
      Y_4_c19 <= Y_4_c18;
      X_5_c19 <= X_5_c18;
      Y_5_c19 <= Y_5_c18;
      X_6_c19 <= X_6_c18;
      Y_6_c19 <= Y_6_c18;
      X_7_c19 <= X_7_c18;
      Y_7_c19 <= Y_7_c18;
      X_8_c19 <= X_8_c18;
      Y_8_c19 <= Y_8_c18;
      X_9_c19 <= X_9_c18;
      Y_9_c19 <= Y_9_c18;
      X_10_c19 <= X_10_c18;
      Y_10_c19 <= Y_10_c18;
      X_11_c19 <= X_11_c18;
      Y_11_c19 <= Y_11_c18;
    end
    if (ce_20) begin
      R_1_c20 <= R_1_c19;
      R_2_c20 <= R_2_c19;
      R_3_c20 <= R_3_c19;
      R_4_c20 <= R_4_c19;
      Cin_5_c20 <= Cin_5_c19;
      X_5_c20 <= X_5_c19;
      Y_5_c20 <= Y_5_c19;
      X_6_c20 <= X_6_c19;
      Y_6_c20 <= Y_6_c19;
      X_7_c20 <= X_7_c19;
      Y_7_c20 <= Y_7_c19;
      X_8_c20 <= X_8_c19;
      Y_8_c20 <= Y_8_c19;
      X_9_c20 <= X_9_c19;
      Y_9_c20 <= Y_9_c19;
      X_10_c20 <= X_10_c19;
      Y_10_c20 <= Y_10_c19;
      X_11_c20 <= X_11_c19;
      Y_11_c20 <= Y_11_c19;
    end
    if (ce_21) begin
      R_1_c21 <= R_1_c20;
      R_2_c21 <= R_2_c20;
      R_3_c21 <= R_3_c20;
      R_4_c21 <= R_4_c20;
      R_5_c21 <= R_5_c20;
      Cin_6_c21 <= Cin_6_c20;
      X_6_c21 <= X_6_c20;
      Y_6_c21 <= Y_6_c20;
      X_7_c21 <= X_7_c20;
      Y_7_c21 <= Y_7_c20;
      X_8_c21 <= X_8_c20;
      Y_8_c21 <= Y_8_c20;
      X_9_c21 <= X_9_c20;
      Y_9_c21 <= Y_9_c20;
      X_10_c21 <= X_10_c20;
      Y_10_c21 <= Y_10_c20;
      X_11_c21 <= X_11_c20;
      Y_11_c21 <= Y_11_c20;
    end
    if (ce_22) begin
      R_1_c22 <= R_1_c21;
      R_2_c22 <= R_2_c21;
      R_3_c22 <= R_3_c21;
      R_4_c22 <= R_4_c21;
      R_5_c22 <= R_5_c21;
      R_6_c22 <= R_6_c21;
      Cin_7_c22 <= Cin_7_c21;
      X_7_c22 <= X_7_c21;
      Y_7_c22 <= Y_7_c21;
      X_8_c22 <= X_8_c21;
      Y_8_c22 <= Y_8_c21;
      X_9_c22 <= X_9_c21;
      Y_9_c22 <= Y_9_c21;
      X_10_c22 <= X_10_c21;
      Y_10_c22 <= Y_10_c21;
      X_11_c22 <= X_11_c21;
      Y_11_c22 <= Y_11_c21;
    end
    if (ce_23) begin
      R_1_c23 <= R_1_c22;
      R_2_c23 <= R_2_c22;
      R_3_c23 <= R_3_c22;
      R_4_c23 <= R_4_c22;
      R_5_c23 <= R_5_c22;
      R_6_c23 <= R_6_c22;
      R_7_c23 <= R_7_c22;
      Cin_8_c23 <= Cin_8_c22;
      X_8_c23 <= X_8_c22;
      Y_8_c23 <= Y_8_c22;
      X_9_c23 <= X_9_c22;
      Y_9_c23 <= Y_9_c22;
      X_10_c23 <= X_10_c22;
      Y_10_c23 <= Y_10_c22;
      X_11_c23 <= X_11_c22;
      Y_11_c23 <= Y_11_c22;
    end
    if (ce_24) begin
      R_1_c24 <= R_1_c23;
      R_2_c24 <= R_2_c23;
      R_3_c24 <= R_3_c23;
      R_4_c24 <= R_4_c23;
      R_5_c24 <= R_5_c23;
      R_6_c24 <= R_6_c23;
      R_7_c24 <= R_7_c23;
      R_8_c24 <= R_8_c23;
      Cin_9_c24 <= Cin_9_c23;
      X_9_c24 <= X_9_c23;
      Y_9_c24 <= Y_9_c23;
      X_10_c24 <= X_10_c23;
      Y_10_c24 <= Y_10_c23;
      X_11_c24 <= X_11_c23;
      Y_11_c24 <= Y_11_c23;
    end
    if (ce_25) begin
      R_1_c25 <= R_1_c24;
      R_2_c25 <= R_2_c24;
      R_3_c25 <= R_3_c24;
      R_4_c25 <= R_4_c24;
      R_5_c25 <= R_5_c24;
      R_6_c25 <= R_6_c24;
      R_7_c25 <= R_7_c24;
      R_8_c25 <= R_8_c24;
      R_9_c25 <= R_9_c24;
      Cin_10_c25 <= Cin_10_c24;
      X_10_c25 <= X_10_c24;
      Y_10_c25 <= Y_10_c24;
      X_11_c25 <= X_11_c24;
      Y_11_c25 <= Y_11_c24;
    end
    if (ce_26) begin
      R_1_c26 <= R_1_c25;
      R_2_c26 <= R_2_c25;
      R_3_c26 <= R_3_c25;
      R_4_c26 <= R_4_c25;
      R_5_c26 <= R_5_c25;
      R_6_c26 <= R_6_c25;
      R_7_c26 <= R_7_c25;
      R_8_c26 <= R_8_c25;
      R_9_c26 <= R_9_c25;
      R_10_c26 <= R_10_c25;
      Cin_11_c26 <= Cin_11_c25;
      X_11_c26 <= X_11_c25;
      Y_11_c26 <= Y_11_c25;
    end
  end
endmodule

// X * Y, rounded to nearest even. Pipeline depth 26 cycles (FloPoCo's target:
// Kintex7 at 800 MHz). FloPoCo operator by Bogdan Pasca, Florent de Dinechin
// 2008-2021.
module FloatingPointMultiplier_32_2_034000 (
  input clk, input ce_1, input ce_2, input ce_3, input ce_4, input ce_5, input ce_6, input ce_7, input ce_8, input ce_9, input ce_10, input ce_11, input ce_12, input ce_13, input ce_14, input ce_15, input ce_16, input ce_17, input ce_18, input ce_19, input ce_20, input ce_21, input ce_22, input ce_23, input ce_24, input ce_25, input ce_26,
  input [33:0] X,
  input [33:0] Y,
  output [33:0] R
);
  wire sign_c0;
  reg sign_c1, sign_c2, sign_c3, sign_c4, sign_c5, sign_c6, sign_c7, sign_c8, sign_c9, sign_c10, sign_c11, sign_c12, sign_c13, sign_c14, sign_c15, sign_c16, sign_c17, sign_c18, sign_c19, sign_c20, sign_c21, sign_c22, sign_c23, sign_c24, sign_c25, sign_c26;
  wire [7:0] expX_c0;
  reg [7:0] expX_c1;
  wire [7:0] expY_c0;
  reg [7:0] expY_c1;
  wire [9:0] expSumPreSub_c1;
  reg [9:0] expSumPreSub_c2;
  wire [9:0] bias_c0;
  reg [9:0] bias_c1, bias_c2;
  wire [9:0] expSum_c2;
  reg [9:0] expSum_c3, expSum_c4, expSum_c5, expSum_c6, expSum_c7, expSum_c8, expSum_c9, expSum_c10, expSum_c11, expSum_c12, expSum_c13;
  wire [23:0] sigX_c0;
  wire [23:0] sigY_c0;
  wire [47:0] sigProd_c13;
  reg [47:0] sigProd_c14;
  wire [3:0] excSel_c0;
  reg [1:0] exc_c0, exc_c1, exc_c2, exc_c3, exc_c4, exc_c5, exc_c6, exc_c7, exc_c8, exc_c9, exc_c10, exc_c11, exc_c12, exc_c13, exc_c14, exc_c15, exc_c16, exc_c17, exc_c18, exc_c19, exc_c20, exc_c21, exc_c22, exc_c23, exc_c24, exc_c25, exc_c26;
  wire norm_c13;
  reg norm_c14;
  wire [9:0] expPostNorm_c13;
  reg [9:0] expPostNorm_c14;
  wire [47:0] sigProdExt_c14;
  reg [47:0] sigProdExt_c15;
  wire [32:0] expSig_c14;
  wire sticky_c14;
  reg sticky_c15;
  wire guard_c14;
  reg guard_c15;
  wire round_c15;
  wire [32:0] expSigPostRound_c26;
  reg [1:0] excPostNorm_c26;
  wire [1:0] finalExc_c26;
  assign sign_c0 = X[31] ^ Y[31];
  assign expX_c0 = X[30:23];
  assign expY_c0 = Y[30:23];
  assign expSumPreSub_c1 = ({2'b00, expX_c1}) + ({2'b00, expY_c1});
  assign bias_c0 = 10'd127;
  assign expSum_c2 = expSumPreSub_c2 - bias_c2;
  assign sigX_c0 = {1'b1, X[22:0]};
  assign sigY_c0 = {1'b1, Y[22:0]};
  IntMultiplier_24x24_48_Freq800_uid5 SignificandMultiplication (
    .clk(clk), .ce_1(ce_1), .ce_2(ce_2), .ce_3(ce_3), .ce_4(ce_4), .ce_5(ce_5), .ce_6(ce_6), .ce_7(ce_7), .ce_8(ce_8), .ce_9(ce_9), .ce_10(ce_10), .ce_11(ce_11), .ce_12(ce_12), .ce_13(ce_13),
    .X(sigX_c0),
    .Y(sigY_c0),
    .R(sigProd_c13)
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
  assign norm_c13 = sigProd_c13[47];
  // exponent update
  assign expPostNorm_c13 = expSum_c13 + ({9'b0, norm_c13});
  // significand normalization shift
  assign sigProdExt_c14 = (norm_c14 == 1'b1) ? {sigProd_c14[46:0], 1'b0} : {sigProd_c14[45:0], 2'b00};
  assign expSig_c14 = {expPostNorm_c14, sigProdExt_c14[47:25]};
  assign sticky_c14 = sigProdExt_c14[24];
  assign guard_c14 = (sigProdExt_c14[23:0] == 24'b0) ? 1'b0 : 1'b1;
  assign round_c15 = sticky_c15 & ((guard_c15 & (~(sigProdExt_c15[25]))) | (sigProdExt_c15[25]));
  IntAdder_33_Freq800_uid355 RoundingAdder (
    .clk(clk), .ce_1(ce_1), .ce_2(ce_2), .ce_3(ce_3), .ce_4(ce_4), .ce_5(ce_5), .ce_6(ce_6), .ce_7(ce_7), .ce_8(ce_8), .ce_9(ce_9), .ce_10(ce_10), .ce_11(ce_11), .ce_12(ce_12), .ce_13(ce_13), .ce_14(ce_14), .ce_15(ce_15), .ce_16(ce_16), .ce_17(ce_17), .ce_18(ce_18), .ce_19(ce_19), .ce_20(ce_20), .ce_21(ce_21), .ce_22(ce_22), .ce_23(ce_23), .ce_24(ce_24), .ce_25(ce_25), .ce_26(ce_26),
    .Cin(round_c15),
    .X(expSig_c14),
    .Y(33'b0),
    .R(expSigPostRound_c26)
  );
  always @(*) begin
    case (expSigPostRound_c26[32:31])
      2'b00: excPostNorm_c26 = 2'b01;
      2'b01: excPostNorm_c26 = 2'b10;
      2'b11, 2'b10: excPostNorm_c26 = 2'b00;
      default: excPostNorm_c26 = 2'b11;
    endcase
  end
  assign finalExc_c26 = ((exc_c26 == 2'b11) || (exc_c26 == 2'b10) || (exc_c26 == 2'b00)) ? exc_c26 : excPostNorm_c26;
  assign R = {finalExc_c26, sign_c26, expSigPostRound_c26[30:0]};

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
      sigProd_c14 <= sigProd_c13;
      exc_c14 <= exc_c13;
      norm_c14 <= norm_c13;
      expPostNorm_c14 <= expPostNorm_c13;
    end
    if (ce_15) begin
      sign_c15 <= sign_c14;
      exc_c15 <= exc_c14;
      sigProdExt_c15 <= sigProdExt_c14;
      sticky_c15 <= sticky_c14;
      guard_c15 <= guard_c14;
    end
    if (ce_16) begin
      sign_c16 <= sign_c15;
      exc_c16 <= exc_c15;
    end
    if (ce_17) begin
      sign_c17 <= sign_c16;
      exc_c17 <= exc_c16;
    end
    if (ce_18) begin
      sign_c18 <= sign_c17;
      exc_c18 <= exc_c17;
    end
    if (ce_19) begin
      sign_c19 <= sign_c18;
      exc_c19 <= exc_c18;
    end
    if (ce_20) begin
      sign_c20 <= sign_c19;
      exc_c20 <= exc_c19;
    end
    if (ce_21) begin
      sign_c21 <= sign_c20;
      exc_c21 <= exc_c20;
    end
    if (ce_22) begin
      sign_c22 <= sign_c21;
      exc_c22 <= exc_c21;
    end
    if (ce_23) begin
      sign_c23 <= sign_c22;
      exc_c23 <= exc_c22;
    end
    if (ce_24) begin
      sign_c24 <= sign_c23;
      exc_c24 <= exc_c23;
    end
    if (ce_25) begin
      sign_c25 <= sign_c24;
      exc_c25 <= exc_c24;
    end
    if (ce_26) begin
      sign_c26 <= sign_c25;
      exc_c26 <= exc_c25;
    end
  end
endmodule
