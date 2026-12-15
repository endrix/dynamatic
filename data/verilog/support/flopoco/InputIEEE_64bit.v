`timescale 1ns/1ps
// FloPoCo's conversion of an IEEE-754 64-bit float to FloPoCo's format
// (two exception bits, sign, exponent, fraction) of the VHDL route
// (InputIEEE_64bit, data/vhdl/support/flopoco_ip_cores.vhd), translated to
// Verilog signal for signal. No clock: combinational.
module InputIEEE_64bit (
  input [63:0] X,
  output [65:0] R
);
  wire [10:0] expX = X[62:52];
  wire [51:0] fracX = X[51:0];
  wire sX = X[63];
  wire expZero = (expX == {11{1'b0}});
  wire expInfty = (expX == {11{1'b1}});
  wire fracZero = (fracX == {52{1'b0}});
  wire reprSubNormal = fracX[51];
  // since we have one more exponent value than IEEE (field 0...0, value
  // emin-1), we can represent subnormal numbers whose mantissa field begins
  // with a 1
  wire [51:0] sfracX = (expZero == 1'b1 && reprSubNormal == 1'b1) ? {fracX[50:0], 1'b0} : fracX;
  wire [51:0] fracR = sfracX;
  // copy exponent. This will be OK even for subnormals, zero and infty since
  // in such cases the exn bits will prevail
  wire [10:0] expR = expX;
  wire infinity = expInfty & fracZero;
  wire zero = expZero & ~reprSubNormal;
  wire NaN = expInfty & ~fracZero;
  wire [1:0] exnR = (zero == 1'b1) ? 2'b00 :
                    (infinity == 1'b1) ? 2'b10 :
                    (NaN == 1'b1) ? 2'b11 :
                    2'b01;  // normal number

  assign R = {exnR, sX, expR, fracR};
endmodule
