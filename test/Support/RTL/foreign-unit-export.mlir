// RUN: rm -rf %t && mkdir -p %t
// RUN: export-rtl %s %t/vhdl %dynamatic_src_root/data/rtl-config-vhdl.json %S/Inputs/foreign-unit.json --dynamatic-path %dynamatic_src_root --hdl vhdl
// RUN: FileCheck %s --input-file=%t/vhdl/other_unit_0.vhd
// RUN: FileCheck %s --input-file=%t/vhdl/top.vhd --check-prefix=TOP

// A unit of another dialect is exported with nothing about it known here: its
// component comes from a configuration file given beside Dynamatic's, and its
// parameters are the ones its lowering put in `hw.parameters`. No width is read
// off its ports, whose shape only its own dialect knows.

// CHECK: -- other_unit_0: size 2, widths [8,8]
// TOP: u : entity work.other_unit_0(arch)

module {
  hw.module @top(in %a : !handshake.channel<i8>, in %b : !handshake.channel<i8>, in %clk : i1, in %rst : i1, out o : !handshake.channel<i16>) {
    %u.outs = hw.instance "u" @other_unit_0(ins0: %a: !handshake.channel<i8>, ins1: %b: !handshake.channel<i8>, clk: %clk: i1, rst: %rst: i1) -> (outs: !handshake.channel<i16>)
    hw.output %u.outs : !handshake.channel<i16>
  }
  hw.module.extern @other_unit_0(in %ins0 : !handshake.channel<i8>, in %ins1 : !handshake.channel<i8>, in %clk : i1, in %rst : i1, out outs : !handshake.channel<i16>) attributes {hw.name = "other.unit", hw.parameters = {SIZE = 2 : ui32, WIDTHS = "[8,8]"}}
}
