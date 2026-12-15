`timescale 1ns/1ps
// FloPoCo's double-precision adder of the VHDL route, 2 stages
// (FloatingPointAdder_64_9_068000 and the entities it instantiates,
// data/vhdl/support/flopoco_ip_cores.vhd, as GHDL binds them), translated
// from the VHDL source to Verilog entity for entity and signal for signal: a
// signal name's _cN is its pipeline stage, a register of stage N takes its
// _c(N-1) value under ce_N, and no register is reset (as in the VHDL).
// Operands and result are FloPoCo's format: two exception bits, sign,
// exponent, fraction.

// X shifted right by S (at most 55 places), with the sticky bit (the OR) of
// what is shifted out. Pipeline depth 0 cycles (FloPoCo's target: Kintex7 at
// 100 MHz). FloPoCo operator by Bogdan Pasca (2008-2011), Florent de Dinechin
// (2008-2019).
module RightShifterSticky53_by_max_55_Freq100_uid4 (
  input clk,
  input [52:0] X,
  input [5:0] S,
  output [54:0] R,
  output Sticky
);
  wire [5:0] ps_c0;
  wire [54:0] Xpadded_c0;
  wire [54:0] level6_c0;
  wire stk5_c0;
  wire [54:0] level5_c0;
  wire stk4_c0;
  wire [54:0] level4_c0;
  wire stk3_c0;
  wire [54:0] level3_c0;
  wire stk2_c0;
  wire [54:0] level2_c0;
  wire stk1_c0;
  wire [54:0] level1_c0;
  wire stk0_c0;
  wire [54:0] level0_c0;
  assign ps_c0 = S;
  assign Xpadded_c0 = {X, 2'b0};
  assign level6_c0 = Xpadded_c0;
  assign stk5_c0 = ((level6_c0[31:0] != 32'b0) && (ps_c0[5] == 1'b1)) ? 1'b1 : 1'b0;
  assign level5_c0 = (ps_c0[5] == 1'b0) ? level6_c0 : {32'b0, level6_c0[54:32]};
  assign stk4_c0 = (((level5_c0[15:0] != 16'b0) && (ps_c0[4] == 1'b1)) || (stk5_c0 == 1'b1)) ? 1'b1 : 1'b0;
  assign level4_c0 = (ps_c0[4] == 1'b0) ? level5_c0 : {16'b0, level5_c0[54:16]};
  assign stk3_c0 = (((level4_c0[7:0] != 8'b00000000) && (ps_c0[3] == 1'b1)) || (stk4_c0 == 1'b1)) ? 1'b1 : 1'b0;
  assign level3_c0 = (ps_c0[3] == 1'b0) ? level4_c0 : {8'b0, level4_c0[54:8]};
  assign stk2_c0 = (((level3_c0[3:0] != 4'b0000) && (ps_c0[2] == 1'b1)) || (stk3_c0 == 1'b1)) ? 1'b1 : 1'b0;
  assign level2_c0 = (ps_c0[2] == 1'b0) ? level3_c0 : {4'b0, level3_c0[54:4]};
  assign stk1_c0 = (((level2_c0[1:0] != 2'b00) && (ps_c0[1] == 1'b1)) || (stk2_c0 == 1'b1)) ? 1'b1 : 1'b0;
  assign level1_c0 = (ps_c0[1] == 1'b0) ? level2_c0 : {2'b0, level2_c0[54:2]};
  assign stk0_c0 = (((level1_c0[0] != 1'b0) && (ps_c0[0] == 1'b1)) || (stk1_c0 == 1'b1)) ? 1'b1 : 1'b0;
  assign level0_c0 = (ps_c0[0] == 1'b0) ? level1_c0 : {1'b0, level1_c0[54:1]};
  assign R = level0_c0;
  assign Sticky = stk0_c0;
endmodule

// X + Y + Cin on 56 bits, pipelined as the VHDL: in chunks, each chunk summed
// at its stage with the carry of the one below. Pipeline depth 1 cycles
// (FloPoCo's target: Kintex7 at 100 MHz). FloPoCo operator by Bogdan Pasca,
// Florent de Dinechin (2008-2016).
module IntAdder_56_Freq100_uid6 (
  input clk, input ce_1,
  input [55:0] X,
  input [55:0] Y,
  input Cin,
  output [55:0] R
);
  wire [55:0] Rtmp_c1;
  reg [55:0] X_c1;
  reg [55:0] Y_c1;
  assign Rtmp_c1 = X_c1 + Y_c1 + {55'b0, Cin};
  assign R = Rtmp_c1;

  always @(posedge clk) begin
    if (ce_1) begin
      X_c1 <= X;
      Y_c1 <= Y;
    end
  end
endmodule

// The count of leading zeros of X, and X shifted left by it. Pipeline depth 0
// cycles (FloPoCo's target: Kintex7 at 100 MHz). FloPoCo operator by Florent
// de Dinechin, (2007-2020).
module Normalizer_Z_57_57_57_Freq100_uid8 (
  input clk,
  input [56:0] X,
  output [5:0] Count,
  output [56:0] R
);
  wire [56:0] level6_c1;
  wire count5_c1;
  wire [56:0] level5_c1;
  wire count4_c1;
  wire [56:0] level4_c1;
  wire count3_c1;
  wire [56:0] level3_c1;
  wire count2_c1;
  wire [56:0] level2_c1;
  wire count1_c1;
  wire [56:0] level1_c1;
  wire count0_c1;
  wire [56:0] level0_c1;
  wire [5:0] sCount_c1;
  assign level6_c1 = X;
  assign count5_c1 = (level6_c1[56:25] == 32'b0) ? 1'b1 : 1'b0;
  assign level5_c1 = (count5_c1 == 1'b0) ? level6_c1 : {level6_c1[24:0], 32'b0};
  assign count4_c1 = (level5_c1[56:41] == 16'b0) ? 1'b1 : 1'b0;
  assign level4_c1 = (count4_c1 == 1'b0) ? level5_c1 : {level5_c1[40:0], 16'b0};
  assign count3_c1 = (level4_c1[56:49] == 8'b0) ? 1'b1 : 1'b0;
  assign level3_c1 = (count3_c1 == 1'b0) ? level4_c1 : {level4_c1[48:0], 8'b0};
  assign count2_c1 = (level3_c1[56:53] == 4'b0) ? 1'b1 : 1'b0;
  assign level2_c1 = (count2_c1 == 1'b0) ? level3_c1 : {level3_c1[52:0], 4'b0};
  assign count1_c1 = (level2_c1[56:55] == 2'b0) ? 1'b1 : 1'b0;
  assign level1_c1 = (count1_c1 == 1'b0) ? level2_c1 : {level2_c1[54:0], 2'b0};
  assign count0_c1 = (level1_c1[56] == 1'b0) ? 1'b1 : 1'b0;
  assign level0_c1 = (count0_c1 == 1'b0) ? level1_c1 : {level1_c1[55:0], 1'b0};
  assign R = level0_c1;
  assign sCount_c1 = {count5_c1, count4_c1, count3_c1, count2_c1, count1_c1, count0_c1};
  assign Count = sCount_c1;
endmodule

// X + Y + Cin on 66 bits, pipelined as the VHDL: in chunks, each chunk summed
// at its stage with the carry of the one below. Pipeline depth 2 cycles
// (FloPoCo's target: Kintex7 at 100 MHz). FloPoCo operator by Bogdan Pasca,
// Florent de Dinechin (2008-2016).
module IntAdder_66_Freq100_uid11 (
  input clk, input ce_1, input ce_2,
  input [65:0] X,
  input [65:0] Y,
  input Cin,
  output [65:0] R
);
  wire Cin_1_c1;
  reg Cin_1_c2;
  wire [66:0] X_1_c1;
  reg [66:0] X_1_c2;
  wire [66:0] Y_1_c0;
  reg [66:0] Y_1_c1, Y_1_c2;
  wire [66:0] S_1_c2;
  wire [65:0] R_1_c2;
  assign Cin_1_c1 = Cin;
  assign X_1_c1 = {1'b0, X};
  assign Y_1_c0 = {1'b0, Y};
  assign S_1_c2 = X_1_c2 + Y_1_c2 + {66'b0, Cin_1_c2};
  assign R_1_c2 = S_1_c2[65:0];
  assign R = R_1_c2;

  always @(posedge clk) begin
    if (ce_1) begin
      Y_1_c1 <= Y_1_c0;
    end
    if (ce_2) begin
      Cin_1_c2 <= Cin_1_c1;
      X_1_c2 <= X_1_c1;
      Y_1_c2 <= Y_1_c1;
    end
  end
endmodule

// X + Y, rounded to nearest even. Pipeline depth 2 cycles (FloPoCo's target:
// Kintex7 at 100 MHz). FloPoCo operator by Florent de Dinechin, Bogdan Pasca
// (2010-2017).
module FloatingPointAdder_64_9_068000 (
  input clk, input ce_1, input ce_2,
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
  reg EffSub_c1, EffSub_c2;
  wire [5:0] sXsYExnXY_c0;
  wire [3:0] sdExnXY_c0;
  wire [52:0] fracY_c0;
  reg [1:0] excRt_c0, excRt_c1, excRt_c2;
  wire signR_c0;
  reg signR_c1;
  wire shiftedOut_c0;
  wire [5:0] shiftVal_c0;
  wire [54:0] shiftedFracY_c0;
  wire sticky_c0;
  reg sticky_c1;
  wire [55:0] fracYpad_c0;
  wire [55:0] EffSubVector_c0;
  wire [55:0] fracYpadXorOp_c0;
  wire [55:0] fracXpad_c0;
  wire cInSigAdd_c1;
  wire [55:0] fracAddResult_c1;
  wire [56:0] fracSticky_c1;
  wire [5:0] nZerosNew_c1;
  wire [56:0] shiftedFrac_c1;
  wire [11:0] extendedExpInc_c0;
  reg [11:0] extendedExpInc_c1;
  wire [12:0] updatedExp_c1;
  wire eqdiffsign_c1;
  reg eqdiffsign_c2;
  wire [65:0] expFrac_c1;
  wire stk_c1;
  wire rnd_c1;
  wire lsb_c1;
  wire needToRound_c1;
  wire [65:0] RoundedExpFrac_c2;
  wire [1:0] upExc_c2;
  wire [51:0] fracR_c2;
  wire [10:0] expR_c2;
  wire [3:0] exExpExc_c2;
  reg [1:0] excRt2_c2;
  wire [1:0] excR_c2;
  wire signR2_c1;
  reg signR2_c2;
  wire [65:0] computedR_c2;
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
  RightShifterSticky53_by_max_55_Freq100_uid4 RightShifterComponent (
    .clk(clk),
    .S(shiftVal_c0),
    .X(fracY_c0),
    .R(shiftedFracY_c0),
    .Sticky(sticky_c0)
  );
  assign fracYpad_c0 = {1'b0, shiftedFracY_c0};
  assign EffSubVector_c0 = {56{EffSub_c0}};
  assign fracYpadXorOp_c0 = fracYpad_c0 ^ EffSubVector_c0;
  assign fracXpad_c0 = {2'b01, (newX_c0[51:0]), 2'b00};
  assign cInSigAdd_c1 = EffSub_c1 & ~sticky_c1;  // if we subtract and the sticky was one, some of the negated sticky bits would have absorbed this carry
  IntAdder_56_Freq100_uid6 fracAdder (
    .clk(clk), .ce_1(ce_1),
    .Cin(cInSigAdd_c1),
    .X(fracXpad_c0),
    .Y(fracYpadXorOp_c0),
    .R(fracAddResult_c1)
  );
  assign fracSticky_c1 = {fracAddResult_c1, sticky_c1};
  Normalizer_Z_57_57_57_Freq100_uid8 LZCAndShifter (
    .clk(clk),
    .X(fracSticky_c1),
    .Count(nZerosNew_c1),
    .R(shiftedFrac_c1)
  );
  assign extendedExpInc_c0 = ({1'b0, expX_c0}) + {11'b0, 1'b1};
  assign updatedExp_c1 = ({1'b0, extendedExpInc_c1}) - ({7'b0000000, nZerosNew_c1});
  assign eqdiffsign_c1 = (nZerosNew_c1 == 6'b111111) ? 1'b1 : 1'b0;
  assign expFrac_c1 = {updatedExp_c1, shiftedFrac_c1[55:3]};
  assign stk_c1 = (shiftedFrac_c1[2] | shiftedFrac_c1[1]) | shiftedFrac_c1[0];
  assign rnd_c1 = shiftedFrac_c1[3];
  assign lsb_c1 = shiftedFrac_c1[4];
  assign needToRound_c1 = (((rnd_c1 == 1'b1) && (stk_c1 == 1'b1)) || ((rnd_c1 == 1'b1) && (stk_c1 == 1'b0) && (lsb_c1 == 1'b1))) ? 1'b1 : 1'b0;
  IntAdder_66_Freq100_uid11 roundingAdder (
    .clk(clk), .ce_1(ce_1), .ce_2(ce_2),
    .Cin(needToRound_c1),
    .X(expFrac_c1),
    .Y(66'b0),
    .R(RoundedExpFrac_c2)
  );
  // possible update to exception bits
  assign upExc_c2 = RoundedExpFrac_c2[65:64];
  assign fracR_c2 = RoundedExpFrac_c2[52:1];
  assign expR_c2 = RoundedExpFrac_c2[63:53];
  assign exExpExc_c2 = {upExc_c2, excRt_c2};
  always @(*) begin
    case (exExpExc_c2)
      4'b0000, 4'b0100, 4'b1000, 4'b1100, 4'b1001, 4'b1101: excRt2_c2 = 2'b00;
      4'b0001: excRt2_c2 = 2'b01;
      4'b0010, 4'b0110, 4'b1010, 4'b1110, 4'b0101: excRt2_c2 = 2'b10;
      default: excRt2_c2 = 2'b11;
    endcase
  end
  assign excR_c2 = ((eqdiffsign_c2 == 1'b1) && (EffSub_c2 == 1'b1) && !(excRt_c2 == 2'b11)) ? 2'b00 : excRt2_c2;
  assign signR2_c1 = ((eqdiffsign_c1 == 1'b1) && (EffSub_c1 == 1'b1)) ? 1'b0 : signR_c1;
  assign computedR_c2 = {excR_c2, signR2_c2, expR_c2, fracR_c2};
  assign R = computedR_c2;

  always @(posedge clk) begin
    if (ce_1) begin
      EffSub_c1 <= EffSub_c0;
      excRt_c1 <= excRt_c0;
      signR_c1 <= signR_c0;
      sticky_c1 <= sticky_c0;
      extendedExpInc_c1 <= extendedExpInc_c0;
    end
    if (ce_2) begin
      EffSub_c2 <= EffSub_c1;
      excRt_c2 <= excRt_c1;
      eqdiffsign_c2 <= eqdiffsign_c1;
      signR2_c2 <= signR2_c1;
    end
  end
endmodule
