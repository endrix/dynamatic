`timescale 1ns/1ps
// FloPoCo's conversion of its format (two exception bits, sign, exponent,
// fraction) to an IEEE-754 32-bit float, of the VHDL route
// (OutputIEEE_32bit, data/vhdl/support/flopoco_ip_cores.vhd), translated to
// Verilog signal for signal. No clock: combinational.
module OutputIEEE_32bit (
  input [33:0] X,
  output [31:0] R
);
  wire [22:0] fracX = X[22:0];
  wire [1:0] exnX = X[33:32];
  wire [7:0] expX = X[30:23];
  wire sX = (exnX == 2'b01 || exnX == 2'b10 || exnX == 2'b00) ? X[31] : 1'b0;
  wire expZero = (expX == {8{1'b0}});
  // since we have one more exponent value than IEEE (field 0...0, value
  // emin-1), we can represent subnormal numbers whose mantissa field begins
  // with a 1
  wire [22:0] fracR =
    (exnX == 2'b00) ? {23{1'b0}} :
    (expZero == 1'b1 && exnX == 2'b01) ? {1'b1, fracX[22:1]} :
    (exnX == 2'b01) ? fracX :
    {{22{1'b0}}, exnX[0]};
  wire [7:0] expR =
    (exnX == 2'b00) ? {8{1'b0}} :
    (exnX == 2'b01) ? expX :
    {8{1'b1}};

  assign R = {sX, expR, fracR};
endmodule
