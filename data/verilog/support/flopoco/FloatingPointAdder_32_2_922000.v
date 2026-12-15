`timescale 1ns/1ps
// FloPoCo's single-precision adder of the VHDL route, 10 stages
// (FloatingPointAdder_32_2_922000 and the entities it instantiates,
// data/vhdl/support/flopoco_ip_cores.vhd, as GHDL binds them), translated
// from the VHDL source to Verilog entity for entity and signal for signal: a
// signal name's _cN is its pipeline stage, a register of stage N takes its
// _c(N-1) value under ce_N, and no register is reset (as in the VHDL).
// Operands and result are FloPoCo's format: two exception bits, sign,
// exponent, fraction.

// X shifted right by S (at most 26 places), with the sticky bit (the OR) of
// what is shifted out. Pipeline depth 3 cycles (FloPoCo's target: Kintex7 at
// 500 MHz). FloPoCo operator by Bogdan Pasca (2008-2011), Florent de Dinechin
// (2008-2019).
module RightShifterSticky24_by_max_26_Freq500_uid4 (
  input clk, input ce_2, input ce_3, input ce_4,
  input [23:0] X,
  input [4:0] S,
  output [25:0] R,
  output Sticky
);
  wire [4:0] ps_c1;
  reg [4:0] ps_c2, ps_c3, ps_c4;
  wire [25:0] Xpadded_c1;
  wire [25:0] level5_c1;
  reg [25:0] level5_c2;
  wire stk4_c2;
  wire [25:0] level4_c1;
  reg [25:0] level4_c2;
  wire stk3_c2;
  reg stk3_c3;
  wire [25:0] level3_c1;
  reg [25:0] level3_c2, level3_c3;
  wire stk2_c3;
  reg stk2_c4;
  wire [25:0] level2_c1;
  reg [25:0] level2_c2, level2_c3, level2_c4;
  wire stk1_c4;
  wire [25:0] level1_c2;
  reg [25:0] level1_c3, level1_c4;
  wire stk0_c4;
  wire [25:0] level0_c2;
  assign ps_c1 = S;
  assign Xpadded_c1 = {X, 2'b0};
  assign level5_c1 = Xpadded_c1;
  assign stk4_c2 = ((level5_c2[15:0] != 16'b0) && (ps_c2[4] == 1'b1)) ? 1'b1 : 1'b0;
  assign level4_c1 = (ps_c1[4] == 1'b0) ? level5_c1 : {16'b0, level5_c1[25:16]};
  assign stk3_c2 = (((level4_c2[7:0] != 8'b00000000) && (ps_c2[3] == 1'b1)) || (stk4_c2 == 1'b1)) ? 1'b1 : 1'b0;
  assign level3_c1 = (ps_c1[3] == 1'b0) ? level4_c1 : {8'b0, level4_c1[25:8]};
  assign stk2_c3 = (((level3_c3[3:0] != 4'b0000) && (ps_c3[2] == 1'b1)) || (stk3_c3 == 1'b1)) ? 1'b1 : 1'b0;
  assign level2_c1 = (ps_c1[2] == 1'b0) ? level3_c1 : {4'b0, level3_c1[25:4]};
  assign stk1_c4 = (((level2_c4[1:0] != 2'b00) && (ps_c4[1] == 1'b1)) || (stk2_c4 == 1'b1)) ? 1'b1 : 1'b0;
  assign level1_c2 = (ps_c2[1] == 1'b0) ? level2_c2 : {2'b0, level2_c2[25:2]};
  assign stk0_c4 = (((level1_c4[0] != 1'b0) && (ps_c4[0] == 1'b1)) || (stk1_c4 == 1'b1)) ? 1'b1 : 1'b0;
  assign level0_c2 = (ps_c2[0] == 1'b0) ? level1_c2 : {1'b0, level1_c2[25:1]};
  assign R = level0_c2;
  assign Sticky = stk0_c4;

  always @(posedge clk) begin
    if (ce_2) begin
      ps_c2 <= ps_c1;
      level5_c2 <= level5_c1;
      level4_c2 <= level4_c1;
      level3_c2 <= level3_c1;
      level2_c2 <= level2_c1;
    end
    if (ce_3) begin
      ps_c3 <= ps_c2;
      stk3_c3 <= stk3_c2;
      level3_c3 <= level3_c2;
      level2_c3 <= level2_c2;
      level1_c3 <= level1_c2;
    end
    if (ce_4) begin
      ps_c4 <= ps_c3;
      stk2_c4 <= stk2_c3;
      level2_c4 <= level2_c3;
      level1_c4 <= level1_c3;
    end
  end
endmodule

// X + Y + Cin on 27 bits, pipelined as the VHDL: in chunks, each chunk summed
// at its stage with the carry of the one below. Pipeline depth 5 cycles
// (FloPoCo's target: Kintex7 at 500 MHz). FloPoCo operator by Bogdan Pasca,
// Florent de Dinechin (2008-2016).
module IntAdder_27_Freq500_uid6 (
  input clk, input ce_1, input ce_2, input ce_3, input ce_4, input ce_5,
  input [26:0] X,
  input [26:0] Y,
  input Cin,
  output [26:0] R
);
  wire [26:0] Rtmp_c5;
  reg [26:0] X_c1, X_c2, X_c3, X_c4, X_c5;
  reg [26:0] Y_c3, Y_c4, Y_c5;
  assign Rtmp_c5 = X_c5 + Y_c5 + {26'b0, Cin};
  assign R = Rtmp_c5;

  always @(posedge clk) begin
    if (ce_1) begin
      X_c1 <= X;
    end
    if (ce_2) begin
      X_c2 <= X_c1;
    end
    if (ce_3) begin
      X_c3 <= X_c2;
      Y_c3 <= Y;
    end
    if (ce_4) begin
      X_c4 <= X_c3;
      Y_c4 <= Y_c3;
    end
    if (ce_5) begin
      X_c5 <= X_c4;
      Y_c5 <= Y_c4;
    end
  end
endmodule

// The count of leading zeros of X, and X shifted left by it. Pipeline depth 3
// cycles (FloPoCo's target: Kintex7 at 500 MHz). FloPoCo operator by Florent
// de Dinechin, (2007-2020).
module Normalizer_Z_28_28_28_Freq500_uid8 (
  input clk, input ce_6, input ce_7, input ce_8,
  input [27:0] X,
  output [4:0] Count,
  output [27:0] R
);
  wire [27:0] level5_c5;
  reg [27:0] level5_c6;
  wire count4_c6;
  reg count4_c7, count4_c8;
  wire [27:0] level4_c6;
  wire count3_c6;
  reg count3_c7, count3_c8;
  wire [27:0] level3_c6;
  reg [27:0] level3_c7;
  wire count2_c7;
  reg count2_c8;
  wire [27:0] level2_c7;
  reg [27:0] level2_c8;
  wire count1_c7;
  reg count1_c8;
  wire [27:0] level1_c8;
  wire count0_c8;
  wire [27:0] level0_c8;
  wire [4:0] sCount_c8;
  assign level5_c5 = X;
  assign count4_c6 = (level5_c6[27:12] == 16'b0) ? 1'b1 : 1'b0;
  assign level4_c6 = (count4_c6 == 1'b0) ? level5_c6 : {level5_c6[11:0], 16'b0};
  assign count3_c6 = (level4_c6[27:20] == 8'b0) ? 1'b1 : 1'b0;
  assign level3_c6 = (count3_c6 == 1'b0) ? level4_c6 : {level4_c6[19:0], 8'b0};
  assign count2_c7 = (level3_c7[27:24] == 4'b0) ? 1'b1 : 1'b0;
  assign level2_c7 = (count2_c7 == 1'b0) ? level3_c7 : {level3_c7[23:0], 4'b0};
  assign count1_c7 = (level2_c7[27:26] == 2'b0) ? 1'b1 : 1'b0;
  assign level1_c8 = (count1_c8 == 1'b0) ? level2_c8 : {level2_c8[25:0], 2'b0};
  assign count0_c8 = (level1_c8[27] == 1'b0) ? 1'b1 : 1'b0;
  assign level0_c8 = (count0_c8 == 1'b0) ? level1_c8 : {level1_c8[26:0], 1'b0};
  assign R = level0_c8;
  assign sCount_c8 = {count4_c8, count3_c8, count2_c8, count1_c8, count0_c8};
  assign Count = sCount_c8;

  always @(posedge clk) begin
    if (ce_6) begin
      level5_c6 <= level5_c5;
    end
    if (ce_7) begin
      count4_c7 <= count4_c6;
      count3_c7 <= count3_c6;
      level3_c7 <= level3_c6;
    end
    if (ce_8) begin
      count4_c8 <= count4_c7;
      count3_c8 <= count3_c7;
      count2_c8 <= count2_c7;
      level2_c8 <= level2_c7;
      count1_c8 <= count1_c7;
    end
  end
endmodule

// X + Y + Cin on 34 bits, pipelined as the VHDL: in chunks, each chunk summed
// at its stage with the carry of the one below. Pipeline depth 9 cycles
// (FloPoCo's target: Kintex7 at 500 MHz). FloPoCo operator by Bogdan Pasca,
// Florent de Dinechin (2008-2016).
module IntAdder_34_Freq500_uid11 (
  input clk, input ce_1, input ce_2, input ce_3, input ce_4, input ce_5, input ce_6, input ce_7, input ce_8, input ce_9,
  input [33:0] X,
  input [33:0] Y,
  input Cin,
  output [33:0] R
);
  wire [33:0] Rtmp_c9;
  reg [33:0] Y_c1, Y_c2, Y_c3, Y_c4, Y_c5, Y_c6, Y_c7, Y_c8, Y_c9;
  assign Rtmp_c9 = X + Y_c9 + {33'b0, Cin};
  assign R = Rtmp_c9;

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
    if (ce_7) begin
      Y_c7 <= Y_c6;
    end
    if (ce_8) begin
      Y_c8 <= Y_c7;
    end
    if (ce_9) begin
      Y_c9 <= Y_c8;
    end
  end
endmodule

// X + Y, rounded to nearest even. Pipeline depth 10 cycles (FloPoCo's target:
// Kintex7 at 500 MHz). FloPoCo operator by Florent de Dinechin, Bogdan Pasca
// (2010-2017).
module FloatingPointAdder_32_2_922000 (
  input clk, input ce_1, input ce_2, input ce_3, input ce_4, input ce_5, input ce_6, input ce_7, input ce_8, input ce_9, input ce_10,
  input [33:0] X,
  input [33:0] Y,
  output [33:0] R
);
  wire [32:0] excExpFracX_c0;
  wire [32:0] excExpFracY_c0;
  wire swap_c0;
  wire [7:0] eXmeY_c0;
  wire [7:0] eYmeX_c0;
  wire [7:0] expDiff_c0;
  reg [7:0] expDiff_c1;
  wire [33:0] newX_c0;
  wire [33:0] newY_c0;
  reg [33:0] newY_c1;
  wire [7:0] expX_c0;
  reg [7:0] expX_c1;
  wire [1:0] excX_c0;
  wire [1:0] excY_c0;
  reg [1:0] excY_c1;
  wire signX_c0;
  reg signX_c1;
  wire signY_c0;
  reg signY_c1;
  wire EffSub_c1;
  reg EffSub_c2, EffSub_c3, EffSub_c4, EffSub_c5, EffSub_c6, EffSub_c7, EffSub_c8, EffSub_c9, EffSub_c10;
  wire [5:0] sXsYExnXY_c0;
  reg [5:0] sXsYExnXY_c1;
  wire [3:0] sdExnXY_c0;
  wire [23:0] fracY_c1;
  reg [1:0] excRt_c1, excRt_c2, excRt_c3, excRt_c4, excRt_c5, excRt_c6, excRt_c7, excRt_c8, excRt_c9, excRt_c10;
  wire signR_c1;
  reg signR_c2, signR_c3, signR_c4, signR_c5, signR_c6, signR_c7, signR_c8;
  wire shiftedOut_c1;
  wire [4:0] shiftVal_c1;
  wire [25:0] shiftedFracY_c2;
  wire sticky_c4;
  reg sticky_c5;
  wire [26:0] fracYpad_c2;
  wire [26:0] EffSubVector_c1;
  reg [26:0] EffSubVector_c2;
  wire [26:0] fracYpadXorOp_c2;
  wire [26:0] fracXpad_c0;
  wire cInSigAdd_c5;
  wire [26:0] fracAddResult_c5;
  wire [27:0] fracSticky_c5;
  wire [4:0] nZerosNew_c8;
  reg [4:0] nZerosNew_c9;
  wire [27:0] shiftedFrac_c8;
  reg [27:0] shiftedFrac_c9;
  wire [8:0] extendedExpInc_c1;
  reg [8:0] extendedExpInc_c2, extendedExpInc_c3, extendedExpInc_c4, extendedExpInc_c5, extendedExpInc_c6, extendedExpInc_c7, extendedExpInc_c8, extendedExpInc_c9;
  wire [9:0] updatedExp_c9;
  wire eqdiffsign_c8;
  reg eqdiffsign_c9, eqdiffsign_c10;
  wire [33:0] expFrac_c9;
  wire stk_c8;
  reg stk_c9;
  wire rnd_c8;
  reg rnd_c9;
  wire lsb_c8;
  reg lsb_c9;
  wire needToRound_c9;
  wire [33:0] RoundedExpFrac_c9;
  wire [1:0] upExc_c9;
  wire [22:0] fracR_c9;
  reg [22:0] fracR_c10;
  wire [7:0] expR_c9;
  reg [7:0] expR_c10;
  wire [3:0] exExpExc_c9;
  reg [3:0] exExpExc_c10;
  reg [1:0] excRt2_c10;
  wire [1:0] excR_c10;
  wire signR2_c8;
  reg signR2_c9, signR2_c10;
  wire [33:0] computedR_c10;
  assign excExpFracX_c0 = {X[33:32], X[30:0]};
  assign excExpFracY_c0 = {Y[33:32], Y[30:0]};
  assign swap_c0 = (excExpFracX_c0 < excExpFracY_c0) ? 1'b1 : 1'b0;
  // exponent difference
  assign eXmeY_c0 = (X[30:23]) - (Y[30:23]);
  assign eYmeX_c0 = (Y[30:23]) - (X[30:23]);
  assign expDiff_c0 = (swap_c0 == 1'b0) ? eXmeY_c0 : eYmeX_c0;
  // input swap so that |X|>|Y|
  assign newX_c0 = (swap_c0 == 1'b0) ? X : Y;
  assign newY_c0 = (swap_c0 == 1'b0) ? Y : X;
  // now we decompose the inputs into their sign, exponent, fraction
  assign expX_c0 = newX_c0[30:23];
  assign excX_c0 = newX_c0[33:32];
  assign excY_c0 = newY_c0[33:32];
  assign signX_c0 = newX_c0[31];
  assign signY_c0 = newY_c0[31];
  assign EffSub_c1 = signX_c1 ^ signY_c1;
  assign sXsYExnXY_c0 = {signX_c0, signY_c0, excX_c0, excY_c0};
  assign sdExnXY_c0 = {excX_c0, excY_c0};
  assign fracY_c1 = (excY_c1 == 2'b00) ? 24'b0 : ({1'b1, newY_c1[22:0]});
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
  assign shiftedOut_c1 = (expDiff_c1 > 8'd25) ? 1'b1 : 1'b0;
  assign shiftVal_c1 = (shiftedOut_c1 == 1'b0) ? expDiff_c1[4:0] : 5'd26;
  RightShifterSticky24_by_max_26_Freq500_uid4 RightShifterComponent (
    .clk(clk), .ce_2(ce_2), .ce_3(ce_3), .ce_4(ce_4),
    .S(shiftVal_c1),
    .X(fracY_c1),
    .R(shiftedFracY_c2),
    .Sticky(sticky_c4)
  );
  assign fracYpad_c2 = {1'b0, shiftedFracY_c2};
  assign EffSubVector_c1 = {27{EffSub_c1}};
  assign fracYpadXorOp_c2 = fracYpad_c2 ^ EffSubVector_c2;
  assign fracXpad_c0 = {2'b01, (newX_c0[22:0]), 2'b00};
  assign cInSigAdd_c5 = EffSub_c5 & ~sticky_c5;  // if we subtract and the sticky was one, some of the negated sticky bits would have absorbed this carry
  IntAdder_27_Freq500_uid6 fracAdder (
    .clk(clk), .ce_1(ce_1), .ce_2(ce_2), .ce_3(ce_3), .ce_4(ce_4), .ce_5(ce_5),
    .Cin(cInSigAdd_c5),
    .X(fracXpad_c0),
    .Y(fracYpadXorOp_c2),
    .R(fracAddResult_c5)
  );
  assign fracSticky_c5 = {fracAddResult_c5, sticky_c5};
  Normalizer_Z_28_28_28_Freq500_uid8 LZCAndShifter (
    .clk(clk), .ce_6(ce_6), .ce_7(ce_7), .ce_8(ce_8),
    .X(fracSticky_c5),
    .Count(nZerosNew_c8),
    .R(shiftedFrac_c8)
  );
  assign extendedExpInc_c1 = ({1'b0, expX_c1}) + {8'b0, 1'b1};
  assign updatedExp_c9 = ({1'b0, extendedExpInc_c9}) - ({5'b00000, nZerosNew_c9});
  assign eqdiffsign_c8 = (nZerosNew_c8 == 5'b11111) ? 1'b1 : 1'b0;
  assign expFrac_c9 = {updatedExp_c9, shiftedFrac_c9[26:3]};
  assign stk_c8 = (shiftedFrac_c8[2] | shiftedFrac_c8[1]) | shiftedFrac_c8[0];
  assign rnd_c8 = shiftedFrac_c8[3];
  assign lsb_c8 = shiftedFrac_c8[4];
  assign needToRound_c9 = (((rnd_c9 == 1'b1) && (stk_c9 == 1'b1)) || ((rnd_c9 == 1'b1) && (stk_c9 == 1'b0) && (lsb_c9 == 1'b1))) ? 1'b1 : 1'b0;
  IntAdder_34_Freq500_uid11 roundingAdder (
    .clk(clk), .ce_1(ce_1), .ce_2(ce_2), .ce_3(ce_3), .ce_4(ce_4), .ce_5(ce_5), .ce_6(ce_6), .ce_7(ce_7), .ce_8(ce_8), .ce_9(ce_9),
    .Cin(needToRound_c9),
    .X(expFrac_c9),
    .Y(34'b0),
    .R(RoundedExpFrac_c9)
  );
  // possible update to exception bits
  assign upExc_c9 = RoundedExpFrac_c9[33:32];
  assign fracR_c9 = RoundedExpFrac_c9[23:1];
  assign expR_c9 = RoundedExpFrac_c9[31:24];
  assign exExpExc_c9 = {upExc_c9, excRt_c9};
  always @(*) begin
    case (exExpExc_c10)
      4'b0000, 4'b0100, 4'b1000, 4'b1100, 4'b1001, 4'b1101: excRt2_c10 = 2'b00;
      4'b0001: excRt2_c10 = 2'b01;
      4'b0010, 4'b0110, 4'b1010, 4'b1110, 4'b0101: excRt2_c10 = 2'b10;
      default: excRt2_c10 = 2'b11;
    endcase
  end
  assign excR_c10 = ((eqdiffsign_c10 == 1'b1) && (EffSub_c10 == 1'b1) && !(excRt_c10 == 2'b11)) ? 2'b00 : excRt2_c10;
  assign signR2_c8 = ((eqdiffsign_c8 == 1'b1) && (EffSub_c8 == 1'b1)) ? 1'b0 : signR_c8;
  assign computedR_c10 = {excR_c10, signR2_c10, expR_c10, fracR_c10};
  assign R = computedR_c10;

  always @(posedge clk) begin
    if (ce_1) begin
      expDiff_c1 <= expDiff_c0;
      newY_c1 <= newY_c0;
      expX_c1 <= expX_c0;
      excY_c1 <= excY_c0;
      signX_c1 <= signX_c0;
      signY_c1 <= signY_c0;
      sXsYExnXY_c1 <= sXsYExnXY_c0;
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
      sticky_c5 <= sticky_c4;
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
      nZerosNew_c9 <= nZerosNew_c8;
      shiftedFrac_c9 <= shiftedFrac_c8;
      extendedExpInc_c9 <= extendedExpInc_c8;
      eqdiffsign_c9 <= eqdiffsign_c8;
      stk_c9 <= stk_c8;
      rnd_c9 <= rnd_c8;
      lsb_c9 <= lsb_c8;
      signR2_c9 <= signR2_c8;
    end
    if (ce_10) begin
      EffSub_c10 <= EffSub_c9;
      excRt_c10 <= excRt_c9;
      eqdiffsign_c10 <= eqdiffsign_c9;
      fracR_c10 <= fracR_c9;
      expR_c10 <= expR_c9;
      exExpExc_c10 <= exExpExc_c9;
      signR2_c10 <= signR2_c9;
    end
  end
endmodule
