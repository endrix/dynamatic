`timescale 1ns/1ps
// FloPoCo's double-precision adder of the VHDL route, 7 stages
// (FloatingPointAdder_64_5_091333 and the entities it instantiates,
// data/vhdl/support/flopoco_ip_cores.vhd, as GHDL binds them), translated
// from the VHDL source to Verilog entity for entity and signal for signal: a
// signal name's _cN is its pipeline stage, a register of stage N takes its
// _c(N-1) value under ce_N, and no register is reset (as in the VHDL).
// Operands and result are FloPoCo's format: two exception bits, sign,
// exponent, fraction.

// X shifted right by S (at most 55 places), with the sticky bit (the OR) of
// what is shifted out. Pipeline depth 3 cycles (FloPoCo's target: Kintex7 at
// 300 MHz). FloPoCo operator by Bogdan Pasca (2008-2011), Florent de Dinechin
// (2008-2019).
module RightShifterSticky53_by_max_55_Freq300_uid4 (
  input clk, input ce_1, input ce_2, input ce_3,
  input [52:0] X,
  input [5:0] S,
  output [54:0] R,
  output Sticky
);
  wire [5:0] ps_c0;
  reg [5:0] ps_c1, ps_c2, ps_c3;
  wire [54:0] Xpadded_c0;
  wire [54:0] level6_c0;
  reg [54:0] level6_c1;
  wire stk5_c1;
  wire [54:0] level5_c0;
  reg [54:0] level5_c1;
  wire stk4_c1;
  reg stk4_c2;
  wire [54:0] level4_c1;
  reg [54:0] level4_c2;
  wire stk3_c2;
  wire [54:0] level3_c1;
  reg [54:0] level3_c2;
  wire stk2_c2;
  wire [54:0] level2_c1;
  reg [54:0] level2_c2;
  wire stk1_c2;
  reg stk1_c3;
  wire [54:0] level1_c1;
  reg [54:0] level1_c2, level1_c3;
  wire stk0_c3;
  wire [54:0] level0_c1;
  assign ps_c0 = S;
  assign Xpadded_c0 = {X, 2'b0};
  assign level6_c0 = Xpadded_c0;
  assign stk5_c1 = ((level6_c1[31:0] != 32'b0) && (ps_c1[5] == 1'b1)) ? 1'b1 : 1'b0;
  assign level5_c0 = (ps_c0[5] == 1'b0) ? level6_c0 : {32'b0, level6_c0[54:32]};
  assign stk4_c1 = (((level5_c1[15:0] != 16'b0) && (ps_c1[4] == 1'b1)) || (stk5_c1 == 1'b1)) ? 1'b1 : 1'b0;
  assign level4_c1 = (ps_c1[4] == 1'b0) ? level5_c1 : {16'b0, level5_c1[54:16]};
  assign stk3_c2 = (((level4_c2[7:0] != 8'b00000000) && (ps_c2[3] == 1'b1)) || (stk4_c2 == 1'b1)) ? 1'b1 : 1'b0;
  assign level3_c1 = (ps_c1[3] == 1'b0) ? level4_c1 : {8'b0, level4_c1[54:8]};
  assign stk2_c2 = (((level3_c2[3:0] != 4'b0000) && (ps_c2[2] == 1'b1)) || (stk3_c2 == 1'b1)) ? 1'b1 : 1'b0;
  assign level2_c1 = (ps_c1[2] == 1'b0) ? level3_c1 : {4'b0, level3_c1[54:4]};
  assign stk1_c2 = (((level2_c2[1:0] != 2'b00) && (ps_c2[1] == 1'b1)) || (stk2_c2 == 1'b1)) ? 1'b1 : 1'b0;
  assign level1_c1 = (ps_c1[1] == 1'b0) ? level2_c1 : {2'b0, level2_c1[54:2]};
  assign stk0_c3 = (((level1_c3[0] != 1'b0) && (ps_c3[0] == 1'b1)) || (stk1_c3 == 1'b1)) ? 1'b1 : 1'b0;
  assign level0_c1 = (ps_c1[0] == 1'b0) ? level1_c1 : {1'b0, level1_c1[54:1]};
  assign R = level0_c1;
  assign Sticky = stk0_c3;

  always @(posedge clk) begin
    if (ce_1) begin
      ps_c1 <= ps_c0;
      level6_c1 <= level6_c0;
      level5_c1 <= level5_c0;
    end
    if (ce_2) begin
      ps_c2 <= ps_c1;
      stk4_c2 <= stk4_c1;
      level4_c2 <= level4_c1;
      level3_c2 <= level3_c1;
      level2_c2 <= level2_c1;
      level1_c2 <= level1_c1;
    end
    if (ce_3) begin
      ps_c3 <= ps_c2;
      stk1_c3 <= stk1_c2;
      level1_c3 <= level1_c2;
    end
  end
endmodule

// X + Y + Cin on 56 bits, pipelined as the VHDL: in chunks, each chunk summed
// at its stage with the carry of the one below. Pipeline depth 3 cycles
// (FloPoCo's target: Kintex7 at 300 MHz). FloPoCo operator by Bogdan Pasca,
// Florent de Dinechin (2008-2016).
module IntAdder_56_Freq300_uid6 (
  input clk, input ce_1, input ce_2, input ce_3,
  input [55:0] X,
  input [55:0] Y,
  input Cin,
  output [55:0] R
);
  wire [55:0] Rtmp_c3;
  reg [55:0] X_c1, X_c2, X_c3;
  reg [55:0] Y_c2, Y_c3;
  assign Rtmp_c3 = X_c3 + Y_c3 + {55'b0, Cin};
  assign R = Rtmp_c3;

  always @(posedge clk) begin
    if (ce_1) begin
      X_c1 <= X;
    end
    if (ce_2) begin
      X_c2 <= X_c1;
      Y_c2 <= Y;
    end
    if (ce_3) begin
      X_c3 <= X_c2;
      Y_c3 <= Y_c2;
    end
  end
endmodule

// The count of leading zeros of X, and X shifted left by it. Pipeline depth 2
// cycles (FloPoCo's target: Kintex7 at 300 MHz). FloPoCo operator by Florent
// de Dinechin, (2007-2020).
module Normalizer_Z_57_57_57_Freq300_uid8 (
  input clk, input ce_4, input ce_5,
  input [56:0] X,
  output [5:0] Count,
  output [56:0] R
);
  wire [56:0] level6_c3;
  reg [56:0] level6_c4;
  wire count5_c4;
  reg count5_c5;
  wire [56:0] level5_c4;
  wire count4_c4;
  reg count4_c5;
  wire [56:0] level4_c4;
  wire count3_c4;
  reg count3_c5;
  wire [56:0] level3_c4;
  reg [56:0] level3_c5;
  wire count2_c5;
  wire [56:0] level2_c5;
  wire count1_c5;
  wire [56:0] level1_c5;
  wire count0_c5;
  wire [56:0] level0_c5;
  wire [5:0] sCount_c5;
  assign level6_c3 = X;
  assign count5_c4 = (level6_c4[56:25] == 32'b0) ? 1'b1 : 1'b0;
  assign level5_c4 = (count5_c4 == 1'b0) ? level6_c4 : {level6_c4[24:0], 32'b0};
  assign count4_c4 = (level5_c4[56:41] == 16'b0) ? 1'b1 : 1'b0;
  assign level4_c4 = (count4_c4 == 1'b0) ? level5_c4 : {level5_c4[40:0], 16'b0};
  assign count3_c4 = (level4_c4[56:49] == 8'b0) ? 1'b1 : 1'b0;
  assign level3_c4 = (count3_c4 == 1'b0) ? level4_c4 : {level4_c4[48:0], 8'b0};
  assign count2_c5 = (level3_c5[56:53] == 4'b0) ? 1'b1 : 1'b0;
  assign level2_c5 = (count2_c5 == 1'b0) ? level3_c5 : {level3_c5[52:0], 4'b0};
  assign count1_c5 = (level2_c5[56:55] == 2'b0) ? 1'b1 : 1'b0;
  assign level1_c5 = (count1_c5 == 1'b0) ? level2_c5 : {level2_c5[54:0], 2'b0};
  assign count0_c5 = (level1_c5[56] == 1'b0) ? 1'b1 : 1'b0;
  assign level0_c5 = (count0_c5 == 1'b0) ? level1_c5 : {level1_c5[55:0], 1'b0};
  assign R = level0_c5;
  assign sCount_c5 = {count5_c5, count4_c5, count3_c5, count2_c5, count1_c5, count0_c5};
  assign Count = sCount_c5;

  always @(posedge clk) begin
    if (ce_4) begin
      level6_c4 <= level6_c3;
    end
    if (ce_5) begin
      count5_c5 <= count5_c4;
      count4_c5 <= count4_c4;
      count3_c5 <= count3_c4;
      level3_c5 <= level3_c4;
    end
  end
endmodule

// X + Y + Cin on 66 bits, pipelined as the VHDL: in chunks, each chunk summed
// at its stage with the carry of the one below. Pipeline depth 6 cycles
// (FloPoCo's target: Kintex7 at 300 MHz). FloPoCo operator by Bogdan Pasca,
// Florent de Dinechin (2008-2016).
module IntAdder_66_Freq300_uid11 (
  input clk, input ce_1, input ce_2, input ce_3, input ce_4, input ce_5, input ce_6,
  input [65:0] X,
  input [65:0] Y,
  input Cin,
  output [65:0] R
);
  wire [65:0] Rtmp_c6;
  reg [65:0] Y_c1, Y_c2, Y_c3, Y_c4, Y_c5, Y_c6;
  assign Rtmp_c6 = X + Y_c6 + {65'b0, Cin};
  assign R = Rtmp_c6;

  always @(posedge clk) begin
    if (ce_1) begin
      Y_c1 <= Y;
    end
    if (ce_2) begin
      Y_c2 <= Y_c1;
    end
    if (ce_3) begin
      Y_c3 <= Y_c2;
    end
    if (ce_4) begin
      Y_c4 <= Y_c3;
    end
    if (ce_5) begin
      Y_c5 <= Y_c4;
    end
    if (ce_6) begin
      Y_c6 <= Y_c5;
    end
  end
endmodule

// X + Y, rounded to nearest even. Pipeline depth 7 cycles (FloPoCo's target:
// Kintex7 at 300 MHz). FloPoCo operator by Florent de Dinechin, Bogdan Pasca
// (2010-2017).
module FloatingPointAdder_64_5_091333 (
  input clk, input ce_1, input ce_2, input ce_3, input ce_4, input ce_5, input ce_6, input ce_7,
  input [65:0] X,
  input [65:0] Y,
  output [65:0] R
);
  wire [64:0] excExpFracX_c0;
  wire [64:0] excExpFracY_c0;
  wire swap_c0;
  wire [10:0] eXmeY_c0;
  wire [10:0] eYmeX_c0;
  wire [10:0] expDiff_c0;
  wire [65:0] newX_c0;
  wire [65:0] newY_c0;
  wire [10:0] expX_c0;
  wire [1:0] excX_c0;
  wire [1:0] excY_c0;
  wire signX_c0;
  wire signY_c0;
  wire EffSub_c0;
  reg EffSub_c1, EffSub_c2, EffSub_c3, EffSub_c4, EffSub_c5, EffSub_c6, EffSub_c7;
  wire [5:0] sXsYExnXY_c0;
  wire [3:0] sdExnXY_c0;
  wire [52:0] fracY_c0;
  reg [1:0] excRt_c0, excRt_c1, excRt_c2, excRt_c3, excRt_c4, excRt_c5, excRt_c6, excRt_c7;
  wire signR_c0;
  reg signR_c1, signR_c2, signR_c3, signR_c4, signR_c5;
  wire shiftedOut_c0;
  wire [5:0] shiftVal_c0;
  wire [54:0] shiftedFracY_c1;
  wire sticky_c3;
  wire [55:0] fracYpad_c1;
  wire [55:0] EffSubVector_c0;
  reg [55:0] EffSubVector_c1;
  wire [55:0] fracYpadXorOp_c1;
  wire [55:0] fracXpad_c0;
  wire cInSigAdd_c3;
  wire [55:0] fracAddResult_c3;
  wire [56:0] fracSticky_c3;
  wire [5:0] nZerosNew_c5;
  reg [5:0] nZerosNew_c6;
  wire [56:0] shiftedFrac_c5;
  reg [56:0] shiftedFrac_c6;
  wire [11:0] extendedExpInc_c0;
  reg [11:0] extendedExpInc_c1, extendedExpInc_c2, extendedExpInc_c3, extendedExpInc_c4, extendedExpInc_c5, extendedExpInc_c6;
  wire [12:0] updatedExp_c6;
  wire eqdiffsign_c5;
  reg eqdiffsign_c6, eqdiffsign_c7;
  wire [65:0] expFrac_c6;
  wire stk_c5;
  reg stk_c6;
  wire rnd_c5;
  reg rnd_c6;
  wire lsb_c5;
  reg lsb_c6;
  wire needToRound_c6;
  wire [65:0] RoundedExpFrac_c6;
  wire [1:0] upExc_c6;
  wire [51:0] fracR_c6;
  reg [51:0] fracR_c7;
  wire [10:0] expR_c6;
  reg [10:0] expR_c7;
  wire [3:0] exExpExc_c6;
  reg [1:0] excRt2_c6, excRt2_c7;
  wire [1:0] excR_c7;
  wire signR2_c5;
  reg signR2_c6, signR2_c7;
  wire [65:0] computedR_c7;
  assign excExpFracX_c0 = {X[65:64], X[62:0]};
  assign excExpFracY_c0 = {Y[65:64], Y[62:0]};
  assign swap_c0 = (excExpFracX_c0 < excExpFracY_c0) ? 1'b1 : 1'b0;
  // exponent difference
  assign eXmeY_c0 = (X[62:52]) - (Y[62:52]);
  assign eYmeX_c0 = (Y[62:52]) - (X[62:52]);
  assign expDiff_c0 = (swap_c0 == 1'b0) ? eXmeY_c0 : eYmeX_c0;
  // input swap so that |X|>|Y|
  assign newX_c0 = (swap_c0 == 1'b0) ? X : Y;
  assign newY_c0 = (swap_c0 == 1'b0) ? Y : X;
  // now we decompose the inputs into their sign, exponent, fraction
  assign expX_c0 = newX_c0[62:52];
  assign excX_c0 = newX_c0[65:64];
  assign excY_c0 = newY_c0[65:64];
  assign signX_c0 = newX_c0[63];
  assign signY_c0 = newY_c0[63];
  assign EffSub_c0 = signX_c0 ^ signY_c0;
  assign sXsYExnXY_c0 = {signX_c0, signY_c0, excX_c0, excY_c0};
  assign sdExnXY_c0 = {excX_c0, excY_c0};
  assign fracY_c0 = (excY_c0 == 2'b00) ? 53'b0 : ({1'b1, newY_c0[51:0]});
  // Exception management logic
  always @(*) begin
    case (sXsYExnXY_c0)
      6'b000000, 6'b010000, 6'b100000, 6'b110000: excRt_c0 = 2'b00;
      6'b000101, 6'b010101, 6'b100101, 6'b110101, 6'b000100, 6'b010100, 6'b100100, 6'b110100, 6'b000001, 6'b010001, 6'b100001, 6'b110001: excRt_c0 = 2'b01;
      6'b111010, 6'b001010, 6'b001000, 6'b011000, 6'b101000, 6'b111000, 6'b000010, 6'b010010, 6'b100010, 6'b110010, 6'b001001, 6'b011001, 6'b101001, 6'b111001, 6'b000110, 6'b010110, 6'b100110, 6'b110110: excRt_c0 = 2'b10;
      default: excRt_c0 = 2'b11;
    endcase
  end
  assign signR_c0 = ((sXsYExnXY_c0 == 6'b100000) || (sXsYExnXY_c0 == 6'b010000)) ? 1'b0 : signX_c0;
  assign shiftedOut_c0 = (expDiff_c0 > 11'd54) ? 1'b1 : 1'b0;
  assign shiftVal_c0 = (shiftedOut_c0 == 1'b0) ? expDiff_c0[5:0] : 6'd55;
  RightShifterSticky53_by_max_55_Freq300_uid4 RightShifterComponent (
    .clk(clk), .ce_1(ce_1), .ce_2(ce_2), .ce_3(ce_3),
    .S(shiftVal_c0),
    .X(fracY_c0),
    .R(shiftedFracY_c1),
    .Sticky(sticky_c3)
  );
  assign fracYpad_c1 = {1'b0, shiftedFracY_c1};
  assign EffSubVector_c0 = {56{EffSub_c0}};
  assign fracYpadXorOp_c1 = fracYpad_c1 ^ EffSubVector_c1;
  assign fracXpad_c0 = {2'b01, (newX_c0[51:0]), 2'b00};
  assign cInSigAdd_c3 = EffSub_c3 & ~sticky_c3;  // if we subtract and the sticky was one, some of the negated sticky bits would have absorbed this carry
  IntAdder_56_Freq300_uid6 fracAdder (
    .clk(clk), .ce_1(ce_1), .ce_2(ce_2), .ce_3(ce_3),
    .Cin(cInSigAdd_c3),
    .X(fracXpad_c0),
    .Y(fracYpadXorOp_c1),
    .R(fracAddResult_c3)
  );
  assign fracSticky_c3 = {fracAddResult_c3, sticky_c3};
  Normalizer_Z_57_57_57_Freq300_uid8 LZCAndShifter (
    .clk(clk), .ce_4(ce_4), .ce_5(ce_5),
    .X(fracSticky_c3),
    .Count(nZerosNew_c5),
    .R(shiftedFrac_c5)
  );
  assign extendedExpInc_c0 = ({1'b0, expX_c0}) + {11'b0, 1'b1};
  assign updatedExp_c6 = ({1'b0, extendedExpInc_c6}) - ({7'b0000000, nZerosNew_c6});
  assign eqdiffsign_c5 = (nZerosNew_c5 == 6'b111111) ? 1'b1 : 1'b0;
  assign expFrac_c6 = {updatedExp_c6, shiftedFrac_c6[55:3]};
  assign stk_c5 = (shiftedFrac_c5[2] | shiftedFrac_c5[1]) | shiftedFrac_c5[0];
  assign rnd_c5 = shiftedFrac_c5[3];
  assign lsb_c5 = shiftedFrac_c5[4];
  assign needToRound_c6 = (((rnd_c6 == 1'b1) && (stk_c6 == 1'b1)) || ((rnd_c6 == 1'b1) && (stk_c6 == 1'b0) && (lsb_c6 == 1'b1))) ? 1'b1 : 1'b0;
  IntAdder_66_Freq300_uid11 roundingAdder (
    .clk(clk), .ce_1(ce_1), .ce_2(ce_2), .ce_3(ce_3), .ce_4(ce_4), .ce_5(ce_5), .ce_6(ce_6),
    .Cin(needToRound_c6),
    .X(expFrac_c6),
    .Y(66'b0),
    .R(RoundedExpFrac_c6)
  );
  // possible update to exception bits
  assign upExc_c6 = RoundedExpFrac_c6[65:64];
  assign fracR_c6 = RoundedExpFrac_c6[52:1];
  assign expR_c6 = RoundedExpFrac_c6[63:53];
  assign exExpExc_c6 = {upExc_c6, excRt_c6};
  always @(*) begin
    case (exExpExc_c6)
      4'b0000, 4'b0100, 4'b1000, 4'b1100, 4'b1001, 4'b1101: excRt2_c6 = 2'b00;
      4'b0001: excRt2_c6 = 2'b01;
      4'b0010, 4'b0110, 4'b1010, 4'b1110, 4'b0101: excRt2_c6 = 2'b10;
      default: excRt2_c6 = 2'b11;
    endcase
  end
  assign excR_c7 = ((eqdiffsign_c7 == 1'b1) && (EffSub_c7 == 1'b1) && !(excRt_c7 == 2'b11)) ? 2'b00 : excRt2_c7;
  assign signR2_c5 = ((eqdiffsign_c5 == 1'b1) && (EffSub_c5 == 1'b1)) ? 1'b0 : signR_c5;
  assign computedR_c7 = {excR_c7, signR2_c7, expR_c7, fracR_c7};
  assign R = computedR_c7;

  always @(posedge clk) begin
    if (ce_1) begin
      EffSub_c1 <= EffSub_c0;
      excRt_c1 <= excRt_c0;
      signR_c1 <= signR_c0;
      EffSubVector_c1 <= EffSubVector_c0;
      extendedExpInc_c1 <= extendedExpInc_c0;
    end
    if (ce_2) begin
      EffSub_c2 <= EffSub_c1;
      excRt_c2 <= excRt_c1;
      signR_c2 <= signR_c1;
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
      nZerosNew_c6 <= nZerosNew_c5;
      shiftedFrac_c6 <= shiftedFrac_c5;
      extendedExpInc_c6 <= extendedExpInc_c5;
      eqdiffsign_c6 <= eqdiffsign_c5;
      stk_c6 <= stk_c5;
      rnd_c6 <= rnd_c5;
      lsb_c6 <= lsb_c5;
      signR2_c6 <= signR2_c5;
    end
    if (ce_7) begin
      EffSub_c7 <= EffSub_c6;
      excRt_c7 <= excRt_c6;
      eqdiffsign_c7 <= eqdiffsign_c6;
      fracR_c7 <= fracR_c6;
      expR_c7 <= expR_c6;
      excRt2_c7 <= excRt2_c6;
      signR2_c7 <= signR2_c6;
    end
  end
endmodule
