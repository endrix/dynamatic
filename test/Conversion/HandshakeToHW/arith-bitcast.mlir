// REQUIRES: ghdl
// RUN: rm -rf %t && mkdir -p %t
// RUN: dynamatic-opt --lower-handshake-to-hw %s > %t/cast.hw
// RUN: FileCheck %s --input-file=%t/cast.hw
// RUN: export-rtl %t/cast.hw %t/vhdl %dynamatic_src_root/data/rtl-config-vhdl.json --dynamatic-path %dynamatic_src_root --hdl vhdl
// RUN: FileCheck %s --input-file=%t/vhdl/cast.vhd --check-prefix=VHDL
// RUN: cd %t/vhdl && ghdl -i --std=08 *.vhd && ghdl -m --std=08 cast

// arith.bitcast on raw wires (the elastic round's float state, decision 6):
// a float's bits read as an integer and back, between an unbundle and a
// bundle. One generic entity of one width, the wire it is: its output is
// its input.

// CHECK-LABEL: hw.module @cast(
// (A float's wires are its bits in the module, an i32 here.)
// CHECK:  hw.instance "bitcast0" @arith_bitcast_0(ins: %unbundle0.data: i32, clk: %clk: i1, rst: %rst: i1) -> (outs: i32)
// CHECK:  hw.instance "bitcast1" @arith_bitcast_1(ins: %unbundle1.data: i32, clk: %clk: i1, rst: %rst: i1) -> (outs: i32)
// CHECK:  hw.instance "bundle0" @handshake_bundle_0(ctrl: %unbundle0.ctrl: !handshake.control<>, data: %bitcast0.outs: i32,
// CHECK: hw.module.extern @arith_bitcast_0(in %ins : i32, in %clk : i1, in %rst : i1, out outs : i32) attributes {hw.name = "arith.bitcast", hw.parameters = {DATA_WIDTH = 32 : ui32}}
// CHECK: hw.module.extern @arith_bitcast_1(in %ins : i32, in %clk : i1, in %rst : i1, out outs : i32) attributes {hw.name = "arith.bitcast", hw.parameters = {DATA_WIDTH = 32 : ui32}}

// VHDL: bitcast0 : entity work.arith_bitcast(arch) generic map(32)
// VHDL: bitcast1 : entity work.arith_bitcast(arch) generic map(32)
handshake.func @cast(%a: !handshake.channel<f32>, %b: !handshake.channel<i32>, %start: !handshake.control<>) -> (!handshake.channel<i32>, !handshake.channel<f32>, !handshake.control<>) attributes {argNames = ["a", "b", "start"], resNames = ["bits", "back", "end"]} {
  %ctrlA, %dataA = unbundle %a {handshake.name = "unbundle0"} : <f32> to _
  %ctrlB, %dataB = unbundle %b {handshake.name = "unbundle1"} : <i32> to _
  %bits = arith.bitcast %dataA {handshake.name = "bitcast0"} : f32 to i32
  %back = arith.bitcast %dataB {handshake.name = "bitcast1"} : i32 to f32
  %outA = bundle %ctrlA, %bits {handshake.name = "bundle0"} : _ to <i32>
  %outB = bundle %ctrlB, %back {handshake.name = "bundle1"} : _ to <f32>
  end {handshake.name = "end0"} %outA, %outB, %start : <i32>, <f32>, <>
}
