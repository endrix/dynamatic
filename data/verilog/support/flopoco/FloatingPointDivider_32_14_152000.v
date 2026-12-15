`timescale 1ns/1ps
// FloPoCo's single-precision divider of the VHDL route, 2 stages
// (FloatingPointDivider_32_14_152000 and the entities it instantiates,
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
// digits. Pipeline depth 2 cycles (FloPoCo's target: Kintex7 at 100 MHz).
// FloPoCo operator by Maxime Christ, Florent de Dinechin (2015).
module FloatingPointDivider_32_14_152000 (
  input clk, input ce_1, input ce_2,
  input [33:0] X,
  input [33:0] Y,
  output [33:0] R
);
  wire [23:0] fX_c0;
  wire [23:0] fY_c0;
  wire [9:0] expR0_c0;
  reg [9:0] expR0_c1, expR0_c2;
  wire sR_c0;
  reg sR_c1, sR_c2;
  wire [3:0] exnXY_c0;
  reg [1:0] exnR0_c0, exnR0_c1, exnR0_c2;
  wire [23:0] D_c0;
  reg [23:0] D_c1, D_c2;
  wire [24:0] psX_c0;
  wire [26:0] betaw14_c0;
  wire [8:0] sel14_c0;
  wire [2:0] q14_c0;
  wire [2:0] q14_copy5_c0;
  reg [26:0] absq14D_c0;
  wire [26:0] w13_c0;
  wire [26:0] betaw13_c0;
  wire [8:0] sel13_c0;
  wire [2:0] q13_c0;
  wire [2:0] q13_copy6_c0;
  reg [26:0] absq13D_c0;
  wire [26:0] w12_c0;
  wire [26:0] betaw12_c0;
  wire [8:0] sel12_c0;
  wire [2:0] q12_c0;
  wire [2:0] q12_copy7_c0;
  reg [26:0] absq12D_c0;
  wire [26:0] w11_c0;
  wire [26:0] betaw11_c0;
  wire [8:0] sel11_c0;
  wire [2:0] q11_c0;
  wire [2:0] q11_copy8_c0;
  reg [26:0] absq11D_c0;
  wire [26:0] w10_c0;
  wire [26:0] betaw10_c0;
  wire [8:0] sel10_c0;
  wire [2:0] q10_c0;
  wire [2:0] q10_copy9_c0;
  reg [26:0] absq10D_c0;
  wire [26:0] w9_c0;
  wire [26:0] betaw9_c0;
  reg [26:0] betaw9_c1;
  wire [8:0] sel9_c0;
  wire [2:0] q9_c0;
  reg [2:0] q9_c1;
  wire [2:0] q9_copy10_c0;
  reg [26:0] absq9D_c0, absq9D_c1;
  wire [26:0] w8_c1;
  wire [26:0] betaw8_c1;
  wire [8:0] sel8_c1;
  wire [2:0] q8_c1;
  wire [2:0] q8_copy11_c1;
  reg [26:0] absq8D_c1;
  wire [26:0] w7_c1;
  wire [26:0] betaw7_c1;
  wire [8:0] sel7_c1;
  wire [2:0] q7_c1;
  wire [2:0] q7_copy12_c1;
  reg [26:0] absq7D_c1;
  wire [26:0] w6_c1;
  wire [26:0] betaw6_c1;
  wire [8:0] sel6_c1;
  wire [2:0] q6_c1;
  wire [2:0] q6_copy13_c1;
  reg [26:0] absq6D_c1;
  wire [26:0] w5_c1;
  wire [26:0] betaw5_c1;
  wire [8:0] sel5_c1;
  wire [2:0] q5_c1;
  wire [2:0] q5_copy14_c1;
  reg [26:0] absq5D_c1;
  wire [26:0] w4_c1;
  wire [26:0] betaw4_c1;
  reg [26:0] betaw4_c2;
  wire [8:0] sel4_c1;
  wire [2:0] q4_c1;
  reg [2:0] q4_c2;
  wire [2:0] q4_copy15_c1;
  reg [26:0] absq4D_c1, absq4D_c2;
  wire [26:0] w3_c2;
  wire [26:0] betaw3_c2;
  wire [8:0] sel3_c2;
  wire [2:0] q3_c2;
  wire [2:0] q3_copy16_c2;
  reg [26:0] absq3D_c2;
  wire [26:0] w2_c2;
  wire [26:0] betaw2_c2;
  wire [8:0] sel2_c2;
  wire [2:0] q2_c2;
  wire [2:0] q2_copy17_c2;
  reg [26:0] absq2D_c2;
  wire [26:0] w1_c2;
  wire [26:0] betaw1_c2;
  wire [8:0] sel1_c2;
  wire [2:0] q1_c2;
  wire [2:0] q1_copy18_c2;
  reg [26:0] absq1D_c2;
  wire [26:0] w0_c2;
  wire [24:0] wfinal_c2;
  wire qM0_c2;
  wire [1:0] qP14_c0;
  reg [1:0] qP14_c1, qP14_c2;
  wire [1:0] qM14_c0;
  reg [1:0] qM14_c1, qM14_c2;
  wire [1:0] qP13_c0;
  reg [1:0] qP13_c1, qP13_c2;
  wire [1:0] qM13_c0;
  reg [1:0] qM13_c1, qM13_c2;
  wire [1:0] qP12_c0;
  reg [1:0] qP12_c1, qP12_c2;
  wire [1:0] qM12_c0;
  reg [1:0] qM12_c1, qM12_c2;
  wire [1:0] qP11_c0;
  reg [1:0] qP11_c1, qP11_c2;
  wire [1:0] qM11_c0;
  reg [1:0] qM11_c1, qM11_c2;
  wire [1:0] qP10_c0;
  reg [1:0] qP10_c1, qP10_c2;
  wire [1:0] qM10_c0;
  reg [1:0] qM10_c1, qM10_c2;
  wire [1:0] qP9_c0;
  reg [1:0] qP9_c1, qP9_c2;
  wire [1:0] qM9_c0;
  reg [1:0] qM9_c1, qM9_c2;
  wire [1:0] qP8_c1;
  reg [1:0] qP8_c2;
  wire [1:0] qM8_c1;
  reg [1:0] qM8_c2;
  wire [1:0] qP7_c1;
  reg [1:0] qP7_c2;
  wire [1:0] qM7_c1;
  reg [1:0] qM7_c2;
  wire [1:0] qP6_c1;
  reg [1:0] qP6_c2;
  wire [1:0] qM6_c1;
  reg [1:0] qM6_c2;
  wire [1:0] qP5_c1;
  reg [1:0] qP5_c2;
  wire [1:0] qM5_c1;
  reg [1:0] qM5_c2;
  wire [1:0] qP4_c1;
  reg [1:0] qP4_c2;
  wire [1:0] qM4_c1;
  reg [1:0] qM4_c2;
  wire [1:0] qP3_c2;
  wire [1:0] qM3_c2;
  wire [1:0] qP2_c2;
  wire [1:0] qM2_c2;
  wire [1:0] qP1_c2;
  wire [1:0] qM1_c2;
  wire [27:0] qP_c2;
  wire [27:0] qM_c2;
  wire [27:0] quotient_c2;
  wire [25:0] mR_c2;
  wire [23:0] fRnorm_c2;
  wire round_c2;
  wire [9:0] expR1_c2;
  wire [32:0] expfrac_c2;
  wire [32:0] expfracR_c2;
  wire [1:0] exnR_c2;
  wire [1:0] exnRfinal_c2;
  assign fX_c0 = {1'b1, X[22:0]};
  assign fY_c0 = {1'b1, Y[22:0]};
  // exponent difference, sign and exception combination computed early, to have fewer bits to pipeline
  assign expR0_c0 = ({2'b00, X[30:23]}) - ({2'b00, Y[30:23]});
  assign sR_c0 = X[31] ^ Y[31];
  // early exception handling
  assign exnXY_c0 = {X[33:32], Y[33:32]};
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
  assign betaw14_c0 = {2'b00, psX_c0};
  assign sel14_c0 = {betaw14_c0[26:21], D_c0[22:20]};
  selFunction SelFunctionTable14 (
    .X(sel14_c0),
    .Y(q14_copy5_c0)
  );
  assign q14_c0 = q14_copy5_c0;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q14_c0)
      3'b001, 3'b111: absq14D_c0 = {3'b000, D_c0};
      3'b010, 3'b110: absq14D_c0 = {2'b00, D_c0, 1'b0};
      default: absq14D_c0 = 27'b0;
    endcase
  end
  assign w13_c0 = (q14_c0[2] == 1'b0) ? (betaw14_c0 - absq14D_c0) : (betaw14_c0 + absq14D_c0);
  assign betaw13_c0 = {w13_c0[24:0], 2'b00};  // multiplication by the radix
  assign sel13_c0 = {betaw13_c0[26:21], D_c0[22:20]};
  selFunction SelFunctionTable13 (
    .X(sel13_c0),
    .Y(q13_copy6_c0)
  );
  assign q13_c0 = q13_copy6_c0;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q13_c0)
      3'b001, 3'b111: absq13D_c0 = {3'b000, D_c0};
      3'b010, 3'b110: absq13D_c0 = {2'b00, D_c0, 1'b0};
      default: absq13D_c0 = 27'b0;
    endcase
  end
  assign w12_c0 = (q13_c0[2] == 1'b0) ? (betaw13_c0 - absq13D_c0) : (betaw13_c0 + absq13D_c0);
  assign betaw12_c0 = {w12_c0[24:0], 2'b00};  // multiplication by the radix
  assign sel12_c0 = {betaw12_c0[26:21], D_c0[22:20]};
  selFunction SelFunctionTable12 (
    .X(sel12_c0),
    .Y(q12_copy7_c0)
  );
  assign q12_c0 = q12_copy7_c0;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q12_c0)
      3'b001, 3'b111: absq12D_c0 = {3'b000, D_c0};
      3'b010, 3'b110: absq12D_c0 = {2'b00, D_c0, 1'b0};
      default: absq12D_c0 = 27'b0;
    endcase
  end
  assign w11_c0 = (q12_c0[2] == 1'b0) ? (betaw12_c0 - absq12D_c0) : (betaw12_c0 + absq12D_c0);
  assign betaw11_c0 = {w11_c0[24:0], 2'b00};  // multiplication by the radix
  assign sel11_c0 = {betaw11_c0[26:21], D_c0[22:20]};
  selFunction SelFunctionTable11 (
    .X(sel11_c0),
    .Y(q11_copy8_c0)
  );
  assign q11_c0 = q11_copy8_c0;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q11_c0)
      3'b001, 3'b111: absq11D_c0 = {3'b000, D_c0};
      3'b010, 3'b110: absq11D_c0 = {2'b00, D_c0, 1'b0};
      default: absq11D_c0 = 27'b0;
    endcase
  end
  assign w10_c0 = (q11_c0[2] == 1'b0) ? (betaw11_c0 - absq11D_c0) : (betaw11_c0 + absq11D_c0);
  assign betaw10_c0 = {w10_c0[24:0], 2'b00};  // multiplication by the radix
  assign sel10_c0 = {betaw10_c0[26:21], D_c0[22:20]};
  selFunction SelFunctionTable10 (
    .X(sel10_c0),
    .Y(q10_copy9_c0)
  );
  assign q10_c0 = q10_copy9_c0;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q10_c0)
      3'b001, 3'b111: absq10D_c0 = {3'b000, D_c0};
      3'b010, 3'b110: absq10D_c0 = {2'b00, D_c0, 1'b0};
      default: absq10D_c0 = 27'b0;
    endcase
  end
  assign w9_c0 = (q10_c0[2] == 1'b0) ? (betaw10_c0 - absq10D_c0) : (betaw10_c0 + absq10D_c0);
  assign betaw9_c0 = {w9_c0[24:0], 2'b00};  // multiplication by the radix
  assign sel9_c0 = {betaw9_c0[26:21], D_c0[22:20]};
  selFunction SelFunctionTable9 (
    .X(sel9_c0),
    .Y(q9_copy10_c0)
  );
  assign q9_c0 = q9_copy10_c0;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q9_c0)
      3'b001, 3'b111: absq9D_c0 = {3'b000, D_c0};
      3'b010, 3'b110: absq9D_c0 = {2'b00, D_c0, 1'b0};
      default: absq9D_c0 = 27'b0;
    endcase
  end
  assign w8_c1 = (q9_c1[2] == 1'b0) ? (betaw9_c1 - absq9D_c1) : (betaw9_c1 + absq9D_c1);
  assign betaw8_c1 = {w8_c1[24:0], 2'b00};  // multiplication by the radix
  assign sel8_c1 = {betaw8_c1[26:21], D_c1[22:20]};
  selFunction SelFunctionTable8 (
    .X(sel8_c1),
    .Y(q8_copy11_c1)
  );
  assign q8_c1 = q8_copy11_c1;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q8_c1)
      3'b001, 3'b111: absq8D_c1 = {3'b000, D_c1};
      3'b010, 3'b110: absq8D_c1 = {2'b00, D_c1, 1'b0};
      default: absq8D_c1 = 27'b0;
    endcase
  end
  assign w7_c1 = (q8_c1[2] == 1'b0) ? (betaw8_c1 - absq8D_c1) : (betaw8_c1 + absq8D_c1);
  assign betaw7_c1 = {w7_c1[24:0], 2'b00};  // multiplication by the radix
  assign sel7_c1 = {betaw7_c1[26:21], D_c1[22:20]};
  selFunction SelFunctionTable7 (
    .X(sel7_c1),
    .Y(q7_copy12_c1)
  );
  assign q7_c1 = q7_copy12_c1;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q7_c1)
      3'b001, 3'b111: absq7D_c1 = {3'b000, D_c1};
      3'b010, 3'b110: absq7D_c1 = {2'b00, D_c1, 1'b0};
      default: absq7D_c1 = 27'b0;
    endcase
  end
  assign w6_c1 = (q7_c1[2] == 1'b0) ? (betaw7_c1 - absq7D_c1) : (betaw7_c1 + absq7D_c1);
  assign betaw6_c1 = {w6_c1[24:0], 2'b00};  // multiplication by the radix
  assign sel6_c1 = {betaw6_c1[26:21], D_c1[22:20]};
  selFunction SelFunctionTable6 (
    .X(sel6_c1),
    .Y(q6_copy13_c1)
  );
  assign q6_c1 = q6_copy13_c1;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q6_c1)
      3'b001, 3'b111: absq6D_c1 = {3'b000, D_c1};
      3'b010, 3'b110: absq6D_c1 = {2'b00, D_c1, 1'b0};
      default: absq6D_c1 = 27'b0;
    endcase
  end
  assign w5_c1 = (q6_c1[2] == 1'b0) ? (betaw6_c1 - absq6D_c1) : (betaw6_c1 + absq6D_c1);
  assign betaw5_c1 = {w5_c1[24:0], 2'b00};  // multiplication by the radix
  assign sel5_c1 = {betaw5_c1[26:21], D_c1[22:20]};
  selFunction SelFunctionTable5 (
    .X(sel5_c1),
    .Y(q5_copy14_c1)
  );
  assign q5_c1 = q5_copy14_c1;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q5_c1)
      3'b001, 3'b111: absq5D_c1 = {3'b000, D_c1};
      3'b010, 3'b110: absq5D_c1 = {2'b00, D_c1, 1'b0};
      default: absq5D_c1 = 27'b0;
    endcase
  end
  assign w4_c1 = (q5_c1[2] == 1'b0) ? (betaw5_c1 - absq5D_c1) : (betaw5_c1 + absq5D_c1);
  assign betaw4_c1 = {w4_c1[24:0], 2'b00};  // multiplication by the radix
  assign sel4_c1 = {betaw4_c1[26:21], D_c1[22:20]};
  selFunction SelFunctionTable4 (
    .X(sel4_c1),
    .Y(q4_copy15_c1)
  );
  assign q4_c1 = q4_copy15_c1;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q4_c1)
      3'b001, 3'b111: absq4D_c1 = {3'b000, D_c1};
      3'b010, 3'b110: absq4D_c1 = {2'b00, D_c1, 1'b0};
      default: absq4D_c1 = 27'b0;
    endcase
  end
  assign w3_c2 = (q4_c2[2] == 1'b0) ? (betaw4_c2 - absq4D_c2) : (betaw4_c2 + absq4D_c2);
  assign betaw3_c2 = {w3_c2[24:0], 2'b00};  // multiplication by the radix
  assign sel3_c2 = {betaw3_c2[26:21], D_c2[22:20]};
  selFunction SelFunctionTable3 (
    .X(sel3_c2),
    .Y(q3_copy16_c2)
  );
  assign q3_c2 = q3_copy16_c2;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q3_c2)
      3'b001, 3'b111: absq3D_c2 = {3'b000, D_c2};
      3'b010, 3'b110: absq3D_c2 = {2'b00, D_c2, 1'b0};
      default: absq3D_c2 = 27'b0;
    endcase
  end
  assign w2_c2 = (q3_c2[2] == 1'b0) ? (betaw3_c2 - absq3D_c2) : (betaw3_c2 + absq3D_c2);
  assign betaw2_c2 = {w2_c2[24:0], 2'b00};  // multiplication by the radix
  assign sel2_c2 = {betaw2_c2[26:21], D_c2[22:20]};
  selFunction SelFunctionTable2 (
    .X(sel2_c2),
    .Y(q2_copy17_c2)
  );
  assign q2_c2 = q2_copy17_c2;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q2_c2)
      3'b001, 3'b111: absq2D_c2 = {3'b000, D_c2};
      3'b010, 3'b110: absq2D_c2 = {2'b00, D_c2, 1'b0};
      default: absq2D_c2 = 27'b0;
    endcase
  end
  assign w1_c2 = (q2_c2[2] == 1'b0) ? (betaw2_c2 - absq2D_c2) : (betaw2_c2 + absq2D_c2);
  assign betaw1_c2 = {w1_c2[24:0], 2'b00};  // multiplication by the radix
  assign sel1_c2 = {betaw1_c2[26:21], D_c2[22:20]};
  selFunction SelFunctionTable1 (
    .X(sel1_c2),
    .Y(q1_copy18_c2)
  );
  assign q1_c2 = q1_copy18_c2;  // output copy to hold a pipeline register if needed
  // mult by 0
  always @(*) begin
    case (q1_c2)
      3'b001, 3'b111: absq1D_c2 = {3'b000, D_c2};
      3'b010, 3'b110: absq1D_c2 = {2'b00, D_c2, 1'b0};
      default: absq1D_c2 = 27'b0;
    endcase
  end
  assign w0_c2 = (q1_c2[2] == 1'b0) ? (betaw1_c2 - absq1D_c2) : (betaw1_c2 + absq1D_c2);
  assign wfinal_c2 = w0_c2[24:0];
  assign qM0_c2 = wfinal_c2[24];  // rounding bit is the sign of the remainder
  assign qP14_c0 = q14_c0[1:0];
  assign qM14_c0 = {q14_c0[2], 1'b0};
  assign qP13_c0 = q13_c0[1:0];
  assign qM13_c0 = {q13_c0[2], 1'b0};
  assign qP12_c0 = q12_c0[1:0];
  assign qM12_c0 = {q12_c0[2], 1'b0};
  assign qP11_c0 = q11_c0[1:0];
  assign qM11_c0 = {q11_c0[2], 1'b0};
  assign qP10_c0 = q10_c0[1:0];
  assign qM10_c0 = {q10_c0[2], 1'b0};
  assign qP9_c0 = q9_c0[1:0];
  assign qM9_c0 = {q9_c0[2], 1'b0};
  assign qP8_c1 = q8_c1[1:0];
  assign qM8_c1 = {q8_c1[2], 1'b0};
  assign qP7_c1 = q7_c1[1:0];
  assign qM7_c1 = {q7_c1[2], 1'b0};
  assign qP6_c1 = q6_c1[1:0];
  assign qM6_c1 = {q6_c1[2], 1'b0};
  assign qP5_c1 = q5_c1[1:0];
  assign qM5_c1 = {q5_c1[2], 1'b0};
  assign qP4_c1 = q4_c1[1:0];
  assign qM4_c1 = {q4_c1[2], 1'b0};
  assign qP3_c2 = q3_c2[1:0];
  assign qM3_c2 = {q3_c2[2], 1'b0};
  assign qP2_c2 = q2_c2[1:0];
  assign qM2_c2 = {q2_c2[2], 1'b0};
  assign qP1_c2 = q1_c2[1:0];
  assign qM1_c2 = {q1_c2[2], 1'b0};
  assign qP_c2 = {qP14_c2, qP13_c2, qP12_c2, qP11_c2, qP10_c2, qP9_c2, qP8_c2, qP7_c2, qP6_c2, qP5_c2, qP4_c2, qP3_c2, qP2_c2, qP1_c2};
  assign qM_c2 = {qM14_c2[0], qM13_c2, qM12_c2, qM11_c2, qM10_c2, qM9_c2, qM8_c2, qM7_c2, qM6_c2, qM5_c2, qM4_c2, qM3_c2, qM2_c2, qM1_c2, qM0_c2};
  assign quotient_c2 = qP_c2 - qM_c2;
  // We need a mR in (0, -wf-2) format: 1+wF fraction bits, 1 round bit, and 1 guard bit for the normalisation,
  // quotient is the truncation of the exact quotient to at least 2^(-wF-2) bits
  // now discarding its possible known MSB zeroes, and dropping the possible extra LSB bit (due to radix 4)
  assign mR_c2 = quotient_c2[26:1];
  // normalisation
  assign fRnorm_c2 = (mR_c2[25] == 1'b1) ? mR_c2[24:1] : mR_c2[23:0];  // now fRnorm is a (-1, -wF-1) fraction
  assign round_c2 = fRnorm_c2[0];
  assign expR1_c2 = expR0_c2 + ({3'b000, {6{1'b1}}, mR_c2[25]});  // add back bias
  // final rounding
  assign expfrac_c2 = {expR1_c2, fRnorm_c2[23:1]};
  assign expfracR_c2 = expfrac_c2 + ({32'b0, round_c2});
  assign exnR_c2 = (expfracR_c2[32] == 1'b1) ? 2'b00 : (expfracR_c2[32:31] == 2'b01) ? 2'b10 : 2'b01;  // 00, normal case
  assign exnRfinal_c2 = (exnR0_c2 == 2'b01) ? exnR_c2 : exnR0_c2;
  assign R = {exnRfinal_c2, sR_c2, expfracR_c2[30:0]};

  always @(posedge clk) begin
    if (ce_1) begin
      expR0_c1 <= expR0_c0;
      sR_c1 <= sR_c0;
      exnR0_c1 <= exnR0_c0;
      D_c1 <= D_c0;
      betaw9_c1 <= betaw9_c0;
      q9_c1 <= q9_c0;
      absq9D_c1 <= absq9D_c0;
      qP14_c1 <= qP14_c0;
      qM14_c1 <= qM14_c0;
      qP13_c1 <= qP13_c0;
      qM13_c1 <= qM13_c0;
      qP12_c1 <= qP12_c0;
      qM12_c1 <= qM12_c0;
      qP11_c1 <= qP11_c0;
      qM11_c1 <= qM11_c0;
      qP10_c1 <= qP10_c0;
      qM10_c1 <= qM10_c0;
      qP9_c1 <= qP9_c0;
      qM9_c1 <= qM9_c0;
    end
    if (ce_2) begin
      expR0_c2 <= expR0_c1;
      sR_c2 <= sR_c1;
      exnR0_c2 <= exnR0_c1;
      D_c2 <= D_c1;
      betaw4_c2 <= betaw4_c1;
      q4_c2 <= q4_c1;
      absq4D_c2 <= absq4D_c1;
      qP14_c2 <= qP14_c1;
      qM14_c2 <= qM14_c1;
      qP13_c2 <= qP13_c1;
      qM13_c2 <= qM13_c1;
      qP12_c2 <= qP12_c1;
      qM12_c2 <= qM12_c1;
      qP11_c2 <= qP11_c1;
      qM11_c2 <= qM11_c1;
      qP10_c2 <= qP10_c1;
      qM10_c2 <= qM10_c1;
      qP9_c2 <= qP9_c1;
      qM9_c2 <= qM9_c1;
      qP8_c2 <= qP8_c1;
      qM8_c2 <= qM8_c1;
      qP7_c2 <= qP7_c1;
      qM7_c2 <= qM7_c1;
      qP6_c2 <= qP6_c1;
      qM6_c2 <= qM6_c1;
      qP5_c2 <= qP5_c1;
      qM5_c2 <= qM5_c1;
      qP4_c2 <= qP4_c1;
      qM4_c2 <= qM4_c1;
    end
  end
endmodule
