`timescale 1ns/1ps
// FloPoCo's conversion of its format (two exception bits, sign, exponent,
// fraction) to an IEEE-754 64-bit float, of the VHDL route
// (OutputIEEE_64bit, data/vhdl/support/flopoco_ip_cores.vhd), translated to
// Verilog signal for signal. No clock: combinational.
module OutputIEEE_64bit (
  input [65:0] X,
  output [63:0] R
);
  wire [51:0] fracX = X[51:0];
  wire [1:0] exnX = X[65:64];
  wire [10:0] expX = X[62:52];
  wire sX = (exnX == 2'b01 || exnX == 2'b10 || exnX == 2'b00) ? X[63] : 1'b0;
  wire expZero = (expX == {11{1'b0}});
  // since we have one more exponent value than IEEE (field 0...0, value
  // emin-1), we can represent subnormal numbers whose mantissa field begins
  // with a 1
  wire [51:0] fracR =
    (exnX == 2'b00) ? {52{1'b0}} :
    (expZero == 1'b1 && exnX == 2'b01) ? {1'b1, fracX[51:1]} :
    (exnX == 2'b01) ? fracX :
    {{51{1'b0}}, exnX[0]};
  wire [10:0] expR =
    (exnX == 2'b00) ? {11{1'b0}} :
    (exnX == 2'b01) ? expX :
    {11{1'b1}};

  assign R = {sX, expR, fracR};
endmodule
