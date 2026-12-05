// RUN: dynamatic-opt %s --lower-handshake-to-hw --split-input-file | FileCheck %s

// A watched merge lowers to an instance of an external module whose ports
// are the RTL's names: the inputs `ins_<i>` (an array, as a merge's), the
// output `outs`, and `left<i>` (no `_` before the index, which the
// exporter would read as an array: each its own port). Its parameters are
// the ones the unit generator takes: SIZE, the inputs, and LEFT_SLOTS,
// whether each `left` leaves through its slot. The unit has a clock in
// both forms.

// CHECK-LABEL: hw.module @two(
// CHECK: hw.instance "watched_merge0" @handshake_watched_merge_0(ins_0: %a: !handshake.channel<i32>, ins_1: %b: !handshake.channel<i32>, clk: %clk: i1, rst: %rst: i1) -> (outs: !handshake.channel<i32>, left0: !handshake.control<>, left1: !handshake.control<>)
// CHECK: hw.module.extern @handshake_watched_merge_0(in %ins_0 : !handshake.channel<i32>, in %ins_1 : !handshake.channel<i32>, in %clk : i1, in %rst : i1, out outs : !handshake.channel<i32>, out left0 : !handshake.control<>, out left1 : !handshake.control<>) attributes {hw.name = "handshake.watched_merge", hw.parameters = {LEFT_SLOTS = 0 : ui32, SIZE = 2 : ui32}}
handshake.func @two(%a: !handshake.channel<i32>, %b: !handshake.channel<i32>, ...)
    -> (!handshake.channel<i32>, !handshake.control<>, !handshake.control<>)
    attributes {argNames = ["a", "b"], resNames = ["o", "la", "lb"]} {
  %o, %l:2 = watched_merge %a, %b : <i32>
  end %o, %l#0, %l#1 : <i32>, <>, <>
}

// -----

// Three inputs of no data, each `left` behind its slot; and two units of
// one shape are one module.
// CHECK-LABEL: hw.module @slots(
// CHECK: hw.instance "first" @handshake_watched_merge_0(ins_0: %a: !handshake.control<>, ins_1: %b: !handshake.control<>, ins_2: %c: !handshake.control<>, clk: %clk: i1, rst: %rst: i1) -> (outs: !handshake.control<>, left0: !handshake.control<>, left1: !handshake.control<>, left2: !handshake.control<>)
// CHECK: hw.instance "second" @handshake_watched_merge_0(
// CHECK: hw.module.extern @handshake_watched_merge_0(
// CHECK-SAME: attributes {hw.name = "handshake.watched_merge", hw.parameters = {LEFT_SLOTS = 1 : ui32, SIZE = 3 : ui32}}
// CHECK-NOT: hw.module.extern @handshake_watched_merge_1
handshake.func @slots(%a: !handshake.control<>, %b: !handshake.control<>,
                      %c: !handshake.control<>, %d: !handshake.control<>,
                      %e: !handshake.control<>, ...)
    -> (!handshake.control<>, !handshake.control<>, !handshake.control<>,
        !handshake.control<>, !handshake.control<>, !handshake.control<>,
        !handshake.control<>)
    attributes {argNames = ["a", "b", "c", "d", "e"],
                resNames = ["o", "la", "lb", "lc", "lm", "ld", "le"]} {
  %m, %l:3 = watched_merge %a, %b, %c {handshake.name = "first", leftSlots} : <>
  %o, %k:3 = watched_merge %m, %d, %e {handshake.name = "second", leftSlots} : <>
  end %o, %l#0, %l#1, %l#2, %k#0, %k#1, %k#2 : <>, <>, <>, <>, <>, <>, <>
}
