// RUN: dynamatic-opt %s --lower-handshake-to-hw --split-input-file | FileCheck %s

// A view queue lowers to an instance of an external module whose ports are
// the RTL's names (`take<i>`, `took<i>`, `cask`, ...: no `_` before an
// index, which the exporter would read as an array) and whose parameters are
// the ones the unit generator takes: the slots, the readers ("<rate>[s][w]"
// a reader), the tokens the view shows and whether the ask is answered. The
// token's width is not a parameter here: export-rtl reads it from the
// pushes' channel.

// CHECK-LABEL: hw.module @readers(
// CHECK: hw.instance "view_queue0" @handshake_view_queue_0(ins: %x: !handshake.channel<i8>, take0: %t0: !handshake.control<>, take1: %t1: !handshake.control<>, cask: %a: !handshake.control<>, clk: %clk: i1, rst: %rst: i1) -> (outs0: !handshake.channel<i8>, outs1: !handshake.channel<i8>, took0: !handshake.control<>, took1: !handshake.control<>, cview: !handshake.channel<i10>)
// CHECK: hw.module.extern @handshake_view_queue_0(in %ins : !handshake.channel<i8>, in %take0 : !handshake.control<>, in %take1 : !handshake.control<>, in %cask : !handshake.control<>, in %clk : i1, in %rst : i1, out outs0 : !handshake.channel<i8>, out outs1 : !handshake.channel<i8>, out took0 : !handshake.control<>, out took1 : !handshake.control<>, out cview : !handshake.channel<i10>) attributes {hw.name = "handshake.view_queue", hw.parameters = {NUM_SLOTS = 2 : ui32, PEEK = 1 : ui32, READERS = "1,1", VIEW = 1 : ui32}}
handshake.func @readers(%x: !handshake.channel<i8>, %t0: !handshake.control<>,
                        %t1: !handshake.control<>, %a: !handshake.control<>, ...)
    -> (!handshake.channel<i8>, !handshake.channel<i8>, !handshake.control<>,
        !handshake.control<>, !handshake.channel<i10>)
    attributes {argNames = ["x", "t0", "t1", "a"],
                resNames = ["o0", "o1", "k0", "k1", "v"]} {
  %o:2, %k:2, %v = view_queue %x take(%t0, %t1) ask(%a)
      {numSlots = 2 : i64, rates = array<i64: 1, 1>, peek = 1 : i64} : <i8>
  end %o#0, %o#1, %k#0, %k#1, %v : <i8>, <i8>, <>, <>, <i10>
}

// -----

// A serial reader that waits for its whole rate: "64sw".
// CHECK-LABEL: hw.module @serial(
// CHECK: hw.module.extern @handshake_view_queue_0(in %ins : !handshake.channel<i32>, in %take0 : !handshake.control<>, in %clk : i1, in %rst : i1, out outs0 : !handshake.channel<i32>, out took0 : !handshake.control<>) attributes {hw.name = "handshake.view_queue", hw.parameters = {NUM_SLOTS = 128 : ui32, PEEK = 0 : ui32, READERS = "64sw", VIEW = 0 : ui32}}
handshake.func @serial(%x: !handshake.channel<i32>, %t: !handshake.control<>, ...)
    -> (!handshake.channel<i32>, !handshake.control<>)
    attributes {argNames = ["x", "t"], resNames = ["o", "k"]} {
  %o, %k = view_queue %x take(%t) {numSlots = 128 : i64, rates = array<i64: 64>,
      serial = array<i64: 0>, waitWhole = array<i64: 0>} : <i32>
  end %o, %k : <i32>, <>
}

// -----

// A reader asked about with no token shown: PEEK 0 and the view the count's
// 3 bits.
// CHECK-LABEL: hw.module @count(
// CHECK: hw.module.extern @handshake_view_queue_0(in %ins : !handshake.channel<i8>, in %take0 : !handshake.control<>, in %cask : !handshake.control<>, in %clk : i1, in %rst : i1, out outs0 : !handshake.channel<i8>, out took0 : !handshake.control<>, out cview : !handshake.channel<i3>) attributes {hw.name = "handshake.view_queue", hw.parameters = {NUM_SLOTS = 4 : ui32, PEEK = 0 : ui32, READERS = "1", VIEW = 1 : ui32}}
handshake.func @count(%x: !handshake.channel<i8>, %t: !handshake.control<>,
                      %a: !handshake.control<>, ...)
    -> (!handshake.channel<i8>, !handshake.control<>, !handshake.channel<i3>)
    attributes {argNames = ["x", "t", "a"], resNames = ["o", "k", "v"]} {
  %o, %k, %v = view_queue %x take(%t) ask(%a)
      {numSlots = 4 : i64, rates = array<i64: 1>} : <i8>
  end %o, %k, %v : <i8>, <>, <i3>
}

// -----

// With no slot, the view of a channel fed from outside: NUM_SLOTS 0, the
// view one bit of count and the token.
// CHECK-LABEL: hw.module @noSlot(
// CHECK: hw.module.extern @handshake_view_queue_0(in %ins : !handshake.channel<i32>, in %take0 : !handshake.control<>, in %take1 : !handshake.control<>, in %cask : !handshake.control<>, in %clk : i1, in %rst : i1, out outs0 : !handshake.channel<i32>, out outs1 : !handshake.channel<i32>, out took0 : !handshake.control<>, out took1 : !handshake.control<>, out cview : !handshake.channel<i33>) attributes {hw.name = "handshake.view_queue", hw.parameters = {NUM_SLOTS = 0 : ui32, PEEK = 1 : ui32, READERS = "1,1", VIEW = 1 : ui32}}
handshake.func @noSlot(%x: !handshake.channel<i32>, %t0: !handshake.control<>,
                       %t1: !handshake.control<>, %a: !handshake.control<>, ...)
    -> (!handshake.channel<i32>, !handshake.channel<i32>, !handshake.control<>,
        !handshake.control<>, !handshake.channel<i33>)
    attributes {argNames = ["x", "t0", "t1", "a"],
                resNames = ["o0", "o1", "k0", "k1", "v"]} {
  %o:2, %k:2, %v = view_queue %x take(%t0, %t1) ask(%a)
      {numSlots = 0 : i64, rates = array<i64: 1, 1>, peek = 1 : i64} : <i32>
  end %o#0, %o#1, %k#0, %k#1, %v : <i32>, <i32>, <>, <>, <i33>
}

// -----

// Two queues alike share a module; one of another token width has its own.
// CHECK-LABEL: hw.module @shared(
// CHECK: hw.instance "view_queue0" @handshake_view_queue_0(
// CHECK: hw.instance "view_queue1" @handshake_view_queue_0(
// CHECK: hw.instance "view_queue2" @handshake_view_queue_1(
// CHECK: hw.module.extern @handshake_view_queue_0(in %ins : !handshake.channel<i8>,
// CHECK: hw.module.extern @handshake_view_queue_1(in %ins : !handshake.channel<i16>,
// CHECK-NOT: hw.module.extern @handshake_view_queue_2
handshake.func @shared(%x: !handshake.channel<i8>, %t: !handshake.control<>,
                       %y: !handshake.channel<i8>, %u: !handshake.control<>,
                       %z: !handshake.channel<i16>, %v: !handshake.control<>, ...)
    -> (!handshake.channel<i8>, !handshake.control<>, !handshake.channel<i8>,
        !handshake.control<>, !handshake.channel<i16>, !handshake.control<>)
    attributes {argNames = ["x", "t", "y", "u", "z", "v"],
                resNames = ["o0", "k0", "o1", "k1", "o2", "k2"]} {
  %o0, %k0 = view_queue %x take(%t) {numSlots = 2 : i64, rates = array<i64: 1>} : <i8>
  %o1, %k1 = view_queue %y take(%u) {numSlots = 2 : i64, rates = array<i64: 1>} : <i8>
  %o2, %k2 = view_queue %z take(%v) {numSlots = 2 : i64, rates = array<i64: 1>} : <i16>
  end %o0, %k0, %o1, %k1, %o2, %k2 : <i8>, <>, <i8>, <>, <i16>, <>
}
