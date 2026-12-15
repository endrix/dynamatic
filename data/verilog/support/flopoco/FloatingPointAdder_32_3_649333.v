`timescale 1ns/1ps
// FloPoCo's single-precision adder of the VHDL route (FloatingPointAdder_32_3_649333
// and the four entities it instantiates, data/vhdl/support/flopoco_ip_cores.vhd),
// translated to Verilog entity for entity and signal for signal: a signal
// name's _cN is its pipeline stage, a register of stage N takes its _c(N-1)
// value under ce_N, and no register is reset (as in the VHDL). Operands and
// result are FloPoCo's format: two exception bits, sign, exponent, fraction.

// Right shift of X by S, at most 26 places, with the sticky bit of what is
// shifted out.
module RightShifterSticky24_by_max_26_Freq300_uid4 (
  input clk, input ce_1, input ce_2,
  input [23:0] X,
  input [4:0] S,
  output [25:0] R,
  output Sticky
);
  wire [4:0] ps_c0 = S;
  reg [4:0] ps_c1, ps_c2;
  wire [25:0] Xpadded_c0 = {X, 2'b00};
  wire [25:0] level5_c0 = Xpadded_c0;
  reg [25:0] level5_c1;
  wire [25:0] level4_c0 = (ps_c0[4] == 1'b0) ? level5_c0 : {16'b0, level5_c0[25:16]};
  reg [25:0] level4_c1;
  wire stk4_c1 = (level5_c1[15:0] != 16'b0) && (ps_c1[4] == 1'b1);
  wire stk3_c1 = ((level4_c1[7:0] != 8'b0) && (ps_c1[3] == 1'b1)) || stk4_c1;
  wire [25:0] level3_c1 = (ps_c1[3] == 1'b0) ? level4_c1 : {8'b0, level4_c1[25:8]};
  wire stk2_c1 = ((level3_c1[3:0] != 4'b0) && (ps_c1[2] == 1'b1)) || stk3_c1;
  reg stk2_c2;
  wire [25:0] level2_c1 = (ps_c1[2] == 1'b0) ? level3_c1 : {4'b0, level3_c1[25:4]};
  reg [25:0] level2_c2;
  wire stk1_c2 = ((level2_c2[1:0] != 2'b0) && (ps_c2[1] == 1'b1)) || stk2_c2;
  wire [25:0] level1_c1 = (ps_c1[1] == 1'b0) ? level2_c1 : {2'b0, level2_c1[25:2]};
  reg [25:0] level1_c2;
  wire stk0_c2 = ((level1_c2[0] != 1'b0) && (ps_c2[0] == 1'b1)) || stk1_c2;
  wire [25:0] level0_c1 = (ps_c1[0] == 1'b0) ? level1_c1 : {1'b0, level1_c1[25:1]};

  always @(posedge clk) begin
    if (ce_1) begin
      ps_c1 <= ps_c0;
      level5_c1 <= level5_c0;
      level4_c1 <= level4_c0;
    end
    if (ce_2) begin
      ps_c2 <= ps_c1;
      stk2_c2 <= stk2_c1;
      level2_c2 <= level2_c1;
      level1_c2 <= level1_c1;
    end
  end

  assign R = level0_c1;
  assign Sticky = stk0_c2;
endmodule

// X + Y + Cin, X taken at stage 0, Y at stage 1, Cin at stage 2, the sum at
// stage 3.
module IntAdder_27_Freq300_uid6 (
  input clk, input ce_1, input ce_2, input ce_3,
  input [26:0] X,
  input [26:0] Y,
  input Cin,
  output [26:0] R
);
  wire Cin_1_c2 = Cin;
  reg Cin_1_c3;
  wire [27:0] X_1_c0 = {1'b0, X};
  reg [27:0] X_1_c1, X_1_c2, X_1_c3;
  wire [27:0] Y_1_c1 = {1'b0, Y};
  reg [27:0] Y_1_c2, Y_1_c3;
  wire [27:0] S_1_c3 = X_1_c3 + Y_1_c3 + {27'b0, Cin_1_c3};
  wire [26:0] R_1_c3 = S_1_c3[26:0];

  always @(posedge clk) begin
    if (ce_1) begin
      X_1_c1 <= X_1_c0;
    end
    if (ce_2) begin
      X_1_c2 <= X_1_c1;
      Y_1_c2 <= Y_1_c1;
    end
    if (ce_3) begin
      Cin_1_c3 <= Cin_1_c2;
      X_1_c3 <= X_1_c2;
      Y_1_c3 <= Y_1_c2;
    end
  end

  assign R = R_1_c3;
endmodule

// Leading-zero count of X (at stage 3) and X shifted left by it (at stage 5).
module Normalizer_Z_28_28_28_Freq300_uid8 (
  input clk, input ce_4, input ce_5,
  input [27:0] X,
  output [4:0] Count,
  output [27:0] R
);
  wire [27:0] level5_c3 = X;
  wire count4_c3 = (level5_c3[27:12] == 16'b0);
  reg count4_c4;
  wire [27:0] level4_c3 = (count4_c3 == 1'b0) ? level5_c3 : {level5_c3[11:0], 16'b0};
  reg [27:0] level4_c4;
  wire count3_c3 = (level4_c3[27:20] == 8'b0);
  reg count3_c4;
  wire [27:0] level3_c4 = (count3_c4 == 1'b0) ? level4_c4 : {level4_c4[19:0], 8'b0};
  wire count2_c4 = (level3_c4[27:24] == 4'b0);
  wire [27:0] level2_c4 = (count2_c4 == 1'b0) ? level3_c4 : {level3_c4[23:0], 4'b0};
  wire count1_c4 = (level2_c4[27:26] == 2'b0);
  wire [27:0] level1_c4 = (count1_c4 == 1'b0) ? level2_c4 : {level2_c4[25:0], 2'b0};
  reg [27:0] level1_c5;
  wire count0_c4 = (level1_c4[27] == 1'b0);
  reg count0_c5;
  wire [27:0] level0_c5 = (count0_c5 == 1'b0) ? level1_c5 : {level1_c5[26:0], 1'b0};
  wire [4:0] sCount_c4 = {count4_c4, count3_c4, count2_c4, count1_c4, count0_c4};

  always @(posedge clk) begin
    if (ce_4) begin
      count4_c4 <= count4_c3;
      level4_c4 <= level4_c3;
      count3_c4 <= count3_c3;
    end
    if (ce_5) begin
      level1_c5 <= level1_c4;
      count0_c5 <= count0_c4;
    end
  end

  assign R = level0_c5;
  assign Count = sCount_c4;
endmodule

// X + Y + Cin, X and Cin taken at stage 5, Y at stage 0.
module IntAdder_34_Freq300_uid11 (
  input clk, input ce_1, input ce_2, input ce_3, input ce_4, input ce_5,
  input [33:0] X,
  input [33:0] Y,
  input Cin,
  output [33:0] R
);
  reg [33:0] Y_c1, Y_c2, Y_c3, Y_c4, Y_c5;
  wire [33:0] Rtmp_c5 = X + Y_c5 + {33'b0, Cin};

  always @(posedge clk) begin
    if (ce_1) Y_c1 <= Y;
    if (ce_2) Y_c2 <= Y_c1;
    if (ce_3) Y_c3 <= Y_c2;
    if (ce_4) Y_c4 <= Y_c3;
    if (ce_5) Y_c5 <= Y_c4;
  end

  assign R = Rtmp_c5;
endmodule

// X + Y, rounded to nearest even, in six stages.
module FloatingPointAdder_32_3_649333 (
  input clk, input ce_1, input ce_2, input ce_3, input ce_4, input ce_5, input ce_6,
  input [33:0] X,
  input [33:0] Y,
  output [33:0] R
);
  wire [32:0] excExpFracX_c0 = {X[33:32], X[30:0]};
  wire [32:0] excExpFracY_c0 = {Y[33:32], Y[30:0]};
  wire swap_c0 = (excExpFracX_c0 < excExpFracY_c0);
  // exponent difference
  wire [7:0] eXmeY_c0 = X[30:23] - Y[30:23];
  wire [7:0] eYmeX_c0 = Y[30:23] - X[30:23];
  wire [7:0] expDiff_c0 = (swap_c0 == 1'b0) ? eXmeY_c0 : eYmeX_c0;
  // input swap so that |X|>|Y|
  wire [33:0] newX_c0 = (swap_c0 == 1'b0) ? X : Y;
  wire [33:0] newY_c0 = (swap_c0 == 1'b0) ? Y : X;
  // now we decompose the inputs into their sign, exponent, fraction
  wire [7:0] expX_c0 = newX_c0[30:23];
  wire [1:0] excX_c0 = newX_c0[33:32];
  wire [1:0] excY_c0 = newY_c0[33:32];
  wire signX_c0 = newX_c0[31];
  wire signY_c0 = newY_c0[31];
  wire EffSub_c0 = signX_c0 ^ signY_c0;
  reg EffSub_c1, EffSub_c2, EffSub_c3, EffSub_c4, EffSub_c5, EffSub_c6;
  wire [5:0] sXsYExnXY_c0 = {signX_c0, signY_c0, excX_c0, excY_c0};
  wire [23:0] fracY_c0 = (excY_c0 == 2'b00) ? 24'b0 : {1'b1, newY_c0[22:0]};
  // exception management logic
  reg [1:0] excRt_c0;
  always @(*) begin
    case (sXsYExnXY_c0)
      6'b000000, 6'b010000, 6'b100000, 6'b110000:
        excRt_c0 = 2'b00;
      6'b000101, 6'b010101, 6'b100101, 6'b110101, 6'b000100, 6'b010100,
      6'b100100, 6'b110100, 6'b000001, 6'b010001, 6'b100001, 6'b110001:
        excRt_c0 = 2'b01;
      6'b111010, 6'b001010, 6'b001000, 6'b011000, 6'b101000, 6'b111000,
      6'b000010, 6'b010010, 6'b100010, 6'b110010, 6'b001001, 6'b011001,
      6'b101001, 6'b111001, 6'b000110, 6'b010110, 6'b100110, 6'b110110:
        excRt_c0 = 2'b10;
      default:
        excRt_c0 = 2'b11;
    endcase
  end
  reg [1:0] excRt_c1, excRt_c2, excRt_c3, excRt_c4, excRt_c5, excRt_c6;
  wire signR_c0 = (sXsYExnXY_c0 == 6'b100000 || sXsYExnXY_c0 == 6'b010000) ? 1'b0 : signX_c0;
  reg signR_c1, signR_c2, signR_c3, signR_c4, signR_c5;
  wire shiftedOut_c0 = (expDiff_c0 > 8'd25);
  wire [4:0] shiftVal_c0 = (shiftedOut_c0 == 1'b0) ? expDiff_c0[4:0] : 5'd26;
  wire [25:0] shiftedFracY_c1;
  wire sticky_c2;
  reg sticky_c3;
  RightShifterSticky24_by_max_26_Freq300_uid4 RightShifterComponent (
    .clk(clk), .ce_1(ce_1), .ce_2(ce_2),
    .S(shiftVal_c0), .X(fracY_c0), .R(shiftedFracY_c1), .Sticky(sticky_c2)
  );
  wire [26:0] fracYpad_c1 = {1'b0, shiftedFracY_c1};
  wire [26:0] EffSubVector_c0 = {27{EffSub_c0}};
  reg [26:0] EffSubVector_c1;
  wire [26:0] fracYpadXorOp_c1 = fracYpad_c1 ^ EffSubVector_c1;
  wire [26:0] fracXpad_c0 = {2'b01, newX_c0[22:0], 2'b00};
  // if we subtract and the sticky was one, some of the negated sticky bits
  // would have absorbed this carry
  wire cInSigAdd_c2 = EffSub_c2 & ~sticky_c2;
  wire [26:0] fracAddResult_c3;
  IntAdder_27_Freq300_uid6 fracAdder (
    .clk(clk), .ce_1(ce_1), .ce_2(ce_2), .ce_3(ce_3),
    .Cin(cInSigAdd_c2), .X(fracXpad_c0), .Y(fracYpadXorOp_c1), .R(fracAddResult_c3)
  );
  wire [27:0] fracSticky_c3 = {fracAddResult_c3, sticky_c3};
  wire [4:0] nZerosNew_c4;
  reg [4:0] nZerosNew_c5;
  wire [27:0] shiftedFrac_c5;
  Normalizer_Z_28_28_28_Freq300_uid8 LZCAndShifter (
    .clk(clk), .ce_4(ce_4), .ce_5(ce_5),
    .X(fracSticky_c3), .Count(nZerosNew_c4), .R(shiftedFrac_c5)
  );
  wire [8:0] extendedExpInc_c0 = {1'b0, expX_c0} + 1'b1;
  reg [8:0] extendedExpInc_c1, extendedExpInc_c2, extendedExpInc_c3, extendedExpInc_c4, extendedExpInc_c5;
  wire [9:0] updatedExp_c5 = {1'b0, extendedExpInc_c5} - {5'b00000, nZerosNew_c5};
  wire eqdiffsign_c4 = (nZerosNew_c4 == 5'b11111);
  reg eqdiffsign_c5, eqdiffsign_c6;
  wire [33:0] expFrac_c5 = {updatedExp_c5, shiftedFrac_c5[26:3]};
  wire stk_c5 = shiftedFrac_c5[2] | shiftedFrac_c5[1] | shiftedFrac_c5[0];
  wire rnd_c5 = shiftedFrac_c5[3];
  wire lsb_c5 = shiftedFrac_c5[4];
  wire needToRound_c5 = (rnd_c5 & stk_c5) | (rnd_c5 & ~stk_c5 & lsb_c5);
  wire [33:0] RoundedExpFrac_c5;
  IntAdder_34_Freq300_uid11 roundingAdder (
    .clk(clk), .ce_1(ce_1), .ce_2(ce_2), .ce_3(ce_3), .ce_4(ce_4), .ce_5(ce_5),
    .Cin(needToRound_c5), .X(expFrac_c5), .Y(34'b0), .R(RoundedExpFrac_c5)
  );
  // possible update to exception bits
  wire [1:0] upExc_c5 = RoundedExpFrac_c5[33:32];
  wire [22:0] fracR_c5 = RoundedExpFrac_c5[23:1];
  reg [22:0] fracR_c6;
  wire [7:0] expR_c5 = RoundedExpFrac_c5[31:24];
  reg [7:0] expR_c6;
  wire [3:0] exExpExc_c5 = {upExc_c5, excRt_c5};
  reg [1:0] excRt2_c5;
  always @(*) begin
    case (exExpExc_c5)
      4'b0000, 4'b0100, 4'b1000, 4'b1100, 4'b1001, 4'b1101: excRt2_c5 = 2'b00;
      4'b0001: excRt2_c5 = 2'b01;
      4'b0010, 4'b0110, 4'b1010, 4'b1110, 4'b0101: excRt2_c5 = 2'b10;
      default: excRt2_c5 = 2'b11;
    endcase
  end
  reg [1:0] excRt2_c6;
  wire [1:0] excR_c6 = (eqdiffsign_c6 & EffSub_c6 & ~(excRt_c6 == 2'b11)) ? 2'b00 : excRt2_c6;
  wire signR2_c5 = (eqdiffsign_c5 & EffSub_c5) ? 1'b0 : signR_c5;
  reg signR2_c6;
  wire [33:0] computedR_c6 = {excR_c6, signR2_c6, expR_c6, fracR_c6};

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
      sticky_c3 <= sticky_c2;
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
      nZerosNew_c5 <= nZerosNew_c4;
      extendedExpInc_c5 <= extendedExpInc_c4;
      eqdiffsign_c5 <= eqdiffsign_c4;
    end
    if (ce_6) begin
      EffSub_c6 <= EffSub_c5;
      excRt_c6 <= excRt_c5;
      eqdiffsign_c6 <= eqdiffsign_c5;
      fracR_c6 <= fracR_c5;
      expR_c6 <= expR_c5;
      excRt2_c6 <= excRt2_c5;
      signR2_c6 <= signR2_c5;
    end
  end

  assign R = computedR_c6;
endmodule
