// RUN: dynamatic-opt %s --lower-handshake-to-hw | FileCheck %s

// A split and a concat lower to instances of external modules whose ports
// are the RTL's names (`outs<k>`, `ins<k>`: no `_` before an index, which
// the exporter would read as an array, and the widths differ) and whose
// parameters are the ones the unit generator takes: a split's outputs, its
// token's width and each output's window, as Python lists; a concat's inputs
// and their widths. Two splits of other windows are two modules.

// CHECK-LABEL: hw.module @fields(
// CHECK: hw.instance "split0" @handshake_split_0(ins: %{{.*}}: !handshake.channel<i96>, clk: %clk: i1, rst: %rst: i1) -> (outs0: !handshake.channel<i32>, outs1: !handshake.channel<i8>, outs2: !handshake.channel<i56>)
// CHECK: hw.instance "concat0" @handshake_concat_0(ins0: %{{.*}}: !handshake.channel<i32>, ins1: %{{.*}}: !handshake.channel<i8>, ins2: %{{.*}}: !handshake.channel<i56>, clk: %clk: i1, rst: %rst: i1) -> (outs: !handshake.channel<i96>)
// CHECK: hw.instance "split1" @handshake_split_1(ins: %{{.*}}: !handshake.channel<i8>, clk: %clk: i1, rst: %rst: i1) -> (outs0: !handshake.channel<i4>)
// CHECK-DAG: hw.module.extern @handshake_split_0({{.*}}) attributes {hw.name = "handshake.split", hw.parameters = {INPUT_WIDTH = 96 : ui32, OFFSETS = "[0,32,40]", SIZE = 3 : ui32, WIDTHS = "[32,8,56]"}}
// CHECK-DAG: hw.module.extern @handshake_concat_0({{.*}}) attributes {hw.name = "handshake.concat", hw.parameters = {SIZE = 3 : ui32, WIDTHS = "[32,8,56]"}}
// CHECK-DAG: hw.module.extern @handshake_split_1({{.*}}) attributes {hw.name = "handshake.split", hw.parameters = {INPUT_WIDTH = 8 : ui32, OFFSETS = "[3]", SIZE = 1 : ui32, WIDTHS = "[4]"}}
handshake.func @fields(%state: !handshake.channel<i96>, %b: !handshake.channel<i8>, ...)
    -> (!handshake.channel<i96>, !handshake.channel<i4>)
    attributes {argNames = ["state", "b"], resNames = ["next", "w"]} {
  %a, %c, %d = split %state {offsets = array<i64: 0, 32, 40>, handshake.name = "split0"} : <i96> to <i32>, <i8>, <i56>
  %n = concat %a, %c, %d {handshake.name = "concat0"} : <i32>, <i8>, <i56> to <i96>
  %w = split %b {offsets = array<i64: 3>, handshake.name = "split1"} : <i8> to <i4>
  end %n, %w : <i96>, <i4>
}
