`timescale 1ns/1ps
// FloPoCo's single-precision adder of the VHDL route, 36 stages
// (FloatingPointAdder_32_2_798000 and the entities it instantiates,
// data/vhdl/support/flopoco_ip_cores.vhd, as GHDL binds them), translated
// from the VHDL source to Verilog entity for entity and signal for signal: a
// signal name's _cN is its pipeline stage, a register of stage N takes its
// _c(N-1) value under ce_N, and no register is reset (as in the VHDL).
// Operands and result are FloPoCo's format: two exception bits, sign,
// exponent, fraction.

// X shifted right by S (at most 26 places), with the sticky bit (the OR) of
// what is shifted out. Pipeline depth 6 cycles (FloPoCo's target: Kintex7 at
// 800 MHz). FloPoCo operator by Bogdan Pasca (2008-2011), Florent de Dinechin
// (2008-2019).
module RightShifterSticky24_by_max_26_Freq800_uid4 (
  input clk, input ce_3, input ce_4, input ce_5, input ce_6, input ce_7, input ce_8,
  input [23:0] X,
  input [4:0] S,
  output [25:0] R,
  output Sticky
);
  wire [4:0] ps_c2;
  reg [4:0] ps_c3, ps_c4, ps_c5, ps_c6, ps_c7, ps_c8;
  wire [25:0] Xpadded_c2;
  wire [25:0] level5_c2;
  reg [25:0] level5_c3;
  wire stk4_c3;
  reg stk4_c4;
  wire [25:0] level4_c2;
  reg [25:0] level4_c3, level4_c4;
  wire stk3_c4;
  reg stk3_c5;
  wire [25:0] level3_c3;
  reg [25:0] level3_c4, level3_c5;
  wire stk2_c5;
  reg stk2_c6, stk2_c7;
  wire [25:0] level2_c3;
  reg [25:0] level2_c4, level2_c5, level2_c6, level2_c7;
  wire stk1_c7;
  reg stk1_c8;
  wire [25:0] level1_c3;
  reg [25:0] level1_c4, level1_c5, level1_c6, level1_c7, level1_c8;
  wire stk0_c8;
  wire [25:0] level0_c3;
  assign ps_c2 = S;
  assign Xpadded_c2 = {X, 2'b0};
  assign level5_c2 = Xpadded_c2;
  assign stk4_c3 = ((level5_c3[15:0] != 16'b0) && (ps_c3[4] == 1'b1)) ? 1'b1 : 1'b0;
  assign level4_c2 = (ps_c2[4] == 1'b0) ? level5_c2 : {16'b0, level5_c2[25:16]};
  assign stk3_c4 = (((level4_c4[7:0] != 8'b00000000) && (ps_c4[3] == 1'b1)) || (stk4_c4 == 1'b1)) ? 1'b1 : 1'b0;
  assign level3_c3 = (ps_c3[3] == 1'b0) ? level4_c3 : {8'b0, level4_c3[25:8]};
  assign stk2_c5 = (((level3_c5[3:0] != 4'b0000) && (ps_c5[2] == 1'b1)) || (stk3_c5 == 1'b1)) ? 1'b1 : 1'b0;
  assign level2_c3 = (ps_c3[2] == 1'b0) ? level3_c3 : {4'b0, level3_c3[25:4]};
  assign stk1_c7 = (((level2_c7[1:0] != 2'b00) && (ps_c7[1] == 1'b1)) || (stk2_c7 == 1'b1)) ? 1'b1 : 1'b0;
  assign level1_c3 = (ps_c3[1] == 1'b0) ? level2_c3 : {2'b0, level2_c3[25:2]};
  assign stk0_c8 = (((level1_c8[0] != 1'b0) && (ps_c8[0] == 1'b1)) || (stk1_c8 == 1'b1)) ? 1'b1 : 1'b0;
  assign level0_c3 = (ps_c3[0] == 1'b0) ? level1_c3 : {1'b0, level1_c3[25:1]};
  assign R = level0_c3;
  assign Sticky = stk0_c8;

  always @(posedge clk) begin
    if (ce_3) begin
      ps_c3 <= ps_c2;
      level5_c3 <= level5_c2;
      level4_c3 <= level4_c2;
    end
    if (ce_4) begin
      ps_c4 <= ps_c3;
      stk4_c4 <= stk4_c3;
      level4_c4 <= level4_c3;
      level3_c4 <= level3_c3;
      level2_c4 <= level2_c3;
      level1_c4 <= level1_c3;
    end
    if (ce_5) begin
      ps_c5 <= ps_c4;
      stk3_c5 <= stk3_c4;
      level3_c5 <= level3_c4;
      level2_c5 <= level2_c4;
      level1_c5 <= level1_c4;
    end
    if (ce_6) begin
      ps_c6 <= ps_c5;
      stk2_c6 <= stk2_c5;
      level2_c6 <= level2_c5;
      level1_c6 <= level1_c5;
    end
    if (ce_7) begin
      ps_c7 <= ps_c6;
      stk2_c7 <= stk2_c6;
      level2_c7 <= level2_c6;
      level1_c7 <= level1_c6;
    end
    if (ce_8) begin
      ps_c8 <= ps_c7;
      stk1_c8 <= stk1_c7;
      level1_c8 <= level1_c7;
    end
  end
endmodule

// X + Y + Cin on 27 bits, pipelined as the VHDL: in chunks, each chunk summed
// at its stage with the carry of the one below. Pipeline depth 16 cycles
// (FloPoCo's target: Kintex7 at 800 MHz). FloPoCo operator by Bogdan Pasca,
// Florent de Dinechin (2008-2016).
module IntAdder_27_Freq800_uid6 (
  input clk, input ce_2, input ce_3, input ce_4, input ce_5, input ce_6, input ce_7, input ce_8, input ce_9, input ce_10, input ce_11, input ce_12, input ce_13, input ce_14, input ce_15, input ce_16, input ce_17,
  input [26:0] X,
  input [26:0] Y,
  input Cin,
  output [26:0] R
);
  wire Cin_1_c8;
  reg Cin_1_c9;
  wire [3:0] X_1_c1;
  reg [3:0] X_1_c2, X_1_c3, X_1_c4, X_1_c5, X_1_c6, X_1_c7, X_1_c8, X_1_c9;
  wire [3:0] Y_1_c4;
  reg [3:0] Y_1_c5, Y_1_c6, Y_1_c7, Y_1_c8, Y_1_c9;
  wire [3:0] S_1_c9;
  wire [2:0] R_1_c9;
  reg [2:0] R_1_c10, R_1_c11, R_1_c12, R_1_c13, R_1_c14, R_1_c15, R_1_c16, R_1_c17;
  wire Cin_2_c9;
  reg Cin_2_c10;
  wire [3:0] X_2_c1;
  reg [3:0] X_2_c2, X_2_c3, X_2_c4, X_2_c5, X_2_c6, X_2_c7, X_2_c8, X_2_c9, X_2_c10;
  wire [3:0] Y_2_c4;
  reg [3:0] Y_2_c5, Y_2_c6, Y_2_c7, Y_2_c8, Y_2_c9, Y_2_c10;
  wire [3:0] S_2_c10;
  wire [2:0] R_2_c10;
  reg [2:0] R_2_c11, R_2_c12, R_2_c13, R_2_c14, R_2_c15, R_2_c16, R_2_c17;
  wire Cin_3_c10;
  reg Cin_3_c11;
  wire [3:0] X_3_c1;
  reg [3:0] X_3_c2, X_3_c3, X_3_c4, X_3_c5, X_3_c6, X_3_c7, X_3_c8, X_3_c9, X_3_c10, X_3_c11;
  wire [3:0] Y_3_c4;
  reg [3:0] Y_3_c5, Y_3_c6, Y_3_c7, Y_3_c8, Y_3_c9, Y_3_c10, Y_3_c11;
  wire [3:0] S_3_c11;
  wire [2:0] R_3_c11;
  reg [2:0] R_3_c12, R_3_c13, R_3_c14, R_3_c15, R_3_c16, R_3_c17;
  wire Cin_4_c11;
  reg Cin_4_c12;
  wire [3:0] X_4_c1;
  reg [3:0] X_4_c2, X_4_c3, X_4_c4, X_4_c5, X_4_c6, X_4_c7, X_4_c8, X_4_c9, X_4_c10, X_4_c11, X_4_c12;
  wire [3:0] Y_4_c4;
  reg [3:0] Y_4_c5, Y_4_c6, Y_4_c7, Y_4_c8, Y_4_c9, Y_4_c10, Y_4_c11, Y_4_c12;
  wire [3:0] S_4_c12;
  wire [2:0] R_4_c12;
  reg [2:0] R_4_c13, R_4_c14, R_4_c15, R_4_c16, R_4_c17;
  wire Cin_5_c12;
  reg Cin_5_c13;
  wire [3:0] X_5_c1;
  reg [3:0] X_5_c2, X_5_c3, X_5_c4, X_5_c5, X_5_c6, X_5_c7, X_5_c8, X_5_c9, X_5_c10, X_5_c11, X_5_c12, X_5_c13;
  wire [3:0] Y_5_c4;
  reg [3:0] Y_5_c5, Y_5_c6, Y_5_c7, Y_5_c8, Y_5_c9, Y_5_c10, Y_5_c11, Y_5_c12, Y_5_c13;
  wire [3:0] S_5_c13;
  wire [2:0] R_5_c13;
  reg [2:0] R_5_c14, R_5_c15, R_5_c16, R_5_c17;
  wire Cin_6_c13;
  reg Cin_6_c14;
  wire [3:0] X_6_c1;
  reg [3:0] X_6_c2, X_6_c3, X_6_c4, X_6_c5, X_6_c6, X_6_c7, X_6_c8, X_6_c9, X_6_c10, X_6_c11, X_6_c12, X_6_c13, X_6_c14;
  wire [3:0] Y_6_c4;
  reg [3:0] Y_6_c5, Y_6_c6, Y_6_c7, Y_6_c8, Y_6_c9, Y_6_c10, Y_6_c11, Y_6_c12, Y_6_c13, Y_6_c14;
  wire [3:0] S_6_c14;
  wire [2:0] R_6_c14;
  reg [2:0] R_6_c15, R_6_c16, R_6_c17;
  wire Cin_7_c14;
  reg Cin_7_c15;
  wire [3:0] X_7_c1;
  reg [3:0] X_7_c2, X_7_c3, X_7_c4, X_7_c5, X_7_c6, X_7_c7, X_7_c8, X_7_c9, X_7_c10, X_7_c11, X_7_c12, X_7_c13, X_7_c14, X_7_c15;
  wire [3:0] Y_7_c4;
  reg [3:0] Y_7_c5, Y_7_c6, Y_7_c7, Y_7_c8, Y_7_c9, Y_7_c10, Y_7_c11, Y_7_c12, Y_7_c13, Y_7_c14, Y_7_c15;
  wire [3:0] S_7_c15;
  wire [2:0] R_7_c15;
  reg [2:0] R_7_c16, R_7_c17;
  wire Cin_8_c15;
  reg Cin_8_c16;
  wire [3:0] X_8_c1;
  reg [3:0] X_8_c2, X_8_c3, X_8_c4, X_8_c5, X_8_c6, X_8_c7, X_8_c8, X_8_c9, X_8_c10, X_8_c11, X_8_c12, X_8_c13, X_8_c14, X_8_c15, X_8_c16;
  wire [3:0] Y_8_c4;
  reg [3:0] Y_8_c5, Y_8_c6, Y_8_c7, Y_8_c8, Y_8_c9, Y_8_c10, Y_8_c11, Y_8_c12, Y_8_c13, Y_8_c14, Y_8_c15, Y_8_c16;
  wire [3:0] S_8_c16;
  wire [2:0] R_8_c16;
  reg [2:0] R_8_c17;
  wire Cin_9_c16;
  reg Cin_9_c17;
  wire [3:0] X_9_c1;
  reg [3:0] X_9_c2, X_9_c3, X_9_c4, X_9_c5, X_9_c6, X_9_c7, X_9_c8, X_9_c9, X_9_c10, X_9_c11, X_9_c12, X_9_c13, X_9_c14, X_9_c15, X_9_c16, X_9_c17;
  wire [3:0] Y_9_c4;
  reg [3:0] Y_9_c5, Y_9_c6, Y_9_c7, Y_9_c8, Y_9_c9, Y_9_c10, Y_9_c11, Y_9_c12, Y_9_c13, Y_9_c14, Y_9_c15, Y_9_c16, Y_9_c17;
  wire [3:0] S_9_c17;
  wire [2:0] R_9_c17;
  assign Cin_1_c8 = Cin;
  assign X_1_c1 = {1'b0, X[2:0]};
  assign Y_1_c4 = {1'b0, Y[2:0]};
  assign S_1_c9 = X_1_c9 + Y_1_c9 + {3'b0, Cin_1_c9};
  assign R_1_c9 = S_1_c9[2:0];
  assign Cin_2_c9 = S_1_c9[3];
  assign X_2_c1 = {1'b0, X[5:3]};
  assign Y_2_c4 = {1'b0, Y[5:3]};
  assign S_2_c10 = X_2_c10 + Y_2_c10 + {3'b0, Cin_2_c10};
  assign R_2_c10 = S_2_c10[2:0];
  assign Cin_3_c10 = S_2_c10[3];
  assign X_3_c1 = {1'b0, X[8:6]};
  assign Y_3_c4 = {1'b0, Y[8:6]};
  assign S_3_c11 = X_3_c11 + Y_3_c11 + {3'b0, Cin_3_c11};
  assign R_3_c11 = S_3_c11[2:0];
  assign Cin_4_c11 = S_3_c11[3];
  assign X_4_c1 = {1'b0, X[11:9]};
  assign Y_4_c4 = {1'b0, Y[11:9]};
  assign S_4_c12 = X_4_c12 + Y_4_c12 + {3'b0, Cin_4_c12};
  assign R_4_c12 = S_4_c12[2:0];
  assign Cin_5_c12 = S_4_c12[3];
  assign X_5_c1 = {1'b0, X[14:12]};
  assign Y_5_c4 = {1'b0, Y[14:12]};
  assign S_5_c13 = X_5_c13 + Y_5_c13 + {3'b0, Cin_5_c13};
  assign R_5_c13 = S_5_c13[2:0];
  assign Cin_6_c13 = S_5_c13[3];
  assign X_6_c1 = {1'b0, X[17:15]};
  assign Y_6_c4 = {1'b0, Y[17:15]};
  assign S_6_c14 = X_6_c14 + Y_6_c14 + {3'b0, Cin_6_c14};
  assign R_6_c14 = S_6_c14[2:0];
  assign Cin_7_c14 = S_6_c14[3];
  assign X_7_c1 = {1'b0, X[20:18]};
  assign Y_7_c4 = {1'b0, Y[20:18]};
  assign S_7_c15 = X_7_c15 + Y_7_c15 + {3'b0, Cin_7_c15};
  assign R_7_c15 = S_7_c15[2:0];
  assign Cin_8_c15 = S_7_c15[3];
  assign X_8_c1 = {1'b0, X[23:21]};
  assign Y_8_c4 = {1'b0, Y[23:21]};
  assign S_8_c16 = X_8_c16 + Y_8_c16 + {3'b0, Cin_8_c16};
  assign R_8_c16 = S_8_c16[2:0];
  assign Cin_9_c16 = S_8_c16[3];
  assign X_9_c1 = {1'b0, X[26:24]};
  assign Y_9_c4 = {1'b0, Y[26:24]};
  assign S_9_c17 = X_9_c17 + Y_9_c17 + {3'b0, Cin_9_c17};
  assign R_9_c17 = S_9_c17[2:0];
  assign R = {R_9_c17, R_8_c17, R_7_c17, R_6_c17, R_5_c17, R_4_c17, R_3_c17, R_2_c17, R_1_c17};

  always @(posedge clk) begin
    if (ce_2) begin
      X_1_c2 <= X_1_c1;
      X_2_c2 <= X_2_c1;
      X_3_c2 <= X_3_c1;
      X_4_c2 <= X_4_c1;
      X_5_c2 <= X_5_c1;
      X_6_c2 <= X_6_c1;
      X_7_c2 <= X_7_c1;
      X_8_c2 <= X_8_c1;
      X_9_c2 <= X_9_c1;
    end
    if (ce_3) begin
      X_1_c3 <= X_1_c2;
      X_2_c3 <= X_2_c2;
      X_3_c3 <= X_3_c2;
      X_4_c3 <= X_4_c2;
      X_5_c3 <= X_5_c2;
      X_6_c3 <= X_6_c2;
      X_7_c3 <= X_7_c2;
      X_8_c3 <= X_8_c2;
      X_9_c3 <= X_9_c2;
    end
    if (ce_4) begin
      X_1_c4 <= X_1_c3;
      X_2_c4 <= X_2_c3;
      X_3_c4 <= X_3_c3;
      X_4_c4 <= X_4_c3;
      X_5_c4 <= X_5_c3;
      X_6_c4 <= X_6_c3;
      X_7_c4 <= X_7_c3;
      X_8_c4 <= X_8_c3;
      X_9_c4 <= X_9_c3;
    end
    if (ce_5) begin
      X_1_c5 <= X_1_c4;
      Y_1_c5 <= Y_1_c4;
      X_2_c5 <= X_2_c4;
      Y_2_c5 <= Y_2_c4;
      X_3_c5 <= X_3_c4;
      Y_3_c5 <= Y_3_c4;
      X_4_c5 <= X_4_c4;
      Y_4_c5 <= Y_4_c4;
      X_5_c5 <= X_5_c4;
      Y_5_c5 <= Y_5_c4;
      X_6_c5 <= X_6_c4;
      Y_6_c5 <= Y_6_c4;
      X_7_c5 <= X_7_c4;
      Y_7_c5 <= Y_7_c4;
      X_8_c5 <= X_8_c4;
      Y_8_c5 <= Y_8_c4;
      X_9_c5 <= X_9_c4;
      Y_9_c5 <= Y_9_c4;
    end
    if (ce_6) begin
      X_1_c6 <= X_1_c5;
      Y_1_c6 <= Y_1_c5;
      X_2_c6 <= X_2_c5;
      Y_2_c6 <= Y_2_c5;
      X_3_c6 <= X_3_c5;
      Y_3_c6 <= Y_3_c5;
      X_4_c6 <= X_4_c5;
      Y_4_c6 <= Y_4_c5;
      X_5_c6 <= X_5_c5;
      Y_5_c6 <= Y_5_c5;
      X_6_c6 <= X_6_c5;
      Y_6_c6 <= Y_6_c5;
      X_7_c6 <= X_7_c5;
      Y_7_c6 <= Y_7_c5;
      X_8_c6 <= X_8_c5;
      Y_8_c6 <= Y_8_c5;
      X_9_c6 <= X_9_c5;
      Y_9_c6 <= Y_9_c5;
    end
    if (ce_7) begin
      X_1_c7 <= X_1_c6;
      Y_1_c7 <= Y_1_c6;
      X_2_c7 <= X_2_c6;
      Y_2_c7 <= Y_2_c6;
      X_3_c7 <= X_3_c6;
      Y_3_c7 <= Y_3_c6;
      X_4_c7 <= X_4_c6;
      Y_4_c7 <= Y_4_c6;
      X_5_c7 <= X_5_c6;
      Y_5_c7 <= Y_5_c6;
      X_6_c7 <= X_6_c6;
      Y_6_c7 <= Y_6_c6;
      X_7_c7 <= X_7_c6;
      Y_7_c7 <= Y_7_c6;
      X_8_c7 <= X_8_c6;
      Y_8_c7 <= Y_8_c6;
      X_9_c7 <= X_9_c6;
      Y_9_c7 <= Y_9_c6;
    end
    if (ce_8) begin
      X_1_c8 <= X_1_c7;
      Y_1_c8 <= Y_1_c7;
      X_2_c8 <= X_2_c7;
      Y_2_c8 <= Y_2_c7;
      X_3_c8 <= X_3_c7;
      Y_3_c8 <= Y_3_c7;
      X_4_c8 <= X_4_c7;
      Y_4_c8 <= Y_4_c7;
      X_5_c8 <= X_5_c7;
      Y_5_c8 <= Y_5_c7;
      X_6_c8 <= X_6_c7;
      Y_6_c8 <= Y_6_c7;
      X_7_c8 <= X_7_c7;
      Y_7_c8 <= Y_7_c7;
      X_8_c8 <= X_8_c7;
      Y_8_c8 <= Y_8_c7;
      X_9_c8 <= X_9_c7;
      Y_9_c8 <= Y_9_c7;
    end
    if (ce_9) begin
      Cin_1_c9 <= Cin_1_c8;
      X_1_c9 <= X_1_c8;
      Y_1_c9 <= Y_1_c8;
      X_2_c9 <= X_2_c8;
      Y_2_c9 <= Y_2_c8;
      X_3_c9 <= X_3_c8;
      Y_3_c9 <= Y_3_c8;
      X_4_c9 <= X_4_c8;
      Y_4_c9 <= Y_4_c8;
      X_5_c9 <= X_5_c8;
      Y_5_c9 <= Y_5_c8;
      X_6_c9 <= X_6_c8;
      Y_6_c9 <= Y_6_c8;
      X_7_c9 <= X_7_c8;
      Y_7_c9 <= Y_7_c8;
      X_8_c9 <= X_8_c8;
      Y_8_c9 <= Y_8_c8;
      X_9_c9 <= X_9_c8;
      Y_9_c9 <= Y_9_c8;
    end
    if (ce_10) begin
      R_1_c10 <= R_1_c9;
      Cin_2_c10 <= Cin_2_c9;
      X_2_c10 <= X_2_c9;
      Y_2_c10 <= Y_2_c9;
      X_3_c10 <= X_3_c9;
      Y_3_c10 <= Y_3_c9;
      X_4_c10 <= X_4_c9;
      Y_4_c10 <= Y_4_c9;
      X_5_c10 <= X_5_c9;
      Y_5_c10 <= Y_5_c9;
      X_6_c10 <= X_6_c9;
      Y_6_c10 <= Y_6_c9;
      X_7_c10 <= X_7_c9;
      Y_7_c10 <= Y_7_c9;
      X_8_c10 <= X_8_c9;
      Y_8_c10 <= Y_8_c9;
      X_9_c10 <= X_9_c9;
      Y_9_c10 <= Y_9_c9;
    end
    if (ce_11) begin
      R_1_c11 <= R_1_c10;
      R_2_c11 <= R_2_c10;
      Cin_3_c11 <= Cin_3_c10;
      X_3_c11 <= X_3_c10;
      Y_3_c11 <= Y_3_c10;
      X_4_c11 <= X_4_c10;
      Y_4_c11 <= Y_4_c10;
      X_5_c11 <= X_5_c10;
      Y_5_c11 <= Y_5_c10;
      X_6_c11 <= X_6_c10;
      Y_6_c11 <= Y_6_c10;
      X_7_c11 <= X_7_c10;
      Y_7_c11 <= Y_7_c10;
      X_8_c11 <= X_8_c10;
      Y_8_c11 <= Y_8_c10;
      X_9_c11 <= X_9_c10;
      Y_9_c11 <= Y_9_c10;
    end
    if (ce_12) begin
      R_1_c12 <= R_1_c11;
      R_2_c12 <= R_2_c11;
      R_3_c12 <= R_3_c11;
      Cin_4_c12 <= Cin_4_c11;
      X_4_c12 <= X_4_c11;
      Y_4_c12 <= Y_4_c11;
      X_5_c12 <= X_5_c11;
      Y_5_c12 <= Y_5_c11;
      X_6_c12 <= X_6_c11;
      Y_6_c12 <= Y_6_c11;
      X_7_c12 <= X_7_c11;
      Y_7_c12 <= Y_7_c11;
      X_8_c12 <= X_8_c11;
      Y_8_c12 <= Y_8_c11;
      X_9_c12 <= X_9_c11;
      Y_9_c12 <= Y_9_c11;
    end
    if (ce_13) begin
      R_1_c13 <= R_1_c12;
      R_2_c13 <= R_2_c12;
      R_3_c13 <= R_3_c12;
      R_4_c13 <= R_4_c12;
      Cin_5_c13 <= Cin_5_c12;
      X_5_c13 <= X_5_c12;
      Y_5_c13 <= Y_5_c12;
      X_6_c13 <= X_6_c12;
      Y_6_c13 <= Y_6_c12;
      X_7_c13 <= X_7_c12;
      Y_7_c13 <= Y_7_c12;
      X_8_c13 <= X_8_c12;
      Y_8_c13 <= Y_8_c12;
      X_9_c13 <= X_9_c12;
      Y_9_c13 <= Y_9_c12;
    end
    if (ce_14) begin
      R_1_c14 <= R_1_c13;
      R_2_c14 <= R_2_c13;
      R_3_c14 <= R_3_c13;
      R_4_c14 <= R_4_c13;
      R_5_c14 <= R_5_c13;
      Cin_6_c14 <= Cin_6_c13;
      X_6_c14 <= X_6_c13;
      Y_6_c14 <= Y_6_c13;
      X_7_c14 <= X_7_c13;
      Y_7_c14 <= Y_7_c13;
      X_8_c14 <= X_8_c13;
      Y_8_c14 <= Y_8_c13;
      X_9_c14 <= X_9_c13;
      Y_9_c14 <= Y_9_c13;
    end
    if (ce_15) begin
      R_1_c15 <= R_1_c14;
      R_2_c15 <= R_2_c14;
      R_3_c15 <= R_3_c14;
      R_4_c15 <= R_4_c14;
      R_5_c15 <= R_5_c14;
      R_6_c15 <= R_6_c14;
      Cin_7_c15 <= Cin_7_c14;
      X_7_c15 <= X_7_c14;
      Y_7_c15 <= Y_7_c14;
      X_8_c15 <= X_8_c14;
      Y_8_c15 <= Y_8_c14;
      X_9_c15 <= X_9_c14;
      Y_9_c15 <= Y_9_c14;
    end
    if (ce_16) begin
      R_1_c16 <= R_1_c15;
      R_2_c16 <= R_2_c15;
      R_3_c16 <= R_3_c15;
      R_4_c16 <= R_4_c15;
      R_5_c16 <= R_5_c15;
      R_6_c16 <= R_6_c15;
      R_7_c16 <= R_7_c15;
      Cin_8_c16 <= Cin_8_c15;
      X_8_c16 <= X_8_c15;
      Y_8_c16 <= Y_8_c15;
      X_9_c16 <= X_9_c15;
      Y_9_c16 <= Y_9_c15;
    end
    if (ce_17) begin
      R_1_c17 <= R_1_c16;
      R_2_c17 <= R_2_c16;
      R_3_c17 <= R_3_c16;
      R_4_c17 <= R_4_c16;
      R_5_c17 <= R_5_c16;
      R_6_c17 <= R_6_c16;
      R_7_c17 <= R_7_c16;
      R_8_c17 <= R_8_c16;
      Cin_9_c17 <= Cin_9_c16;
      X_9_c17 <= X_9_c16;
      Y_9_c17 <= Y_9_c16;
    end
  end
endmodule

// The count of leading zeros of X, and X shifted left by it. Pipeline depth 6
// cycles (FloPoCo's target: Kintex7 at 800 MHz). FloPoCo operator by Florent
// de Dinechin, (2007-2020).
module Normalizer_Z_28_28_28_Freq800_uid8 (
  input clk, input ce_18, input ce_19, input ce_20, input ce_21, input ce_22, input ce_23,
  input [27:0] X,
  output [4:0] Count,
  output [27:0] R
);
  wire [27:0] level5_c17;
  reg [27:0] level5_c18;
  wire count4_c18;
  reg count4_c19, count4_c20, count4_c21, count4_c22;
  wire [27:0] level4_c18;
  reg [27:0] level4_c19;
  wire count3_c19;
  reg count3_c20, count3_c21, count3_c22;
  wire [27:0] level3_c19;
  reg [27:0] level3_c20;
  wire count2_c20;
  reg count2_c21, count2_c22;
  wire [27:0] level2_c20;
  reg [27:0] level2_c21, level2_c22;
  wire count1_c21;
  reg count1_c22;
  wire [27:0] level1_c22;
  reg [27:0] level1_c23;
  wire count0_c22;
  reg count0_c23;
  wire [27:0] level0_c23;
  wire [4:0] sCount_c22;
  assign level5_c17 = X;
  assign count4_c18 = (level5_c18[27:12] == 16'b0) ? 1'b1 : 1'b0;
  assign level4_c18 = (count4_c18 == 1'b0) ? level5_c18 : {level5_c18[11:0], 16'b0};
  assign count3_c19 = (level4_c19[27:20] == 8'b0) ? 1'b1 : 1'b0;
  assign level3_c19 = (count3_c19 == 1'b0) ? level4_c19 : {level4_c19[19:0], 8'b0};
  assign count2_c20 = (level3_c20[27:24] == 4'b0) ? 1'b1 : 1'b0;
  assign level2_c20 = (count2_c20 == 1'b0) ? level3_c20 : {level3_c20[23:0], 4'b0};
  assign count1_c21 = (level2_c21[27:26] == 2'b0) ? 1'b1 : 1'b0;
  assign level1_c22 = (count1_c22 == 1'b0) ? level2_c22 : {level2_c22[25:0], 2'b0};
  assign count0_c22 = (level1_c22[27] == 1'b0) ? 1'b1 : 1'b0;
  assign level0_c23 = (count0_c23 == 1'b0) ? level1_c23 : {level1_c23[26:0], 1'b0};
  assign R = level0_c23;
  assign sCount_c22 = {count4_c22, count3_c22, count2_c22, count1_c22, count0_c22};
  assign Count = sCount_c22;

  always @(posedge clk) begin
    if (ce_18) begin
      level5_c18 <= level5_c17;
    end
    if (ce_19) begin
      count4_c19 <= count4_c18;
      level4_c19 <= level4_c18;
    end
    if (ce_20) begin
      count4_c20 <= count4_c19;
      count3_c20 <= count3_c19;
      level3_c20 <= level3_c19;
    end
    if (ce_21) begin
      count4_c21 <= count4_c20;
      count3_c21 <= count3_c20;
      count2_c21 <= count2_c20;
      level2_c21 <= level2_c20;
    end
    if (ce_22) begin
      count4_c22 <= count4_c21;
      count3_c22 <= count3_c21;
      count2_c22 <= count2_c21;
      level2_c22 <= level2_c21;
      count1_c22 <= count1_c21;
    end
    if (ce_23) begin
      level1_c23 <= level1_c22;
      count0_c23 <= count0_c22;
    end
  end
endmodule

// X + Y + Cin on 34 bits, pipelined as the VHDL: in chunks, each chunk summed
// at its stage with the carry of the one below. Pipeline depth 35 cycles
// (FloPoCo's target: Kintex7 at 800 MHz). FloPoCo operator by Bogdan Pasca,
// Florent de Dinechin (2008-2016).
module IntAdder_34_Freq800_uid11 (
  input clk, input ce_1, input ce_2, input ce_3, input ce_4, input ce_5, input ce_6, input ce_7, input ce_8, input ce_9, input ce_10, input ce_11, input ce_12, input ce_13, input ce_14, input ce_15, input ce_16, input ce_17, input ce_18, input ce_19, input ce_20, input ce_21, input ce_22, input ce_23, input ce_24, input ce_25, input ce_26, input ce_27, input ce_28, input ce_29, input ce_30, input ce_31, input ce_32, input ce_33, input ce_34, input ce_35,
  input [33:0] X,
  input [33:0] Y,
  input Cin,
  output [33:0] R
);
  wire Cin_1_c23;
  reg Cin_1_c24;
  wire [3:0] X_1_c23;
  reg [3:0] X_1_c24;
  wire [3:0] Y_1_c0;
  reg [3:0] Y_1_c1, Y_1_c2, Y_1_c3, Y_1_c4, Y_1_c5, Y_1_c6, Y_1_c7, Y_1_c8, Y_1_c9, Y_1_c10, Y_1_c11, Y_1_c12, Y_1_c13, Y_1_c14, Y_1_c15, Y_1_c16, Y_1_c17, Y_1_c18, Y_1_c19, Y_1_c20, Y_1_c21, Y_1_c22, Y_1_c23, Y_1_c24;
  wire [3:0] S_1_c24;
  wire [2:0] R_1_c24;
  reg [2:0] R_1_c25, R_1_c26, R_1_c27, R_1_c28, R_1_c29, R_1_c30, R_1_c31, R_1_c32, R_1_c33, R_1_c34, R_1_c35;
  wire Cin_2_c24;
  reg Cin_2_c25;
  wire [3:0] X_2_c23;
  reg [3:0] X_2_c24, X_2_c25;
  wire [3:0] Y_2_c0;
  reg [3:0] Y_2_c1, Y_2_c2, Y_2_c3, Y_2_c4, Y_2_c5, Y_2_c6, Y_2_c7, Y_2_c8, Y_2_c9, Y_2_c10, Y_2_c11, Y_2_c12, Y_2_c13, Y_2_c14, Y_2_c15, Y_2_c16, Y_2_c17, Y_2_c18, Y_2_c19, Y_2_c20, Y_2_c21, Y_2_c22, Y_2_c23, Y_2_c24, Y_2_c25;
  wire [3:0] S_2_c25;
  wire [2:0] R_2_c25;
  reg [2:0] R_2_c26, R_2_c27, R_2_c28, R_2_c29, R_2_c30, R_2_c31, R_2_c32, R_2_c33, R_2_c34, R_2_c35;
  wire Cin_3_c25;
  reg Cin_3_c26;
  wire [3:0] X_3_c23;
  reg [3:0] X_3_c24, X_3_c25, X_3_c26;
  wire [3:0] Y_3_c0;
  reg [3:0] Y_3_c1, Y_3_c2, Y_3_c3, Y_3_c4, Y_3_c5, Y_3_c6, Y_3_c7, Y_3_c8, Y_3_c9, Y_3_c10, Y_3_c11, Y_3_c12, Y_3_c13, Y_3_c14, Y_3_c15, Y_3_c16, Y_3_c17, Y_3_c18, Y_3_c19, Y_3_c20, Y_3_c21, Y_3_c22, Y_3_c23, Y_3_c24, Y_3_c25, Y_3_c26;
  wire [3:0] S_3_c26;
  wire [2:0] R_3_c26;
  reg [2:0] R_3_c27, R_3_c28, R_3_c29, R_3_c30, R_3_c31, R_3_c32, R_3_c33, R_3_c34, R_3_c35;
  wire Cin_4_c26;
  reg Cin_4_c27;
  wire [3:0] X_4_c23;
  reg [3:0] X_4_c24, X_4_c25, X_4_c26, X_4_c27;
  wire [3:0] Y_4_c0;
  reg [3:0] Y_4_c1, Y_4_c2, Y_4_c3, Y_4_c4, Y_4_c5, Y_4_c6, Y_4_c7, Y_4_c8, Y_4_c9, Y_4_c10, Y_4_c11, Y_4_c12, Y_4_c13, Y_4_c14, Y_4_c15, Y_4_c16, Y_4_c17, Y_4_c18, Y_4_c19, Y_4_c20, Y_4_c21, Y_4_c22, Y_4_c23, Y_4_c24, Y_4_c25, Y_4_c26, Y_4_c27;
  wire [3:0] S_4_c27;
  wire [2:0] R_4_c27;
  reg [2:0] R_4_c28, R_4_c29, R_4_c30, R_4_c31, R_4_c32, R_4_c33, R_4_c34, R_4_c35;
  wire Cin_5_c27;
  reg Cin_5_c28;
  wire [3:0] X_5_c23;
  reg [3:0] X_5_c24, X_5_c25, X_5_c26, X_5_c27, X_5_c28;
  wire [3:0] Y_5_c0;
  reg [3:0] Y_5_c1, Y_5_c2, Y_5_c3, Y_5_c4, Y_5_c5, Y_5_c6, Y_5_c7, Y_5_c8, Y_5_c9, Y_5_c10, Y_5_c11, Y_5_c12, Y_5_c13, Y_5_c14, Y_5_c15, Y_5_c16, Y_5_c17, Y_5_c18, Y_5_c19, Y_5_c20, Y_5_c21, Y_5_c22, Y_5_c23, Y_5_c24, Y_5_c25, Y_5_c26, Y_5_c27, Y_5_c28;
  wire [3:0] S_5_c28;
  wire [2:0] R_5_c28;
  reg [2:0] R_5_c29, R_5_c30, R_5_c31, R_5_c32, R_5_c33, R_5_c34, R_5_c35;
  wire Cin_6_c28;
  reg Cin_6_c29;
  wire [3:0] X_6_c23;
  reg [3:0] X_6_c24, X_6_c25, X_6_c26, X_6_c27, X_6_c28, X_6_c29;
  wire [3:0] Y_6_c0;
  reg [3:0] Y_6_c1, Y_6_c2, Y_6_c3, Y_6_c4, Y_6_c5, Y_6_c6, Y_6_c7, Y_6_c8, Y_6_c9, Y_6_c10, Y_6_c11, Y_6_c12, Y_6_c13, Y_6_c14, Y_6_c15, Y_6_c16, Y_6_c17, Y_6_c18, Y_6_c19, Y_6_c20, Y_6_c21, Y_6_c22, Y_6_c23, Y_6_c24, Y_6_c25, Y_6_c26, Y_6_c27, Y_6_c28, Y_6_c29;
  wire [3:0] S_6_c29;
  wire [2:0] R_6_c29;
  reg [2:0] R_6_c30, R_6_c31, R_6_c32, R_6_c33, R_6_c34, R_6_c35;
  wire Cin_7_c29;
  reg Cin_7_c30;
  wire [3:0] X_7_c23;
  reg [3:0] X_7_c24, X_7_c25, X_7_c26, X_7_c27, X_7_c28, X_7_c29, X_7_c30;
  wire [3:0] Y_7_c0;
  reg [3:0] Y_7_c1, Y_7_c2, Y_7_c3, Y_7_c4, Y_7_c5, Y_7_c6, Y_7_c7, Y_7_c8, Y_7_c9, Y_7_c10, Y_7_c11, Y_7_c12, Y_7_c13, Y_7_c14, Y_7_c15, Y_7_c16, Y_7_c17, Y_7_c18, Y_7_c19, Y_7_c20, Y_7_c21, Y_7_c22, Y_7_c23, Y_7_c24, Y_7_c25, Y_7_c26, Y_7_c27, Y_7_c28, Y_7_c29, Y_7_c30;
  wire [3:0] S_7_c30;
  wire [2:0] R_7_c30;
  reg [2:0] R_7_c31, R_7_c32, R_7_c33, R_7_c34, R_7_c35;
  wire Cin_8_c30;
  reg Cin_8_c31;
  wire [3:0] X_8_c23;
  reg [3:0] X_8_c24, X_8_c25, X_8_c26, X_8_c27, X_8_c28, X_8_c29, X_8_c30, X_8_c31;
  wire [3:0] Y_8_c0;
  reg [3:0] Y_8_c1, Y_8_c2, Y_8_c3, Y_8_c4, Y_8_c5, Y_8_c6, Y_8_c7, Y_8_c8, Y_8_c9, Y_8_c10, Y_8_c11, Y_8_c12, Y_8_c13, Y_8_c14, Y_8_c15, Y_8_c16, Y_8_c17, Y_8_c18, Y_8_c19, Y_8_c20, Y_8_c21, Y_8_c22, Y_8_c23, Y_8_c24, Y_8_c25, Y_8_c26, Y_8_c27, Y_8_c28, Y_8_c29, Y_8_c30, Y_8_c31;
  wire [3:0] S_8_c31;
  wire [2:0] R_8_c31;
  reg [2:0] R_8_c32, R_8_c33, R_8_c34, R_8_c35;
  wire Cin_9_c31;
  reg Cin_9_c32;
  wire [3:0] X_9_c23;
  reg [3:0] X_9_c24, X_9_c25, X_9_c26, X_9_c27, X_9_c28, X_9_c29, X_9_c30, X_9_c31, X_9_c32;
  wire [3:0] Y_9_c0;
  reg [3:0] Y_9_c1, Y_9_c2, Y_9_c3, Y_9_c4, Y_9_c5, Y_9_c6, Y_9_c7, Y_9_c8, Y_9_c9, Y_9_c10, Y_9_c11, Y_9_c12, Y_9_c13, Y_9_c14, Y_9_c15, Y_9_c16, Y_9_c17, Y_9_c18, Y_9_c19, Y_9_c20, Y_9_c21, Y_9_c22, Y_9_c23, Y_9_c24, Y_9_c25, Y_9_c26, Y_9_c27, Y_9_c28, Y_9_c29, Y_9_c30, Y_9_c31, Y_9_c32;
  wire [3:0] S_9_c32;
  wire [2:0] R_9_c32;
  reg [2:0] R_9_c33, R_9_c34, R_9_c35;
  wire Cin_10_c32;
  reg Cin_10_c33;
  wire [3:0] X_10_c23;
  reg [3:0] X_10_c24, X_10_c25, X_10_c26, X_10_c27, X_10_c28, X_10_c29, X_10_c30, X_10_c31, X_10_c32, X_10_c33;
  wire [3:0] Y_10_c0;
  reg [3:0] Y_10_c1, Y_10_c2, Y_10_c3, Y_10_c4, Y_10_c5, Y_10_c6, Y_10_c7, Y_10_c8, Y_10_c9, Y_10_c10, Y_10_c11, Y_10_c12, Y_10_c13, Y_10_c14, Y_10_c15, Y_10_c16, Y_10_c17, Y_10_c18, Y_10_c19, Y_10_c20, Y_10_c21, Y_10_c22, Y_10_c23, Y_10_c24, Y_10_c25, Y_10_c26, Y_10_c27, Y_10_c28, Y_10_c29, Y_10_c30, Y_10_c31, Y_10_c32, Y_10_c33;
  wire [3:0] S_10_c33;
  wire [2:0] R_10_c33;
  reg [2:0] R_10_c34, R_10_c35;
  wire Cin_11_c33;
  reg Cin_11_c34;
  wire [3:0] X_11_c23;
  reg [3:0] X_11_c24, X_11_c25, X_11_c26, X_11_c27, X_11_c28, X_11_c29, X_11_c30, X_11_c31, X_11_c32, X_11_c33, X_11_c34;
  wire [3:0] Y_11_c0;
  reg [3:0] Y_11_c1, Y_11_c2, Y_11_c3, Y_11_c4, Y_11_c5, Y_11_c6, Y_11_c7, Y_11_c8, Y_11_c9, Y_11_c10, Y_11_c11, Y_11_c12, Y_11_c13, Y_11_c14, Y_11_c15, Y_11_c16, Y_11_c17, Y_11_c18, Y_11_c19, Y_11_c20, Y_11_c21, Y_11_c22, Y_11_c23, Y_11_c24, Y_11_c25, Y_11_c26, Y_11_c27, Y_11_c28, Y_11_c29, Y_11_c30, Y_11_c31, Y_11_c32, Y_11_c33, Y_11_c34;
  wire [3:0] S_11_c34;
  wire [2:0] R_11_c34;
  reg [2:0] R_11_c35;
  wire Cin_12_c34;
  reg Cin_12_c35;
  wire [1:0] X_12_c23;
  reg [1:0] X_12_c24, X_12_c25, X_12_c26, X_12_c27, X_12_c28, X_12_c29, X_12_c30, X_12_c31, X_12_c32, X_12_c33, X_12_c34, X_12_c35;
  wire [1:0] Y_12_c0;
  reg [1:0] Y_12_c1, Y_12_c2, Y_12_c3, Y_12_c4, Y_12_c5, Y_12_c6, Y_12_c7, Y_12_c8, Y_12_c9, Y_12_c10, Y_12_c11, Y_12_c12, Y_12_c13, Y_12_c14, Y_12_c15, Y_12_c16, Y_12_c17, Y_12_c18, Y_12_c19, Y_12_c20, Y_12_c21, Y_12_c22, Y_12_c23, Y_12_c24, Y_12_c25, Y_12_c26, Y_12_c27, Y_12_c28, Y_12_c29, Y_12_c30, Y_12_c31, Y_12_c32, Y_12_c33, Y_12_c34, Y_12_c35;
  wire [1:0] S_12_c35;
  wire [0:0] R_12_c35;
  assign Cin_1_c23 = Cin;
  assign X_1_c23 = {1'b0, X[2:0]};
  assign Y_1_c0 = {1'b0, Y[2:0]};
  assign S_1_c24 = X_1_c24 + Y_1_c24 + {3'b0, Cin_1_c24};
  assign R_1_c24 = S_1_c24[2:0];
  assign Cin_2_c24 = S_1_c24[3];
  assign X_2_c23 = {1'b0, X[5:3]};
  assign Y_2_c0 = {1'b0, Y[5:3]};
  assign S_2_c25 = X_2_c25 + Y_2_c25 + {3'b0, Cin_2_c25};
  assign R_2_c25 = S_2_c25[2:0];
  assign Cin_3_c25 = S_2_c25[3];
  assign X_3_c23 = {1'b0, X[8:6]};
  assign Y_3_c0 = {1'b0, Y[8:6]};
  assign S_3_c26 = X_3_c26 + Y_3_c26 + {3'b0, Cin_3_c26};
  assign R_3_c26 = S_3_c26[2:0];
  assign Cin_4_c26 = S_3_c26[3];
  assign X_4_c23 = {1'b0, X[11:9]};
  assign Y_4_c0 = {1'b0, Y[11:9]};
  assign S_4_c27 = X_4_c27 + Y_4_c27 + {3'b0, Cin_4_c27};
  assign R_4_c27 = S_4_c27[2:0];
  assign Cin_5_c27 = S_4_c27[3];
  assign X_5_c23 = {1'b0, X[14:12]};
  assign Y_5_c0 = {1'b0, Y[14:12]};
  assign S_5_c28 = X_5_c28 + Y_5_c28 + {3'b0, Cin_5_c28};
  assign R_5_c28 = S_5_c28[2:0];
  assign Cin_6_c28 = S_5_c28[3];
  assign X_6_c23 = {1'b0, X[17:15]};
  assign Y_6_c0 = {1'b0, Y[17:15]};
  assign S_6_c29 = X_6_c29 + Y_6_c29 + {3'b0, Cin_6_c29};
  assign R_6_c29 = S_6_c29[2:0];
  assign Cin_7_c29 = S_6_c29[3];
  assign X_7_c23 = {1'b0, X[20:18]};
  assign Y_7_c0 = {1'b0, Y[20:18]};
  assign S_7_c30 = X_7_c30 + Y_7_c30 + {3'b0, Cin_7_c30};
  assign R_7_c30 = S_7_c30[2:0];
  assign Cin_8_c30 = S_7_c30[3];
  assign X_8_c23 = {1'b0, X[23:21]};
  assign Y_8_c0 = {1'b0, Y[23:21]};
  assign S_8_c31 = X_8_c31 + Y_8_c31 + {3'b0, Cin_8_c31};
  assign R_8_c31 = S_8_c31[2:0];
  assign Cin_9_c31 = S_8_c31[3];
  assign X_9_c23 = {1'b0, X[26:24]};
  assign Y_9_c0 = {1'b0, Y[26:24]};
  assign S_9_c32 = X_9_c32 + Y_9_c32 + {3'b0, Cin_9_c32};
  assign R_9_c32 = S_9_c32[2:0];
  assign Cin_10_c32 = S_9_c32[3];
  assign X_10_c23 = {1'b0, X[29:27]};
  assign Y_10_c0 = {1'b0, Y[29:27]};
  assign S_10_c33 = X_10_c33 + Y_10_c33 + {3'b0, Cin_10_c33};
  assign R_10_c33 = S_10_c33[2:0];
  assign Cin_11_c33 = S_10_c33[3];
  assign X_11_c23 = {1'b0, X[32:30]};
  assign Y_11_c0 = {1'b0, Y[32:30]};
  assign S_11_c34 = X_11_c34 + Y_11_c34 + {3'b0, Cin_11_c34};
  assign R_11_c34 = S_11_c34[2:0];
  assign Cin_12_c34 = S_11_c34[3];
  assign X_12_c23 = {1'b0, X[33]};
  assign Y_12_c0 = {1'b0, Y[33]};
  assign S_12_c35 = X_12_c35 + Y_12_c35 + {1'b0, Cin_12_c35};
  assign R_12_c35 = S_12_c35[0];
  assign R = {R_12_c35, R_11_c35, R_10_c35, R_9_c35, R_8_c35, R_7_c35, R_6_c35, R_5_c35, R_4_c35, R_3_c35, R_2_c35, R_1_c35};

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
    end
    if (ce_24) begin
      Cin_1_c24 <= Cin_1_c23;
      X_1_c24 <= X_1_c23;
      Y_1_c24 <= Y_1_c23;
      X_2_c24 <= X_2_c23;
      Y_2_c24 <= Y_2_c23;
      X_3_c24 <= X_3_c23;
      Y_3_c24 <= Y_3_c23;
      X_4_c24 <= X_4_c23;
      Y_4_c24 <= Y_4_c23;
      X_5_c24 <= X_5_c23;
      Y_5_c24 <= Y_5_c23;
      X_6_c24 <= X_6_c23;
      Y_6_c24 <= Y_6_c23;
      X_7_c24 <= X_7_c23;
      Y_7_c24 <= Y_7_c23;
      X_8_c24 <= X_8_c23;
      Y_8_c24 <= Y_8_c23;
      X_9_c24 <= X_9_c23;
      Y_9_c24 <= Y_9_c23;
      X_10_c24 <= X_10_c23;
      Y_10_c24 <= Y_10_c23;
      X_11_c24 <= X_11_c23;
      Y_11_c24 <= Y_11_c23;
      X_12_c24 <= X_12_c23;
      Y_12_c24 <= Y_12_c23;
    end
    if (ce_25) begin
      R_1_c25 <= R_1_c24;
      Cin_2_c25 <= Cin_2_c24;
      X_2_c25 <= X_2_c24;
      Y_2_c25 <= Y_2_c24;
      X_3_c25 <= X_3_c24;
      Y_3_c25 <= Y_3_c24;
      X_4_c25 <= X_4_c24;
      Y_4_c25 <= Y_4_c24;
      X_5_c25 <= X_5_c24;
      Y_5_c25 <= Y_5_c24;
      X_6_c25 <= X_6_c24;
      Y_6_c25 <= Y_6_c24;
      X_7_c25 <= X_7_c24;
      Y_7_c25 <= Y_7_c24;
      X_8_c25 <= X_8_c24;
      Y_8_c25 <= Y_8_c24;
      X_9_c25 <= X_9_c24;
      Y_9_c25 <= Y_9_c24;
      X_10_c25 <= X_10_c24;
      Y_10_c25 <= Y_10_c24;
      X_11_c25 <= X_11_c24;
      Y_11_c25 <= Y_11_c24;
      X_12_c25 <= X_12_c24;
      Y_12_c25 <= Y_12_c24;
    end
    if (ce_26) begin
      R_1_c26 <= R_1_c25;
      R_2_c26 <= R_2_c25;
      Cin_3_c26 <= Cin_3_c25;
      X_3_c26 <= X_3_c25;
      Y_3_c26 <= Y_3_c25;
      X_4_c26 <= X_4_c25;
      Y_4_c26 <= Y_4_c25;
      X_5_c26 <= X_5_c25;
      Y_5_c26 <= Y_5_c25;
      X_6_c26 <= X_6_c25;
      Y_6_c26 <= Y_6_c25;
      X_7_c26 <= X_7_c25;
      Y_7_c26 <= Y_7_c25;
      X_8_c26 <= X_8_c25;
      Y_8_c26 <= Y_8_c25;
      X_9_c26 <= X_9_c25;
      Y_9_c26 <= Y_9_c25;
      X_10_c26 <= X_10_c25;
      Y_10_c26 <= Y_10_c25;
      X_11_c26 <= X_11_c25;
      Y_11_c26 <= Y_11_c25;
      X_12_c26 <= X_12_c25;
      Y_12_c26 <= Y_12_c25;
    end
    if (ce_27) begin
      R_1_c27 <= R_1_c26;
      R_2_c27 <= R_2_c26;
      R_3_c27 <= R_3_c26;
      Cin_4_c27 <= Cin_4_c26;
      X_4_c27 <= X_4_c26;
      Y_4_c27 <= Y_4_c26;
      X_5_c27 <= X_5_c26;
      Y_5_c27 <= Y_5_c26;
      X_6_c27 <= X_6_c26;
      Y_6_c27 <= Y_6_c26;
      X_7_c27 <= X_7_c26;
      Y_7_c27 <= Y_7_c26;
      X_8_c27 <= X_8_c26;
      Y_8_c27 <= Y_8_c26;
      X_9_c27 <= X_9_c26;
      Y_9_c27 <= Y_9_c26;
      X_10_c27 <= X_10_c26;
      Y_10_c27 <= Y_10_c26;
      X_11_c27 <= X_11_c26;
      Y_11_c27 <= Y_11_c26;
      X_12_c27 <= X_12_c26;
      Y_12_c27 <= Y_12_c26;
    end
    if (ce_28) begin
      R_1_c28 <= R_1_c27;
      R_2_c28 <= R_2_c27;
      R_3_c28 <= R_3_c27;
      R_4_c28 <= R_4_c27;
      Cin_5_c28 <= Cin_5_c27;
      X_5_c28 <= X_5_c27;
      Y_5_c28 <= Y_5_c27;
      X_6_c28 <= X_6_c27;
      Y_6_c28 <= Y_6_c27;
      X_7_c28 <= X_7_c27;
      Y_7_c28 <= Y_7_c27;
      X_8_c28 <= X_8_c27;
      Y_8_c28 <= Y_8_c27;
      X_9_c28 <= X_9_c27;
      Y_9_c28 <= Y_9_c27;
      X_10_c28 <= X_10_c27;
      Y_10_c28 <= Y_10_c27;
      X_11_c28 <= X_11_c27;
      Y_11_c28 <= Y_11_c27;
      X_12_c28 <= X_12_c27;
      Y_12_c28 <= Y_12_c27;
    end
    if (ce_29) begin
      R_1_c29 <= R_1_c28;
      R_2_c29 <= R_2_c28;
      R_3_c29 <= R_3_c28;
      R_4_c29 <= R_4_c28;
      R_5_c29 <= R_5_c28;
      Cin_6_c29 <= Cin_6_c28;
      X_6_c29 <= X_6_c28;
      Y_6_c29 <= Y_6_c28;
      X_7_c29 <= X_7_c28;
      Y_7_c29 <= Y_7_c28;
      X_8_c29 <= X_8_c28;
      Y_8_c29 <= Y_8_c28;
      X_9_c29 <= X_9_c28;
      Y_9_c29 <= Y_9_c28;
      X_10_c29 <= X_10_c28;
      Y_10_c29 <= Y_10_c28;
      X_11_c29 <= X_11_c28;
      Y_11_c29 <= Y_11_c28;
      X_12_c29 <= X_12_c28;
      Y_12_c29 <= Y_12_c28;
    end
    if (ce_30) begin
      R_1_c30 <= R_1_c29;
      R_2_c30 <= R_2_c29;
      R_3_c30 <= R_3_c29;
      R_4_c30 <= R_4_c29;
      R_5_c30 <= R_5_c29;
      R_6_c30 <= R_6_c29;
      Cin_7_c30 <= Cin_7_c29;
      X_7_c30 <= X_7_c29;
      Y_7_c30 <= Y_7_c29;
      X_8_c30 <= X_8_c29;
      Y_8_c30 <= Y_8_c29;
      X_9_c30 <= X_9_c29;
      Y_9_c30 <= Y_9_c29;
      X_10_c30 <= X_10_c29;
      Y_10_c30 <= Y_10_c29;
      X_11_c30 <= X_11_c29;
      Y_11_c30 <= Y_11_c29;
      X_12_c30 <= X_12_c29;
      Y_12_c30 <= Y_12_c29;
    end
    if (ce_31) begin
      R_1_c31 <= R_1_c30;
      R_2_c31 <= R_2_c30;
      R_3_c31 <= R_3_c30;
      R_4_c31 <= R_4_c30;
      R_5_c31 <= R_5_c30;
      R_6_c31 <= R_6_c30;
      R_7_c31 <= R_7_c30;
      Cin_8_c31 <= Cin_8_c30;
      X_8_c31 <= X_8_c30;
      Y_8_c31 <= Y_8_c30;
      X_9_c31 <= X_9_c30;
      Y_9_c31 <= Y_9_c30;
      X_10_c31 <= X_10_c30;
      Y_10_c31 <= Y_10_c30;
      X_11_c31 <= X_11_c30;
      Y_11_c31 <= Y_11_c30;
      X_12_c31 <= X_12_c30;
      Y_12_c31 <= Y_12_c30;
    end
    if (ce_32) begin
      R_1_c32 <= R_1_c31;
      R_2_c32 <= R_2_c31;
      R_3_c32 <= R_3_c31;
      R_4_c32 <= R_4_c31;
      R_5_c32 <= R_5_c31;
      R_6_c32 <= R_6_c31;
      R_7_c32 <= R_7_c31;
      R_8_c32 <= R_8_c31;
      Cin_9_c32 <= Cin_9_c31;
      X_9_c32 <= X_9_c31;
      Y_9_c32 <= Y_9_c31;
      X_10_c32 <= X_10_c31;
      Y_10_c32 <= Y_10_c31;
      X_11_c32 <= X_11_c31;
      Y_11_c32 <= Y_11_c31;
      X_12_c32 <= X_12_c31;
      Y_12_c32 <= Y_12_c31;
    end
    if (ce_33) begin
      R_1_c33 <= R_1_c32;
      R_2_c33 <= R_2_c32;
      R_3_c33 <= R_3_c32;
      R_4_c33 <= R_4_c32;
      R_5_c33 <= R_5_c32;
      R_6_c33 <= R_6_c32;
      R_7_c33 <= R_7_c32;
      R_8_c33 <= R_8_c32;
      R_9_c33 <= R_9_c32;
      Cin_10_c33 <= Cin_10_c32;
      X_10_c33 <= X_10_c32;
      Y_10_c33 <= Y_10_c32;
      X_11_c33 <= X_11_c32;
      Y_11_c33 <= Y_11_c32;
      X_12_c33 <= X_12_c32;
      Y_12_c33 <= Y_12_c32;
    end
    if (ce_34) begin
      R_1_c34 <= R_1_c33;
      R_2_c34 <= R_2_c33;
      R_3_c34 <= R_3_c33;
      R_4_c34 <= R_4_c33;
      R_5_c34 <= R_5_c33;
      R_6_c34 <= R_6_c33;
      R_7_c34 <= R_7_c33;
      R_8_c34 <= R_8_c33;
      R_9_c34 <= R_9_c33;
      R_10_c34 <= R_10_c33;
      Cin_11_c34 <= Cin_11_c33;
      X_11_c34 <= X_11_c33;
      Y_11_c34 <= Y_11_c33;
      X_12_c34 <= X_12_c33;
      Y_12_c34 <= Y_12_c33;
    end
    if (ce_35) begin
      R_1_c35 <= R_1_c34;
      R_2_c35 <= R_2_c34;
      R_3_c35 <= R_3_c34;
      R_4_c35 <= R_4_c34;
      R_5_c35 <= R_5_c34;
      R_6_c35 <= R_6_c34;
      R_7_c35 <= R_7_c34;
      R_8_c35 <= R_8_c34;
      R_9_c35 <= R_9_c34;
      R_10_c35 <= R_10_c34;
      R_11_c35 <= R_11_c34;
      Cin_12_c35 <= Cin_12_c34;
      X_12_c35 <= X_12_c34;
      Y_12_c35 <= Y_12_c34;
    end
  end
endmodule

// X + Y, rounded to nearest even. Pipeline depth 36 cycles (FloPoCo's target:
// Kintex7 at 800 MHz). FloPoCo operator by Florent de Dinechin, Bogdan Pasca
// (2010-2017).
module FloatingPointAdder_32_2_798000 (
  input clk, input ce_1, input ce_2, input ce_3, input ce_4, input ce_5, input ce_6, input ce_7, input ce_8, input ce_9, input ce_10, input ce_11, input ce_12, input ce_13, input ce_14, input ce_15, input ce_16, input ce_17, input ce_18, input ce_19, input ce_20, input ce_21, input ce_22, input ce_23, input ce_24, input ce_25, input ce_26, input ce_27, input ce_28, input ce_29, input ce_30, input ce_31, input ce_32, input ce_33, input ce_34, input ce_35, input ce_36,
  input [33:0] X,
  input [33:0] Y,
  output [33:0] R
);
  wire [32:0] excExpFracX_c0;
  reg [32:0] excExpFracX_c1;
  wire [32:0] excExpFracY_c0;
  reg [32:0] excExpFracY_c1;
  wire swap_c1;
  wire [7:0] eXmeY_c1;
  wire [7:0] eYmeX_c1;
  wire [7:0] expDiff_c1;
  reg [7:0] expDiff_c2;
  wire [33:0] newX_c1;
  wire [33:0] newY_c1;
  reg [33:0] newY_c2;
  wire [7:0] expX_c1;
  reg [7:0] expX_c2;
  wire [1:0] excX_c1;
  wire [1:0] excY_c1;
  reg [1:0] excY_c2;
  wire signX_c1;
  reg signX_c2;
  wire signY_c1;
  reg signY_c2;
  wire EffSub_c2;
  reg EffSub_c3, EffSub_c4, EffSub_c5, EffSub_c6, EffSub_c7, EffSub_c8, EffSub_c9, EffSub_c10, EffSub_c11, EffSub_c12, EffSub_c13, EffSub_c14, EffSub_c15, EffSub_c16, EffSub_c17, EffSub_c18, EffSub_c19, EffSub_c20, EffSub_c21, EffSub_c22, EffSub_c23, EffSub_c24, EffSub_c25, EffSub_c26, EffSub_c27, EffSub_c28, EffSub_c29, EffSub_c30, EffSub_c31, EffSub_c32, EffSub_c33, EffSub_c34, EffSub_c35, EffSub_c36;
  wire [5:0] sXsYExnXY_c1;
  reg [5:0] sXsYExnXY_c2;
  wire [3:0] sdExnXY_c1;
  wire [23:0] fracY_c2;
  reg [1:0] excRt_c2, excRt_c3, excRt_c4, excRt_c5, excRt_c6, excRt_c7, excRt_c8, excRt_c9, excRt_c10, excRt_c11, excRt_c12, excRt_c13, excRt_c14, excRt_c15, excRt_c16, excRt_c17, excRt_c18, excRt_c19, excRt_c20, excRt_c21, excRt_c22, excRt_c23, excRt_c24, excRt_c25, excRt_c26, excRt_c27, excRt_c28, excRt_c29, excRt_c30, excRt_c31, excRt_c32, excRt_c33, excRt_c34, excRt_c35, excRt_c36;
  wire signR_c2;
  reg signR_c3, signR_c4, signR_c5, signR_c6, signR_c7, signR_c8, signR_c9, signR_c10, signR_c11, signR_c12, signR_c13, signR_c14, signR_c15, signR_c16, signR_c17, signR_c18, signR_c19, signR_c20, signR_c21, signR_c22, signR_c23;
  wire shiftedOut_c2;
  wire [4:0] shiftVal_c2;
  wire [25:0] shiftedFracY_c3;
  wire sticky_c8;
  reg sticky_c9, sticky_c10, sticky_c11, sticky_c12, sticky_c13, sticky_c14, sticky_c15, sticky_c16, sticky_c17;
  wire [26:0] fracYpad_c3;
  reg [26:0] fracYpad_c4;
  wire [26:0] EffSubVector_c2;
  reg [26:0] EffSubVector_c3, EffSubVector_c4;
  wire [26:0] fracYpadXorOp_c4;
  wire [26:0] fracXpad_c1;
  wire cInSigAdd_c8;
  wire [26:0] fracAddResult_c17;
  wire [27:0] fracSticky_c17;
  wire [4:0] nZerosNew_c22;
  reg [4:0] nZerosNew_c23;
  wire [27:0] shiftedFrac_c23;
  wire [8:0] extendedExpInc_c2;
  reg [8:0] extendedExpInc_c3, extendedExpInc_c4, extendedExpInc_c5, extendedExpInc_c6, extendedExpInc_c7, extendedExpInc_c8, extendedExpInc_c9, extendedExpInc_c10, extendedExpInc_c11, extendedExpInc_c12, extendedExpInc_c13, extendedExpInc_c14, extendedExpInc_c15, extendedExpInc_c16, extendedExpInc_c17, extendedExpInc_c18, extendedExpInc_c19, extendedExpInc_c20, extendedExpInc_c21, extendedExpInc_c22, extendedExpInc_c23;
  wire [9:0] updatedExp_c23;
  wire eqdiffsign_c22;
  reg eqdiffsign_c23, eqdiffsign_c24, eqdiffsign_c25, eqdiffsign_c26, eqdiffsign_c27, eqdiffsign_c28, eqdiffsign_c29, eqdiffsign_c30, eqdiffsign_c31, eqdiffsign_c32, eqdiffsign_c33, eqdiffsign_c34, eqdiffsign_c35, eqdiffsign_c36;
  wire [33:0] expFrac_c23;
  wire stk_c23;
  wire rnd_c23;
  wire lsb_c23;
  wire needToRound_c23;
  wire [33:0] RoundedExpFrac_c35;
  wire [1:0] upExc_c35;
  wire [22:0] fracR_c35;
  reg [22:0] fracR_c36;
  wire [7:0] expR_c35;
  reg [7:0] expR_c36;
  wire [3:0] exExpExc_c35;
  reg [3:0] exExpExc_c36;
  reg [1:0] excRt2_c36;
  wire [1:0] excR_c36;
  wire signR2_c23;
  reg signR2_c24, signR2_c25, signR2_c26, signR2_c27, signR2_c28, signR2_c29, signR2_c30, signR2_c31, signR2_c32, signR2_c33, signR2_c34, signR2_c35, signR2_c36;
  wire [33:0] computedR_c36;
  reg [33:0] X_c1;
  reg [33:0] Y_c1;
  assign excExpFracX_c0 = {X[33:32], X[30:0]};
  assign excExpFracY_c0 = {Y[33:32], Y[30:0]};
  assign swap_c1 = (excExpFracX_c1 < excExpFracY_c1) ? 1'b1 : 1'b0;
  // exponent difference
  assign eXmeY_c1 = (X_c1[30:23]) - (Y_c1[30:23]);
  assign eYmeX_c1 = (Y_c1[30:23]) - (X_c1[30:23]);
  assign expDiff_c1 = (swap_c1 == 1'b0) ? eXmeY_c1 : eYmeX_c1;
  // input swap so that |X|>|Y|
  assign newX_c1 = (swap_c1 == 1'b0) ? X_c1 : Y_c1;
  assign newY_c1 = (swap_c1 == 1'b0) ? Y_c1 : X_c1;
  // now we decompose the inputs into their sign, exponent, fraction
  assign expX_c1 = newX_c1[30:23];
  assign excX_c1 = newX_c1[33:32];
  assign excY_c1 = newY_c1[33:32];
  assign signX_c1 = newX_c1[31];
  assign signY_c1 = newY_c1[31];
  assign EffSub_c2 = signX_c2 ^ signY_c2;
  assign sXsYExnXY_c1 = {signX_c1, signY_c1, excX_c1, excY_c1};
  assign sdExnXY_c1 = {excX_c1, excY_c1};
  assign fracY_c2 = (excY_c2 == 2'b00) ? 24'b0 : ({1'b1, newY_c2[22:0]});
  // Exception management logic
  always @(*) begin
    case (sXsYExnXY_c2)
      6'b000000, 6'b010000, 6'b100000, 6'b110000: excRt_c2 = 2'b00;
      6'b000101, 6'b010101, 6'b100101, 6'b110101, 6'b000100, 6'b010100, 6'b100100, 6'b110100, 6'b000001, 6'b010001, 6'b100001, 6'b110001: excRt_c2 = 2'b01;
      6'b111010, 6'b001010, 6'b001000, 6'b011000, 6'b101000, 6'b111000, 6'b000010, 6'b010010, 6'b100010, 6'b110010, 6'b001001, 6'b011001, 6'b101001, 6'b111001, 6'b000110, 6'b010110, 6'b100110, 6'b110110: excRt_c2 = 2'b10;
      default: excRt_c2 = 2'b11;
    endcase
  end
  assign signR_c2 = ((sXsYExnXY_c2 == 6'b100000) || (sXsYExnXY_c2 == 6'b010000)) ? 1'b0 : signX_c2;
  assign shiftedOut_c2 = (expDiff_c2 > 8'd25) ? 1'b1 : 1'b0;
  assign shiftVal_c2 = (shiftedOut_c2 == 1'b0) ? expDiff_c2[4:0] : 5'd26;
  RightShifterSticky24_by_max_26_Freq800_uid4 RightShifterComponent (
    .clk(clk), .ce_3(ce_3), .ce_4(ce_4), .ce_5(ce_5), .ce_6(ce_6), .ce_7(ce_7), .ce_8(ce_8),
    .S(shiftVal_c2),
    .X(fracY_c2),
    .R(shiftedFracY_c3),
    .Sticky(sticky_c8)
  );
  assign fracYpad_c3 = {1'b0, shiftedFracY_c3};
  assign EffSubVector_c2 = {27{EffSub_c2}};
  assign fracYpadXorOp_c4 = fracYpad_c4 ^ EffSubVector_c4;
  assign fracXpad_c1 = {2'b01, (newX_c1[22:0]), 2'b00};
  assign cInSigAdd_c8 = EffSub_c8 & ~sticky_c8;  // if we subtract and the sticky was one, some of the negated sticky bits would have absorbed this carry
  IntAdder_27_Freq800_uid6 fracAdder (
    .clk(clk), .ce_2(ce_2), .ce_3(ce_3), .ce_4(ce_4), .ce_5(ce_5), .ce_6(ce_6), .ce_7(ce_7), .ce_8(ce_8), .ce_9(ce_9), .ce_10(ce_10), .ce_11(ce_11), .ce_12(ce_12), .ce_13(ce_13), .ce_14(ce_14), .ce_15(ce_15), .ce_16(ce_16), .ce_17(ce_17),
    .Cin(cInSigAdd_c8),
    .X(fracXpad_c1),
    .Y(fracYpadXorOp_c4),
    .R(fracAddResult_c17)
  );
  assign fracSticky_c17 = {fracAddResult_c17, sticky_c17};
  Normalizer_Z_28_28_28_Freq800_uid8 LZCAndShifter (
    .clk(clk), .ce_18(ce_18), .ce_19(ce_19), .ce_20(ce_20), .ce_21(ce_21), .ce_22(ce_22), .ce_23(ce_23),
    .X(fracSticky_c17),
    .Count(nZerosNew_c22),
    .R(shiftedFrac_c23)
  );
  assign extendedExpInc_c2 = ({1'b0, expX_c2}) + {8'b0, 1'b1};
  assign updatedExp_c23 = ({1'b0, extendedExpInc_c23}) - ({5'b00000, nZerosNew_c23});
  assign eqdiffsign_c22 = (nZerosNew_c22 == 5'b11111) ? 1'b1 : 1'b0;
  assign expFrac_c23 = {updatedExp_c23, shiftedFrac_c23[26:3]};
  assign stk_c23 = (shiftedFrac_c23[2] | shiftedFrac_c23[1]) | shiftedFrac_c23[0];
  assign rnd_c23 = shiftedFrac_c23[3];
  assign lsb_c23 = shiftedFrac_c23[4];
  assign needToRound_c23 = (((rnd_c23 == 1'b1) && (stk_c23 == 1'b1)) || ((rnd_c23 == 1'b1) && (stk_c23 == 1'b0) && (lsb_c23 == 1'b1))) ? 1'b1 : 1'b0;
  IntAdder_34_Freq800_uid11 roundingAdder (
    .clk(clk), .ce_1(ce_1), .ce_2(ce_2), .ce_3(ce_3), .ce_4(ce_4), .ce_5(ce_5), .ce_6(ce_6), .ce_7(ce_7), .ce_8(ce_8), .ce_9(ce_9), .ce_10(ce_10), .ce_11(ce_11), .ce_12(ce_12), .ce_13(ce_13), .ce_14(ce_14), .ce_15(ce_15), .ce_16(ce_16), .ce_17(ce_17), .ce_18(ce_18), .ce_19(ce_19), .ce_20(ce_20), .ce_21(ce_21), .ce_22(ce_22), .ce_23(ce_23), .ce_24(ce_24), .ce_25(ce_25), .ce_26(ce_26), .ce_27(ce_27), .ce_28(ce_28), .ce_29(ce_29), .ce_30(ce_30), .ce_31(ce_31), .ce_32(ce_32), .ce_33(ce_33), .ce_34(ce_34), .ce_35(ce_35),
    .Cin(needToRound_c23),
    .X(expFrac_c23),
    .Y(34'b0),
    .R(RoundedExpFrac_c35)
  );
  // possible update to exception bits
  assign upExc_c35 = RoundedExpFrac_c35[33:32];
  assign fracR_c35 = RoundedExpFrac_c35[23:1];
  assign expR_c35 = RoundedExpFrac_c35[31:24];
  assign exExpExc_c35 = {upExc_c35, excRt_c35};
  always @(*) begin
    case (exExpExc_c36)
      4'b0000, 4'b0100, 4'b1000, 4'b1100, 4'b1001, 4'b1101: excRt2_c36 = 2'b00;
      4'b0001: excRt2_c36 = 2'b01;
      4'b0010, 4'b0110, 4'b1010, 4'b1110, 4'b0101: excRt2_c36 = 2'b10;
      default: excRt2_c36 = 2'b11;
    endcase
  end
  assign excR_c36 = ((eqdiffsign_c36 == 1'b1) && (EffSub_c36 == 1'b1) && !(excRt_c36 == 2'b11)) ? 2'b00 : excRt2_c36;
  assign signR2_c23 = ((eqdiffsign_c23 == 1'b1) && (EffSub_c23 == 1'b1)) ? 1'b0 : signR_c23;
  assign computedR_c36 = {excR_c36, signR2_c36, expR_c36, fracR_c36};
  assign R = computedR_c36;

  always @(posedge clk) begin
    if (ce_1) begin
      excExpFracX_c1 <= excExpFracX_c0;
      excExpFracY_c1 <= excExpFracY_c0;
      X_c1 <= X;
      Y_c1 <= Y;
    end
    if (ce_2) begin
      expDiff_c2 <= expDiff_c1;
      newY_c2 <= newY_c1;
      expX_c2 <= expX_c1;
      excY_c2 <= excY_c1;
      signX_c2 <= signX_c1;
      signY_c2 <= signY_c1;
      sXsYExnXY_c2 <= sXsYExnXY_c1;
    end
    if (ce_3) begin
      EffSub_c3 <= EffSub_c2;
      excRt_c3 <= excRt_c2;
      signR_c3 <= signR_c2;
      EffSubVector_c3 <= EffSubVector_c2;
      extendedExpInc_c3 <= extendedExpInc_c2;
    end
    if (ce_4) begin
      EffSub_c4 <= EffSub_c3;
      excRt_c4 <= excRt_c3;
      signR_c4 <= signR_c3;
      fracYpad_c4 <= fracYpad_c3;
      EffSubVector_c4 <= EffSubVector_c3;
      extendedExpInc_c4 <= extendedExpInc_c3;
    end
    if (ce_5) begin
      EffSub_c5 <= EffSub_c4;
      excRt_c5 <= excRt_c4;
      signR_c5 <= signR_c4;
      extendedExpInc_c5 <= extendedExpInc_c4;
    end
    if (ce_6) begin
      EffSub_c6 <= EffSub_c5;
      excRt_c6 <= excRt_c5;
      signR_c6 <= signR_c5;
      extendedExpInc_c6 <= extendedExpInc_c5;
    end
    if (ce_7) begin
      EffSub_c7 <= EffSub_c6;
      excRt_c7 <= excRt_c6;
      signR_c7 <= signR_c6;
      extendedExpInc_c7 <= extendedExpInc_c6;
    end
    if (ce_8) begin
      EffSub_c8 <= EffSub_c7;
      excRt_c8 <= excRt_c7;
      signR_c8 <= signR_c7;
      extendedExpInc_c8 <= extendedExpInc_c7;
    end
    if (ce_9) begin
      EffSub_c9 <= EffSub_c8;
      excRt_c9 <= excRt_c8;
      signR_c9 <= signR_c8;
      sticky_c9 <= sticky_c8;
      extendedExpInc_c9 <= extendedExpInc_c8;
    end
    if (ce_10) begin
      EffSub_c10 <= EffSub_c9;
      excRt_c10 <= excRt_c9;
      signR_c10 <= signR_c9;
      sticky_c10 <= sticky_c9;
      extendedExpInc_c10 <= extendedExpInc_c9;
    end
    if (ce_11) begin
      EffSub_c11 <= EffSub_c10;
      excRt_c11 <= excRt_c10;
      signR_c11 <= signR_c10;
      sticky_c11 <= sticky_c10;
      extendedExpInc_c11 <= extendedExpInc_c10;
    end
    if (ce_12) begin
      EffSub_c12 <= EffSub_c11;
      excRt_c12 <= excRt_c11;
      signR_c12 <= signR_c11;
      sticky_c12 <= sticky_c11;
      extendedExpInc_c12 <= extendedExpInc_c11;
    end
    if (ce_13) begin
      EffSub_c13 <= EffSub_c12;
      excRt_c13 <= excRt_c12;
      signR_c13 <= signR_c12;
      sticky_c13 <= sticky_c12;
      extendedExpInc_c13 <= extendedExpInc_c12;
    end
    if (ce_14) begin
      EffSub_c14 <= EffSub_c13;
      excRt_c14 <= excRt_c13;
      signR_c14 <= signR_c13;
      sticky_c14 <= sticky_c13;
      extendedExpInc_c14 <= extendedExpInc_c13;
    end
    if (ce_15) begin
      EffSub_c15 <= EffSub_c14;
      excRt_c15 <= excRt_c14;
      signR_c15 <= signR_c14;
      sticky_c15 <= sticky_c14;
      extendedExpInc_c15 <= extendedExpInc_c14;
    end
    if (ce_16) begin
      EffSub_c16 <= EffSub_c15;
      excRt_c16 <= excRt_c15;
      signR_c16 <= signR_c15;
      sticky_c16 <= sticky_c15;
      extendedExpInc_c16 <= extendedExpInc_c15;
    end
    if (ce_17) begin
      EffSub_c17 <= EffSub_c16;
      excRt_c17 <= excRt_c16;
      signR_c17 <= signR_c16;
      sticky_c17 <= sticky_c16;
      extendedExpInc_c17 <= extendedExpInc_c16;
    end
    if (ce_18) begin
      EffSub_c18 <= EffSub_c17;
      excRt_c18 <= excRt_c17;
      signR_c18 <= signR_c17;
      extendedExpInc_c18 <= extendedExpInc_c17;
    end
    if (ce_19) begin
      EffSub_c19 <= EffSub_c18;
      excRt_c19 <= excRt_c18;
      signR_c19 <= signR_c18;
      extendedExpInc_c19 <= extendedExpInc_c18;
    end
    if (ce_20) begin
      EffSub_c20 <= EffSub_c19;
      excRt_c20 <= excRt_c19;
      signR_c20 <= signR_c19;
      extendedExpInc_c20 <= extendedExpInc_c19;
    end
    if (ce_21) begin
      EffSub_c21 <= EffSub_c20;
      excRt_c21 <= excRt_c20;
      signR_c21 <= signR_c20;
      extendedExpInc_c21 <= extendedExpInc_c20;
    end
    if (ce_22) begin
      EffSub_c22 <= EffSub_c21;
      excRt_c22 <= excRt_c21;
      signR_c22 <= signR_c21;
      extendedExpInc_c22 <= extendedExpInc_c21;
    end
    if (ce_23) begin
      EffSub_c23 <= EffSub_c22;
      excRt_c23 <= excRt_c22;
      signR_c23 <= signR_c22;
      nZerosNew_c23 <= nZerosNew_c22;
      extendedExpInc_c23 <= extendedExpInc_c22;
      eqdiffsign_c23 <= eqdiffsign_c22;
    end
    if (ce_24) begin
      EffSub_c24 <= EffSub_c23;
      excRt_c24 <= excRt_c23;
      eqdiffsign_c24 <= eqdiffsign_c23;
      signR2_c24 <= signR2_c23;
    end
    if (ce_25) begin
      EffSub_c25 <= EffSub_c24;
      excRt_c25 <= excRt_c24;
      eqdiffsign_c25 <= eqdiffsign_c24;
      signR2_c25 <= signR2_c24;
    end
    if (ce_26) begin
      EffSub_c26 <= EffSub_c25;
      excRt_c26 <= excRt_c25;
      eqdiffsign_c26 <= eqdiffsign_c25;
      signR2_c26 <= signR2_c25;
    end
    if (ce_27) begin
      EffSub_c27 <= EffSub_c26;
      excRt_c27 <= excRt_c26;
      eqdiffsign_c27 <= eqdiffsign_c26;
      signR2_c27 <= signR2_c26;
    end
    if (ce_28) begin
      EffSub_c28 <= EffSub_c27;
      excRt_c28 <= excRt_c27;
      eqdiffsign_c28 <= eqdiffsign_c27;
      signR2_c28 <= signR2_c27;
    end
    if (ce_29) begin
      EffSub_c29 <= EffSub_c28;
      excRt_c29 <= excRt_c28;
      eqdiffsign_c29 <= eqdiffsign_c28;
      signR2_c29 <= signR2_c28;
    end
    if (ce_30) begin
      EffSub_c30 <= EffSub_c29;
      excRt_c30 <= excRt_c29;
      eqdiffsign_c30 <= eqdiffsign_c29;
      signR2_c30 <= signR2_c29;
    end
    if (ce_31) begin
      EffSub_c31 <= EffSub_c30;
      excRt_c31 <= excRt_c30;
      eqdiffsign_c31 <= eqdiffsign_c30;
      signR2_c31 <= signR2_c30;
    end
    if (ce_32) begin
      EffSub_c32 <= EffSub_c31;
      excRt_c32 <= excRt_c31;
      eqdiffsign_c32 <= eqdiffsign_c31;
      signR2_c32 <= signR2_c31;
    end
    if (ce_33) begin
      EffSub_c33 <= EffSub_c32;
      excRt_c33 <= excRt_c32;
      eqdiffsign_c33 <= eqdiffsign_c32;
      signR2_c33 <= signR2_c32;
    end
    if (ce_34) begin
      EffSub_c34 <= EffSub_c33;
      excRt_c34 <= excRt_c33;
      eqdiffsign_c34 <= eqdiffsign_c33;
      signR2_c34 <= signR2_c33;
    end
    if (ce_35) begin
      EffSub_c35 <= EffSub_c34;
      excRt_c35 <= excRt_c34;
      eqdiffsign_c35 <= eqdiffsign_c34;
      signR2_c35 <= signR2_c34;
    end
    if (ce_36) begin
      EffSub_c36 <= EffSub_c35;
      excRt_c36 <= excRt_c35;
      eqdiffsign_c36 <= eqdiffsign_c35;
      fracR_c36 <= fracR_c35;
      expR_c36 <= expR_c35;
      exExpExc_c36 <= exExpExc_c35;
      signR2_c36 <= signR2_c35;
    end
  end
endmodule
