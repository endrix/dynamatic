`timescale 1ns/1ps
// FloPoCo's 32-bit comparator of the VHDL route (FPComparator_32bit and
// the entity it instantiates, data/vhdl/support/flopoco_ip_cores.vhd),
// translated to Verilog entity for entity and signal for signal. No
// register: clk and ce are the VHDL entity's ports, unread. Operands are
// FloPoCo's format: two exception bits, sign, exponent, fraction.

// X < Y, X = Y and X > Y of unsigned integers.
module IntComparator_31_111_F500_uid8 (
  input clk, input ce,
  input [30:0] X,
  input [30:0] Y,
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

module FPComparator_32bit (
  input clk, input ce,
  input [33:0] X,
  input [33:0] Y,
  output unordered,
  output XltY,
  output XeqY,
  output XgtY,
  output XleY,
  output XgeY
);
  wire [1:0] excX = X[33:32];
  wire [1:0] excY = Y[33:32];
  wire signX = X[31];
  wire signY = Y[31];
  wire [30:0] ExpFracX = X[30:0];
  wire [30:0] ExpFracY = Y[30:0];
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
  IntComparator_31_111_F500_uid8 ExpFracCmp (
    .clk(clk), .ce(ce),
    .X(ExpFracX), .Y(ExpFracY),
    .XeqY(ExpFracXeqExpFracY), .XgtY(ExpFracXgtExpFracY), .XltY(ExpFracXltExpFracY)
  );
  // and now the logic
  wire sameSign = ~(signX ^ signY);
  wire XeqYNum =
       (isZeroX & isZeroY)  // explicitely stated by IEEE 754
     | (isInfX & isInfY & sameSign)  // bizarre but also explicitely stated by IEEE 754
     | (isNormalX & isNormalY & sameSign & ExpFracXeqExpFracY);
  wire XltYNum =  // case enumeration on Y
       ((~(isInfX & positiveX)) & (isInfY & positiveY))
     | ((negativeX | isZeroX) & (isNormalY & positiveY))
     | ((negativeX & ~isZeroX) & isZeroY)
     | (isNormalX & isNormalY & positiveX & positiveY & ExpFracXltExpFracY)
     | (isNormalX & isNormalY & negativeX & negativeY & ExpFracXgtExpFracY)
     | ((isInfX & negativeX) & (~(isInfY & negativeY)));
  wire XgtYNum =  // case enumeration on X
       ((~(isInfY & positiveY)) & (isInfX & positiveX))
     | ((negativeY | isZeroY) & (isNormalX & positiveX))
     | ((negativeY & ~isZeroY) & isZeroX)
     | (isNormalX & isNormalY & positiveY & positiveX & ExpFracXgtExpFracY)
     | (isNormalX & isNormalY & negativeY & negativeX & ExpFracXltExpFracY)
     | ((isInfY & negativeY) & (~(isInfX & negativeX)));
  wire unorderedR = isNaNX | isNaNY;
  wire XltYR = XltYNum & ~unorderedR;
  wire XeqYR = XeqYNum & ~unorderedR;
  wire XgtYR = XgtYNum & ~unorderedR;
  wire XleYR = (XeqYNum | XltYNum) & ~unorderedR;
  wire XgeYR = (XeqYNum | XgtYNum) & ~unorderedR;

  assign unordered = unorderedR;
  assign XltY = XltYR;
  assign XeqY = XeqYR;
  assign XgtY = XgtYR;
  assign XleY = XleYR;
  assign XgeY = XgeYR;
endmodule
