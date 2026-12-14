// RUN: dynamatic-opt %s | dynamatic-opt | FileCheck %s

// A split and a concat print and parse back as themselves: the split's
// windows in `offsets`, its token's type and then its outputs'; the concat's
// inputs' types and then its token's. Windows may overlap and leave bits of
// the token out; a split of one output is a window alone, a concat of one
// input a wire.

// CHECK-LABEL: handshake.func @fields
// CHECK: %[[S:.*]]:3 = split %arg0 {offsets = array<i64: 0, 32, 40>} : <i96> to <i32>, <i8>, <i56>
// CHECK: %[[C:.*]] = concat %[[S]]#0, %[[S]]#1, %[[S]]#2 : <i32>, <i8>, <i56> to <i96>
// CHECK: %[[W:.*]] = split %arg1 {offsets = array<i64: 3>} : <i8> to <i4>
// CHECK: %[[X:.*]] = concat %[[W]] : <i4> to <i4>
handshake.func @fields(%state: !handshake.channel<i96>, %b: !handshake.channel<i8>, ...)
    -> (!handshake.channel<i96>, !handshake.channel<i4>)
    attributes {argNames = ["state", "b"], resNames = ["next", "w"]} {
  %a, %c, %d = split %state {offsets = array<i64: 0, 32, 40>} : <i96> to <i32>, <i8>, <i56>
  %n = concat %a, %c, %d : <i32>, <i8>, <i56> to <i96>
  %w = split %b {offsets = array<i64: 3>} : <i8> to <i4>
  %x = concat %w : <i4> to <i4>
  end %n, %x : <i96>, <i4>
}

// CHECK-LABEL: handshake.func @overlap
// CHECK: split %arg0 {offsets = array<i64: 2, 0, 2>} : <i8> to <i4>, <i1>, <i6>
handshake.func @overlap(%x: !handshake.channel<i8>, ...)
    -> (!handshake.channel<i4>, !handshake.channel<i1>, !handshake.channel<i6>)
    attributes {argNames = ["x"], resNames = ["a", "b", "c"]} {
  %a, %b, %c = split %x {offsets = array<i64: 2, 0, 2>} : <i8> to <i4>, <i1>, <i6>
  end %a, %b, %c : <i4>, <i1>, <i6>
}
