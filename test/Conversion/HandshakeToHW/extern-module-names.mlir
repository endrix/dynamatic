// An external module's name is its operation's name and the first index no
// external module of that operation has taken yet, in the order the
// operations are lowered; an operation whose RTL name and parameters match
// an external module already made reuses that module. The names taken are
// gathered in one walk of the external modules: looking each candidate up
// in the top module walked the module once a candidate, so a network with
// thousands of distinct widths of one operation lowered in an hour, not in
// a minute and a half. This test pins the names, which must not change.
//
// RUN: dynamatic-opt %s --lower-handshake-to-hw | FileCheck %s

// CHECK-LABEL: hw.module @first(
// CHECK: hw.instance "t8" @handshake_trunci_0(
// CHECK: hw.instance "t16" @handshake_trunci_1(
// CHECK: hw.instance "t8again" @handshake_trunci_0(
// CHECK: hw.instance "t4" @handshake_trunci_2(
// CHECK-LABEL: hw.module @second(
// CHECK: hw.instance "u16" @handshake_trunci_1(
// CHECK: hw.instance "u2" @handshake_trunci_3(
// CHECK: hw.instance "u8" @handshake_trunci_0(
// CHECK-DAG: hw.module.extern @handshake_trunci_0({{.*}}!handshake.channel<i8>)
// CHECK-DAG: hw.module.extern @handshake_trunci_1({{.*}}!handshake.channel<i16>)
// CHECK-DAG: hw.module.extern @handshake_trunci_2({{.*}}!handshake.channel<i4>)
// CHECK-DAG: hw.module.extern @handshake_trunci_3({{.*}}!handshake.channel<i2>)
// CHECK-NOT: hw.module.extern @handshake_trunci_4
handshake.func @first(%x: !handshake.channel<i32>, %start: !handshake.control<>, ...) -> (!handshake.channel<i8>, !handshake.channel<i16>, !handshake.channel<i8>, !handshake.channel<i4>, !handshake.control<>) attributes {argNames = ["x", "start"], resNames = ["a", "b", "c", "d", "end"]} {
  %f:4 = fork [4] %x : <i32>
  %a = trunci %f#0 {handshake.name = "t8"} : <i32> to <i8>
  %b = trunci %f#1 {handshake.name = "t16"} : <i32> to <i16>
  %c = trunci %f#2 {handshake.name = "t8again"} : <i32> to <i8>
  %d = trunci %f#3 {handshake.name = "t4"} : <i32> to <i4>
  end %a, %b, %c, %d, %start : <i8>, <i16>, <i8>, <i4>, <>
}

handshake.func @second(%x: !handshake.channel<i32>, %start: !handshake.control<>, ...) -> (!handshake.channel<i16>, !handshake.channel<i2>, !handshake.channel<i8>, !handshake.control<>) attributes {argNames = ["x", "start"], resNames = ["a", "b", "c", "end"]} {
  %f:3 = fork [3] %x : <i32>
  %a = trunci %f#0 {handshake.name = "u16"} : <i32> to <i16>
  %b = trunci %f#1 {handshake.name = "u2"} : <i32> to <i2>
  %c = trunci %f#2 {handshake.name = "u8"} : <i32> to <i8>
  end %a, %b, %c, %start : <i16>, <i2>, <i8>, <>
}
