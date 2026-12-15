`timescale 1ns/1ps
// FloPoCo's 64-bit comparator of the VHDL route (FPComparator_64bit and
// the entity it instantiates, data/vhdl/support/flopoco_ip_cores.vhd),
// translated to Verilog entity for entity and signal for signal; a
// signal name's _d1 is the register of that signal under ce, not reset (as
// in the VHDL). Operands are FloPoCo's format: two exception bits, sign,
// exponent, fraction.

// X < Y, X = Y and X > Y of unsigned integers.
module IntComparator_63_111_F500_uid4 (
  input clk, input ce,
  input [62:0] X,
  input [62:0] Y,
  output XltY,
  output XeqY,
  output XgtY
);
  wire XltYi = (X < Y);
  wire XeqYi = (X == Y);
  wire XgtYi = ~(XeqYi | XltYi);

  assign XltY = XltYi;
  assign XeqY = XeqYi;
  assign XgtY = XgtYi;
endmodule

module FPComparator_64bit (
  input clk, input ce,
  input [65:0] X,
  input [65:0] Y,
  output unordered,
  output XltY,
  output XeqY,
  output XgtY,
  output XleY,
  output XgeY
);
  wire [1:0] excX = X[65:64];
  wire [1:0] excY = Y[65:64];
  wire signX = X[63];
  wire signY = Y[63];
  wire [62:0] ExpFracX = X[62:0];
  wire [62:0] ExpFracY = Y[62:0];
  // Comparing (as integers) excX & ExpFracX with excY & ExpFracY would almost
  // work since indeed inf>normal>0. However we wouldn't capture infinity
  // equality in cases when the infinities have different ExpFracs (who
  // knows)... Besides, expliciting the isXXX bits will help factoring code
  // with a comparator for IEEE format (some day)
  wire isZeroX = (excX == 2'b00);
  wire isZeroY = (excY == 2'b00);
  wire isNormalX = (excX == 2'b01);
  wire isNormalY = (excY == 2'b01);
  wire isInfX = (excX == 2'b10);
  wire isInfY = (excY == 2'b10);
  wire isNaNX = (excX == 2'b11);
  wire isNaNY = (excY == 2'b11);
  // just for readability of the formulae below
  wire negativeX = signX;
  wire positiveX = ~signX;
  wire negativeY = signY;
  wire positiveY = ~signY;
  // expfrac comparisons
  wire ExpFracXeqExpFracY, ExpFracXltExpFracY, ExpFracXgtExpFracY;
  IntComparator_63_111_F500_uid4 ExpFracCmp (
    .clk(clk), .ce(ce),
    .X(ExpFracX), .Y(ExpFracY),
    .XeqY(ExpFracXeqExpFracY), .XgtY(ExpFracXgtExpFracY), .XltY(ExpFracXltExpFracY)
  );
  reg isZeroX_d1, isZeroY_d1, isNormalX_d1, isNormalY_d1, isInfX_d1, isInfY_d1;
  reg negativeX_d1, positiveX_d1, negativeY_d1, positiveY_d1;
  reg ExpFracXltExpFracY_d1, ExpFracXgtExpFracY_d1;
  // and now the logic
  wire sameSign = ~(signX ^ signY);
  wire XeqYNum =
       (isZeroX & isZeroY)  // explicitely stated by IEEE 754
     | (isInfX & isInfY & sameSign)  // bizarre but also explicitely stated by IEEE 754
     | (isNormalX & isNormalY & sameSign & ExpFracXeqExpFracY);
  reg XeqYNum_d1;
  wire XltYNum =  // case enumeration on Y
       ((~(isInfX_d1 & positiveX_d1)) & (isInfY_d1 & positiveY_d1))
     | ((negativeX_d1 | isZeroX_d1) & (isNormalY_d1 & positiveY_d1))
     | ((negativeX_d1 & ~isZeroX_d1) & isZeroY_d1)
     | (isNormalX_d1 & isNormalY_d1 & positiveX_d1 & positiveY_d1 & ExpFracXltExpFracY_d1)
     | (isNormalX_d1 & isNormalY_d1 & negativeX_d1 & negativeY_d1 & ExpFracXgtExpFracY_d1)
     | ((isInfX_d1 & negativeX_d1) & (~(isInfY_d1 & negativeY_d1)));
  wire XgtYNum =  // case enumeration on X
       ((~(isInfY_d1 & positiveY_d1)) & (isInfX_d1 & positiveX_d1))
     | ((negativeY_d1 | isZeroY_d1) & (isNormalX_d1 & positiveX_d1))
     | ((negativeY_d1 & ~isZeroY_d1) & isZeroX_d1)
     | (isNormalX_d1 & isNormalY_d1 & positiveY_d1 & positiveX_d1 & ExpFracXgtExpFracY_d1)
     | (isNormalX_d1 & isNormalY_d1 & negativeY_d1 & negativeX_d1 & ExpFracXltExpFracY_d1)
     | ((isInfY_d1 & negativeY_d1) & (~(isInfX_d1 & negativeX_d1)));
  wire unorderedR = isNaNX | isNaNY;
  reg unorderedR_d1;
  wire XltYR = XltYNum & ~unorderedR_d1;
  wire XeqYR = XeqYNum & ~unorderedR;
  wire XgtYR = XgtYNum & ~unorderedR_d1;
  wire XleYR = (XeqYNum_d1 | XltYNum) & ~unorderedR_d1;
  wire XgeYR = (XeqYNum_d1 | XgtYNum) & ~unorderedR_d1;

  always @(posedge clk) begin
    if (ce) begin
      isZeroX_d1 <= isZeroX;
      isZeroY_d1 <= isZeroY;
      isNormalX_d1 <= isNormalX;
      isNormalY_d1 <= isNormalY;
      isInfX_d1 <= isInfX;
      isInfY_d1 <= isInfY;
      negativeX_d1 <= negativeX;
      positiveX_d1 <= positiveX;
      negativeY_d1 <= negativeY;
      positiveY_d1 <= positiveY;
      ExpFracXltExpFracY_d1 <= ExpFracXltExpFracY;
      ExpFracXgtExpFracY_d1 <= ExpFracXgtExpFracY;
      XeqYNum_d1 <= XeqYNum;
      unorderedR_d1 <= unorderedR;
    end
  end

  assign unordered = unorderedR;
  assign XltY = XltYR;
  assign XeqY = XeqYR;
  assign XgtY = XgtYR;
  assign XleY = XleYR;
  assign XgeY = XgeYR;
endmodule
