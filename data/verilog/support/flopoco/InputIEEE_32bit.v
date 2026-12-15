`timescale 1ns/1ps
// FloPoCo's conversion of an IEEE-754 32-bit float to FloPoCo's format
// (two exception bits, sign, exponent, fraction) of the VHDL route
// (InputIEEE_32bit, data/vhdl/support/flopoco_ip_cores.vhd), translated to
// Verilog signal for signal. No clock: combinational.
module InputIEEE_32bit (
  input [31:0] X,
  output [33:0] R
);
  wire [7:0] expX = X[30:23];
  wire [22:0] fracX = X[22:0];
  wire sX = X[31];
  wire expZero = (expX == {8{1'b0}});
  wire expInfty = (expX == {8{1'b1}});
  wire fracZero = (fracX == {23{1'b0}});
  wire reprSubNormal = fracX[22];
  // since we have one more exponent value than IEEE (field 0...0, value
  // emin-1), we can represent subnormal numbers whose mantissa field begins
  // with a 1
  wire [22:0] sfracX = (expZero == 1'b1 && reprSubNormal == 1'b1) ? {fracX[21:0], 1'b0} : fracX;
  wire [22:0] fracR = sfracX;
  // copy exponent. This will be OK even for subnormals, zero and infty since
  // in such cases the exn bits will prevail
  wire [7:0] expR = expX;
  wire infinity = expInfty & fracZero;
  wire zero = expZero & ~reprSubNormal;
  wire NaN = expInfty & ~fracZero;
  wire [1:0] exnR = (zero == 1'b1) ? 2'b00 :
                    (infinity == 1'b1) ? 2'b10 :
                    (NaN == 1'b1) ? 2'b11 :
                    2'b01;  // normal number

  assign R = {exnR, sX, expR, fracR};
endmodule
