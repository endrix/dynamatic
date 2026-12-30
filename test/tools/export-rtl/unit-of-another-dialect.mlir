// RUN: rm -rf %t && split-file %s %t
// RUN: export-rtl %t/hw.mlir %t/rtl %t/config.json --dynamatic-path %S/../../.. --hdl vhdl
// RUN: FileCheck %s --input-file=%t/rtl/other_unit_0.vhd

// A unit of another dialect is exported from a configuration given for it, with
// the parameters its lowering put in `hw.parameters`. No width is read off its
// ports, whose shape only its own dialect knows.

// CHECK: other_unit_0: size 2, widths [8,8]

//--- config.json
[
  {
    "name": "other.unit",
    "parameters": [
      { "name": "SIZE", "type": "unsigned", "lb": 1 },
      { "name": "WIDTHS", "type": "string" }
    ],
    "generator": "echo \"$MODULE_NAME: size $SIZE, widths $WIDTHS\" > $OUTPUT_DIR/$MODULE_NAME.vhd"
  }
]

//--- hw.mlir
hw.module @top(in %a : !handshake.channel<i8>, in %b : !handshake.channel<i8>, in %clk : i1, in %rst : i1, out o : !handshake.channel<i16>) {
  %o = hw.instance "u" @other_unit_0(ins0: %a: !handshake.channel<i8>, ins1: %b: !handshake.channel<i8>, clk: %clk: i1, rst: %rst: i1) -> (outs: !handshake.channel<i16>)
  hw.output %o : !handshake.channel<i16>
}
hw.module.extern @other_unit_0(in %ins0 : !handshake.channel<i8>, in %ins1 : !handshake.channel<i8>, in %clk : i1, in %rst : i1, out outs : !handshake.channel<i16>) attributes {hw.name = "other.unit", hw.parameters = {SIZE = 2 : ui32, WIDTHS = "[8,8]"}}
