`timescale 1ns/1ps
// FloPoCo's double-precision adder of the VHDL route, 12 stages
// (FloatingPointAdder_64_2_705000 and the entities it instantiates,
// data/vhdl/support/flopoco_ip_cores.vhd, as GHDL binds them), translated
// from the VHDL source to Verilog entity for entity and signal for signal: a
// signal name's _cN is its pipeline stage, a register of stage N takes its
// _c(N-1) value under ce_N, and no register is reset (as in the VHDL).
// Operands and result are FloPoCo's format: two exception bits, sign,
// exponent, fraction.

// X shifted right by S (at most 55 places), with the sticky bit (the OR) of
// what is shifted out. Pipeline depth 4 cycles (FloPoCo's target: Kintex7 at
// 500 MHz). FloPoCo operator by Bogdan Pasca (2008-2011), Florent de Dinechin
// (2008-2019).
module RightShifterSticky53_by_max_55_Freq500_uid4 (
  input clk, input ce_2, input ce_3, input ce_4, input ce_5,
  input [52:0] X,
  input [5:0] S,
  output [54:0] R,
  output Sticky
);
  wire [5:0] ps_c1;
  reg [5:0] ps_c2, ps_c3, ps_c4, ps_c5;
  wire [54:0] Xpadded_c1;
  wire [54:0] level6_c1;
  reg [54:0] level6_c2;
  wire stk5_c2;
  reg stk5_c3;
  wire [54:0] level5_c1;
  reg [54:0] level5_c2, level5_c3;
  wire stk4_c3;
  wire [54:0] level4_c2;
  reg [54:0] level4_c3;
  wire stk3_c3;
  reg stk3_c4;
  wire [54:0] level3_c2;
  reg [54:0] level3_c3, level3_c4;
  wire stk2_c4;
  wire [54:0] level2_c2;
  reg [54:0] level2_c3, level2_c4;
  wire stk1_c4;
  reg stk1_c5;
  wire [54:0] level1_c2;
  reg [54:0] level1_c3, level1_c4, level1_c5;
  wire stk0_c5;
  wire [54:0] level0_c2;
  assign ps_c1 = S;
  assign Xpadded_c1 = {X, 2'b0};
  assign level6_c1 = Xpadded_c1;
  assign stk5_c2 = ((level6_c2[31:0] != 32'b0) && (ps_c2[5] == 1'b1)) ? 1'b1 : 1'b0;
  assign level5_c1 = (ps_c1[5] == 1'b0) ? level6_c1 : {32'b0, level6_c1[54:32]};
  assign stk4_c3 = (((level5_c3[15:0] != 16'b0) && (ps_c3[4] == 1'b1)) || (stk5_c3 == 1'b1)) ? 1'b1 : 1'b0;
  assign level4_c2 = (ps_c2[4] == 1'b0) ? level5_c2 : {16'b0, level5_c2[54:16]};
  assign stk3_c3 = (((level4_c3[7:0] != 8'b00000000) && (ps_c3[3] == 1'b1)) || (stk4_c3 == 1'b1)) ? 1'b1 : 1'b0;
  assign level3_c2 = (ps_c2[3] == 1'b0) ? level4_c2 : {8'b0, level4_c2[54:8]};
  assign stk2_c4 = (((level3_c4[3:0] != 4'b0000) && (ps_c4[2] == 1'b1)) || (stk3_c4 == 1'b1)) ? 1'b1 : 1'b0;
  assign level2_c2 = (ps_c2[2] == 1'b0) ? level3_c2 : {4'b0, level3_c2[54:4]};
  assign stk1_c4 = (((level2_c4[1:0] != 2'b00) && (ps_c4[1] == 1'b1)) || (stk2_c4 == 1'b1)) ? 1'b1 : 1'b0;
  assign level1_c2 = (ps_c2[1] == 1'b0) ? level2_c2 : {2'b0, level2_c2[54:2]};
  assign stk0_c5 = (((level1_c5[0] != 1'b0) && (ps_c5[0] == 1'b1)) || (stk1_c5 == 1'b1)) ? 1'b1 : 1'b0;
  assign level0_c2 = (ps_c2[0] == 1'b0) ? level1_c2 : {1'b0, level1_c2[54:1]};
  assign R = level0_c2;
  assign Sticky = stk0_c5;

  always @(posedge clk) begin
    if (ce_2) begin
      ps_c2 <= ps_c1;
      level6_c2 <= level6_c1;
      level5_c2 <= level5_c1;
    end
    if (ce_3) begin
      ps_c3 <= ps_c2;
      stk5_c3 <= stk5_c2;
      level5_c3 <= level5_c2;
      level4_c3 <= level4_c2;
      level3_c3 <= level3_c2;
      level2_c3 <= level2_c2;
      level1_c3 <= level1_c2;
    end
    if (ce_4) begin
      ps_c4 <= ps_c3;
      stk3_c4 <= stk3_c3;
      level3_c4 <= level3_c3;
      level2_c4 <= level2_c3;
      level1_c4 <= level1_c3;
    end
    if (ce_5) begin
      ps_c5 <= ps_c4;
      stk1_c5 <= stk1_c4;
      level1_c5 <= level1_c4;
    end
  end
endmodule

// X + Y + Cin on 56 bits, pipelined as the VHDL: in chunks, each chunk summed
// at its stage with the carry of the one below. Pipeline depth 5 cycles
// (FloPoCo's target: Kintex7 at 500 MHz). FloPoCo operator by Bogdan Pasca,
// Florent de Dinechin (2008-2016).
module IntAdder_56_Freq500_uid6 (
  input clk, input ce_2, input ce_3, input ce_4, input ce_5, input ce_6,
  input [55:0] X,
  input [55:0] Y,
  input Cin,
  output [55:0] R
);
  wire Cin_1_c5;
  reg Cin_1_c6;
  wire [56:0] X_1_c1;
  reg [56:0] X_1_c2, X_1_c3, X_1_c4, X_1_c5, X_1_c6;
  wire [56:0] Y_1_c2;
  reg [56:0] Y_1_c3, Y_1_c4, Y_1_c5, Y_1_c6;
  wire [56:0] S_1_c6;
  wire [55:0] R_1_c6;
  assign Cin_1_c5 = Cin;
  assign X_1_c1 = {1'b0, X};
  assign Y_1_c2 = {1'b0, Y};
  assign S_1_c6 = X_1_c6 + Y_1_c6 + {56'b0, Cin_1_c6};
  assign R_1_c6 = S_1_c6[55:0];
  assign R = R_1_c6;

  always @(posedge clk) begin
    if (ce_2) begin
      X_1_c2 <= X_1_c1;
    end
    if (ce_3) begin
      X_1_c3 <= X_1_c2;
      Y_1_c3 <= Y_1_c2;
    end
    if (ce_4) begin
      X_1_c4 <= X_1_c3;
      Y_1_c4 <= Y_1_c3;
    end
    if (ce_5) begin
      X_1_c5 <= X_1_c4;
      Y_1_c5 <= Y_1_c4;
    end
    if (ce_6) begin
      Cin_1_c6 <= Cin_1_c5;
      X_1_c6 <= X_1_c5;
      Y_1_c6 <= Y_1_c5;
    end
  end
endmodule

// The count of leading zeros of X, and X shifted left by it. Pipeline depth 4
// cycles (FloPoCo's target: Kintex7 at 500 MHz). FloPoCo operator by Florent
// de Dinechin, (2007-2020).
module Normalizer_Z_57_57_57_Freq500_uid8 (
  input clk, input ce_7, input ce_8, input ce_9, input ce_10,
  input [56:0] X,
  output [5:0] Count,
  output [56:0] R
);
  wire [56:0] level6_c6;
  reg [56:0] level6_c7;
  wire count5_c7;
  reg count5_c8, count5_c9, count5_c10;
  wire [56:0] level5_c7;
  reg [56:0] level5_c8;
  wire count4_c7;
  reg count4_c8, count4_c9, count4_c10;
  wire [56:0] level4_c8;
  wire count3_c8;
  reg count3_c9, count3_c10;
  wire [56:0] level3_c8;
  reg [56:0] level3_c9;
  wire count2_c8;
  reg count2_c9, count2_c10;
  wire [56:0] level2_c9;
  wire count1_c9;
  reg count1_c10;
  wire [56:0] level1_c9;
  reg [56:0] level1_c10;
  wire count0_c10;
  wire [56:0] level0_c10;
  wire [5:0] sCount_c10;
  assign level6_c6 = X;
  assign count5_c7 = (level6_c7[56:25] == 32'b0) ? 1'b1 : 1'b0;
  assign level5_c7 = (count5_c7 == 1'b0) ? level6_c7 : {level6_c7[24:0], 32'b0};
  assign count4_c7 = (level5_c7[56:41] == 16'b0) ? 1'b1 : 1'b0;
  assign level4_c8 = (count4_c8 == 1'b0) ? level5_c8 : {level5_c8[40:0], 16'b0};
  assign count3_c8 = (level4_c8[56:49] == 8'b0) ? 1'b1 : 1'b0;
  assign level3_c8 = (count3_c8 == 1'b0) ? level4_c8 : {level4_c8[48:0], 8'b0};
  assign count2_c8 = (level3_c8[56:53] == 4'b0) ? 1'b1 : 1'b0;
  assign level2_c9 = (count2_c9 == 1'b0) ? level3_c9 : {level3_c9[52:0], 4'b0};
  assign count1_c9 = (level2_c9[56:55] == 2'b0) ? 1'b1 : 1'b0;
  assign level1_c9 = (count1_c9 == 1'b0) ? level2_c9 : {level2_c9[54:0], 2'b0};
  assign count0_c10 = (level1_c10[56] == 1'b0) ? 1'b1 : 1'b0;
  assign level0_c10 = (count0_c10 == 1'b0) ? level1_c10 : {level1_c10[55:0], 1'b0};
  assign R = level0_c10;
  assign sCount_c10 = {count5_c10, count4_c10, count3_c10, count2_c10, count1_c10, count0_c10};
  assign Count = sCount_c10;

  always @(posedge clk) begin
    if (ce_7) begin
      level6_c7 <= level6_c6;
    end
    if (ce_8) begin
      count5_c8 <= count5_c7;
      level5_c8 <= level5_c7;
      count4_c8 <= count4_c7;
    end
    if (ce_9) begin
      count5_c9 <= count5_c8;
      count4_c9 <= count4_c8;
      count3_c9 <= count3_c8;
      level3_c9 <= level3_c8;
      count2_c9 <= count2_c8;
    end
    if (ce_10) begin
      count5_c10 <= count5_c9;
      count4_c10 <= count4_c9;
      count3_c10 <= count3_c9;
      count2_c10 <= count2_c9;
      count1_c10 <= count1_c9;
      level1_c10 <= level1_c9;
    end
  end
endmodule

// X + Y + Cin on 66 bits, pipelined as the VHDL: in chunks, each chunk summed
// at its stage with the carry of the one below. Pipeline depth 11 cycles
// (FloPoCo's target: Kintex7 at 500 MHz). FloPoCo operator by Bogdan Pasca,
// Florent de Dinechin (2008-2016).
module IntAdder_66_Freq500_uid11 (
  input clk, input ce_1, input ce_2, input ce_3, input ce_4, input ce_5, input ce_6, input ce_7, input ce_8, input ce_9, input ce_10, input ce_11,
  input [65:0] X,
  input [65:0] Y,
  input Cin,
  output [65:0] R
);
  wire Cin_1_c10;
  reg Cin_1_c11;
  wire [66:0] X_1_c10;
  reg [66:0] X_1_c11;
  wire [66:0] Y_1_c0;
  reg [66:0] Y_1_c1, Y_1_c2, Y_1_c3, Y_1_c4, Y_1_c5, Y_1_c6, Y_1_c7, Y_1_c8, Y_1_c9, Y_1_c10, Y_1_c11;
  wire [66:0] S_1_c11;
  wire [65:0] R_1_c11;
  assign Cin_1_c10 = Cin;
  assign X_1_c10 = {1'b0, X};
  assign Y_1_c0 = {1'b0, Y};
  assign S_1_c11 = X_1_c11 + Y_1_c11 + {66'b0, Cin_1_c11};
  assign R_1_c11 = S_1_c11[65:0];
  assign R = R_1_c11;

  always @(posedge clk) begin
    if (ce_1) begin
      Y_1_c1 <= Y_1_c0;
    end
    if (ce_2) begin
      Y_1_c2 <= Y_1_c1;
    end
    if (ce_3) begin
      Y_1_c3 <= Y_1_c2;
    end
    if (ce_4) begin
      Y_1_c4 <= Y_1_c3;
    end
    if (ce_5) begin
      Y_1_c5 <= Y_1_c4;
    end
    if (ce_6) begin
      Y_1_c6 <= Y_1_c5;
    end
    if (ce_7) begin
      Y_1_c7 <= Y_1_c6;
    end
    if (ce_8) begin
      Y_1_c8 <= Y_1_c7;
    end
    if (ce_9) begin
      Y_1_c9 <= Y_1_c8;
    end
    if (ce_10) begin
      Y_1_c10 <= Y_1_c9;
    end
    if (ce_11) begin
      Cin_1_c11 <= Cin_1_c10;
      X_1_c11 <= X_1_c10;
      Y_1_c11 <= Y_1_c10;
    end
  end
endmodule

// X + Y, rounded to nearest even. Pipeline depth 12 cycles (FloPoCo's target:
// Kintex7 at 500 MHz). FloPoCo operator by Florent de Dinechin, Bogdan Pasca
// (2010-2017).
module FloatingPointAdder_64_2_705000 (
  input clk, input ce_1, input ce_2, input ce_3, input ce_4, input ce_5, input ce_6, input ce_7, input ce_8, input ce_9, input ce_10, input ce_11, input ce_12,
  input [65:0] X,
  input [65:0] Y,
  output [65:0] R
);
  wire [64:0] excExpFracX_c0;
  wire [64:0] excExpFracY_c0;
  wire swap_c0;
  reg swap_c1;
  wire [10:0] eXmeY_c0;
  reg [10:0] eXmeY_c1;
  wire [10:0] eYmeX_c0;
  reg [10:0] eYmeX_c1;
  wire [10:0] expDiff_c1;
  wire [65:0] newX_c1;
  wire [65:0] newY_c1;
  wire [10:0] expX_c1;
  wire [1:0] excX_c1;
  wire [1:0] excY_c1;
  wire signX_c1;
  wire signY_c1;
  wire EffSub_c1;
  reg EffSub_c2, EffSub_c3, EffSub_c4, EffSub_c5, EffSub_c6, EffSub_c7, EffSub_c8, EffSub_c9, EffSub_c10, EffSub_c11, EffSub_c12;
  wire [5:0] sXsYExnXY_c1;
  wire [3:0] sdExnXY_c1;
  wire [52:0] fracY_c1;
  reg [1:0] excRt_c1, excRt_c2, excRt_c3, excRt_c4, excRt_c5, excRt_c6, excRt_c7, excRt_c8, excRt_c9, excRt_c10, excRt_c11, excRt_c12;
  wire signR_c1;
  reg signR_c2, signR_c3, signR_c4, signR_c5, signR_c6, signR_c7, signR_c8, signR_c9, signR_c10;
  wire shiftedOut_c1;
  wire [5:0] shiftVal_c1;
  wire [54:0] shiftedFracY_c2;
  wire sticky_c5;
  reg sticky_c6;
  wire [55:0] fracYpad_c2;
  wire [55:0] EffSubVector_c1;
  reg [55:0] EffSubVector_c2;
  wire [55:0] fracYpadXorOp_c2;
  wire [55:0] fracXpad_c1;
  wire cInSigAdd_c5;
  wire [55:0] fracAddResult_c6;
  wire [56:0] fracSticky_c6;
  wire [5:0] nZerosNew_c10;
  wire [56:0] shiftedFrac_c10;
  wire [11:0] extendedExpInc_c1;
  reg [11:0] extendedExpInc_c2, extendedExpInc_c3, extendedExpInc_c4, extendedExpInc_c5, extendedExpInc_c6, extendedExpInc_c7, extendedExpInc_c8, extendedExpInc_c9, extendedExpInc_c10;
  wire [12:0] updatedExp_c10;
  wire eqdiffsign_c10;
  reg eqdiffsign_c11, eqdiffsign_c12;
  wire [65:0] expFrac_c10;
  wire stk_c10;
  wire rnd_c10;
  wire lsb_c10;
  wire needToRound_c10;
  wire [65:0] RoundedExpFrac_c11;
  wire [1:0] upExc_c11;
  wire [51:0] fracR_c11;
  reg [51:0] fracR_c12;
  wire [10:0] expR_c11;
  reg [10:0] expR_c12;
  wire [3:0] exExpExc_c11;
  reg [3:0] exExpExc_c12;
  reg [1:0] excRt2_c12;
  wire [1:0] excR_c12;
  wire signR2_c10;
  reg signR2_c11, signR2_c12;
  wire [65:0] computedR_c12;
  reg [65:0] X_c1;
  reg [65:0] Y_c1;
  assign excExpFracX_c0 = {X[65:64], X[62:0]};
  assign excExpFracY_c0 = {Y[65:64], Y[62:0]};
  assign swap_c0 = (excExpFracX_c0 < excExpFracY_c0) ? 1'b1 : 1'b0;
  // exponent difference
  assign eXmeY_c0 = (X[62:52]) - (Y[62:52]);
  assign eYmeX_c0 = (Y[62:52]) - (X[62:52]);
  assign expDiff_c1 = (swap_c1 == 1'b0) ? eXmeY_c1 : eYmeX_c1;
  // input swap so that |X|>|Y|
  assign newX_c1 = (swap_c1 == 1'b0) ? X_c1 : Y_c1;
  assign newY_c1 = (swap_c1 == 1'b0) ? Y_c1 : X_c1;
  // now we decompose the inputs into their sign, exponent, fraction
  assign expX_c1 = newX_c1[62:52];
  assign excX_c1 = newX_c1[65:64];
  assign excY_c1 = newY_c1[65:64];
  assign signX_c1 = newX_c1[63];
  assign signY_c1 = newY_c1[63];
  assign EffSub_c1 = signX_c1 ^ signY_c1;
  assign sXsYExnXY_c1 = {signX_c1, signY_c1, excX_c1, excY_c1};
  assign sdExnXY_c1 = {excX_c1, excY_c1};
  assign fracY_c1 = (excY_c1 == 2'b00) ? 53'b0 : ({1'b1, newY_c1[51:0]});
  // Exception management logic
  always @(*) begin
    case (sXsYExnXY_c1)
      6'b000000, 6'b010000, 6'b100000, 6'b110000: excRt_c1 = 2'b00;
      6'b000101, 6'b010101, 6'b100101, 6'b110101, 6'b000100, 6'b010100, 6'b100100, 6'b110100, 6'b000001, 6'b010001, 6'b100001, 6'b110001: excRt_c1 = 2'b01;
      6'b111010, 6'b001010, 6'b001000, 6'b011000, 6'b101000, 6'b111000, 6'b000010, 6'b010010, 6'b100010, 6'b110010, 6'b001001, 6'b011001, 6'b101001, 6'b111001, 6'b000110, 6'b010110, 6'b100110, 6'b110110: excRt_c1 = 2'b10;
      default: excRt_c1 = 2'b11;
    endcase
  end
  assign signR_c1 = ((sXsYExnXY_c1 == 6'b100000) || (sXsYExnXY_c1 == 6'b010000)) ? 1'b0 : signX_c1;
  assign shiftedOut_c1 = (expDiff_c1 > 11'd54) ? 1'b1 : 1'b0;
  assign shiftVal_c1 = (shiftedOut_c1 == 1'b0) ? expDiff_c1[5:0] : 6'd55;
  RightShifterSticky53_by_max_55_Freq500_uid4 RightShifterComponent (
    .clk(clk), .ce_2(ce_2), .ce_3(ce_3), .ce_4(ce_4), .ce_5(ce_5),
    .S(shiftVal_c1),
    .X(fracY_c1),
    .R(shiftedFracY_c2),
    .Sticky(sticky_c5)
  );
  assign fracYpad_c2 = {1'b0, shiftedFracY_c2};
  assign EffSubVector_c1 = {56{EffSub_c1}};
  assign fracYpadXorOp_c2 = fracYpad_c2 ^ EffSubVector_c2;
  assign fracXpad_c1 = {2'b01, (newX_c1[51:0]), 2'b00};
  assign cInSigAdd_c5 = EffSub_c5 & ~sticky_c5;  // if we subtract and the sticky was one, some of the negated sticky bits would have absorbed this carry
  IntAdder_56_Freq500_uid6 fracAdder (
    .clk(clk), .ce_2(ce_2), .ce_3(ce_3), .ce_4(ce_4), .ce_5(ce_5), .ce_6(ce_6),
    .Cin(cInSigAdd_c5),
    .X(fracXpad_c1),
    .Y(fracYpadXorOp_c2),
    .R(fracAddResult_c6)
  );
  assign fracSticky_c6 = {fracAddResult_c6, sticky_c6};
  Normalizer_Z_57_57_57_Freq500_uid8 LZCAndShifter (
    .clk(clk), .ce_7(ce_7), .ce_8(ce_8), .ce_9(ce_9), .ce_10(ce_10),
    .X(fracSticky_c6),
    .Count(nZerosNew_c10),
    .R(shiftedFrac_c10)
  );
  assign extendedExpInc_c1 = ({1'b0, expX_c1}) + {11'b0, 1'b1};
  assign updatedExp_c10 = ({1'b0, extendedExpInc_c10}) - ({7'b0000000, nZerosNew_c10});
  assign eqdiffsign_c10 = (nZerosNew_c10 == 6'b111111) ? 1'b1 : 1'b0;
  assign expFrac_c10 = {updatedExp_c10, shiftedFrac_c10[55:3]};
  assign stk_c10 = (shiftedFrac_c10[2] | shiftedFrac_c10[1]) | shiftedFrac_c10[0];
  assign rnd_c10 = shiftedFrac_c10[3];
  assign lsb_c10 = shiftedFrac_c10[4];
  assign needToRound_c10 = (((rnd_c10 == 1'b1) && (stk_c10 == 1'b1)) || ((rnd_c10 == 1'b1) && (stk_c10 == 1'b0) && (lsb_c10 == 1'b1))) ? 1'b1 : 1'b0;
  IntAdder_66_Freq500_uid11 roundingAdder (
    .clk(clk), .ce_1(ce_1), .ce_2(ce_2), .ce_3(ce_3), .ce_4(ce_4), .ce_5(ce_5), .ce_6(ce_6), .ce_7(ce_7), .ce_8(ce_8), .ce_9(ce_9), .ce_10(ce_10), .ce_11(ce_11),
    .Cin(needToRound_c10),
    .X(expFrac_c10),
    .Y(66'b0),
    .R(RoundedExpFrac_c11)
  );
  // possible update to exception bits
  assign upExc_c11 = RoundedExpFrac_c11[65:64];
  assign fracR_c11 = RoundedExpFrac_c11[52:1];
  assign expR_c11 = RoundedExpFrac_c11[63:53];
  assign exExpExc_c11 = {upExc_c11, excRt_c11};
  always @(*) begin
    case (exExpExc_c12)
      4'b0000, 4'b0100, 4'b1000, 4'b1100, 4'b1001, 4'b1101: excRt2_c12 = 2'b00;
      4'b0001: excRt2_c12 = 2'b01;
      4'b0010, 4'b0110, 4'b1010, 4'b1110, 4'b0101: excRt2_c12 = 2'b10;
      default: excRt2_c12 = 2'b11;
    endcase
  end
  assign excR_c12 = ((eqdiffsign_c12 == 1'b1) && (EffSub_c12 == 1'b1) && !(excRt_c12 == 2'b11)) ? 2'b00 : excRt2_c12;
  assign signR2_c10 = ((eqdiffsign_c10 == 1'b1) && (EffSub_c10 == 1'b1)) ? 1'b0 : signR_c10;
  assign computedR_c12 = {excR_c12, signR2_c12, expR_c12, fracR_c12};
  assign R = computedR_c12;

  always @(posedge clk) begin
    if (ce_1) begin
      swap_c1 <= swap_c0;
      eXmeY_c1 <= eXmeY_c0;
      eYmeX_c1 <= eYmeX_c0;
      X_c1 <= X;
      Y_c1 <= Y;
    end
    if (ce_2) begin
      EffSub_c2 <= EffSub_c1;
      excRt_c2 <= excRt_c1;
      signR_c2 <= signR_c1;
      EffSubVector_c2 <= EffSubVector_c1;
      extendedExpInc_c2 <= extendedExpInc_c1;
    end
    if (ce_3) begin
      EffSub_c3 <= EffSub_c2;
      excRt_c3 <= excRt_c2;
      signR_c3 <= signR_c2;
      extendedExpInc_c3 <= extendedExpInc_c2;
    end
    if (ce_4) begin
      EffSub_c4 <= EffSub_c3;
      excRt_c4 <= excRt_c3;
      signR_c4 <= signR_c3;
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
      sticky_c6 <= sticky_c5;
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
      extendedExpInc_c9 <= extendedExpInc_c8;
    end
    if (ce_10) begin
      EffSub_c10 <= EffSub_c9;
      excRt_c10 <= excRt_c9;
      signR_c10 <= signR_c9;
      extendedExpInc_c10 <= extendedExpInc_c9;
    end
    if (ce_11) begin
      EffSub_c11 <= EffSub_c10;
      excRt_c11 <= excRt_c10;
      eqdiffsign_c11 <= eqdiffsign_c10;
      signR2_c11 <= signR2_c10;
    end
    if (ce_12) begin
      EffSub_c12 <= EffSub_c11;
      excRt_c12 <= excRt_c11;
      eqdiffsign_c12 <= eqdiffsign_c11;
      fracR_c12 <= fracR_c11;
      expR_c12 <= expR_c11;
      exExpExc_c12 <= exExpExc_c11;
      signR2_c12 <= signR2_c11;
    end
  end
endmodule
