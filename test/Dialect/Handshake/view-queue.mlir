// RUN: dynamatic-opt %s | dynamatic-opt | FileCheck %s

// A view queue prints and parses back as itself. Its operands are the pushes
// and the groups of requests after their keywords; its result types follow
// from the pushes' type and the attributes, so the format writes the pushes'
// type alone, and the types `end` prints are the ones inferred: a view is the
// count's bits (the fewest that hold 0 to numSlots) and then `peek` tokens'.
// The results print in groups named by what they are. The writer is plain:
// the pushes are accepted while there is room, and nothing else answers.

// An input port two actions take one token from, whose guards read the count
// and the head: the readers' tokens, their acknowledgments, and the view
// (2 bits of count, then a token of 8).
// CHECK-LABEL: handshake.func @readers
// CHECK: %outs:2, %took:2, %view = view_queue %arg0 take(%arg1, %arg2) ask(%arg3) {numSlots = 2 : i64, peek = 1 : i64, rates = array<i64: 1, 1>} : <i8>
// CHECK: end %outs#0, %outs#1, %took#0, %took#1, %view : <i8>, <i8>, <>, <>, <i10>
handshake.func @readers(%in: !handshake.channel<i8>, %t0: !handshake.control<>,
                        %t1: !handshake.control<>, %a: !handshake.control<>, ...)
    -> (!handshake.channel<i8>, !handshake.channel<i8>, !handshake.control<>,
        !handshake.control<>, !handshake.channel<i10>)
    attributes {argNames = ["in", "t0", "t1", "a"],
                resNames = ["o0", "o1", "k0", "k1", "v"]} {
  %o:2, %k:2, %v = view_queue %in take(%t0, %t1) ask(%a)
      {numSlots = 2 : i64, rates = array<i64: 1, 1>, peek = 1 : i64} : <i8>
  end %o#0, %o#1, %k#0, %k#1, %v : <i8>, <i8>, <>, <>, <i10>
}

// A reader of 64 tokens a firing that takes them one a transfer once all 64
// are there, waited on rather than asked (no view): its tokens come on a
// channel of the token's type.
// CHECK-LABEL: handshake.func @serial
// CHECK: %outs, %took = view_queue %arg0 take(%arg1) {numSlots = 128 : i64, rates = array<i64: 64>, serial = array<i64: 0>, waitWhole = array<i64: 0>} : <i32>
// CHECK: end %outs, %took : <i32>, <>
handshake.func @serial(%in: !handshake.channel<i32>, %t: !handshake.control<>, ...)
    -> (!handshake.channel<i32>, !handshake.control<>)
    attributes {argNames = ["in", "t"], resNames = ["o", "k"]} {
  %o, %k = view_queue %in take(%t) {numSlots = 128 : i64,
      rates = array<i64: 64>, serial = array<i64: 0>, waitWhole = array<i64: 0>} : <i32>
  end %o, %k : <i32>, <>
}

// A reader of two tokens in one transfer: both side by side, 16 bits.
// CHECK-LABEL: handshake.func @wide
// CHECK: %outs, %took = view_queue %arg0 take(%arg1) {numSlots = 4 : i64, rates = array<i64: 2>} : <i8>
// CHECK: end %outs, %took : <i16>, <>
handshake.func @wide(%in: !handshake.channel<i8>, %t: !handshake.control<>, ...)
    -> (!handshake.channel<i16>, !handshake.control<>)
    attributes {argNames = ["in", "t"], resNames = ["o", "k"]} {
  %o, %k = view_queue %in take(%t) {numSlots = 4 : i64, rates = array<i64: 2>} : <i8>
  end %o, %k : <i16>, <>
}

// A reader asked about with no token shown: the view is the count alone, 3
// bits for 0 to 4.
// CHECK-LABEL: handshake.func @count
// CHECK: %outs, %took, %view = view_queue %arg0 take(%arg1) ask(%arg2) {numSlots = 4 : i64, rates = array<i64: 1>} : <i8>
// CHECK: end %outs, %took, %view : <i8>, <>, <i3>
handshake.func @count(%x: !handshake.channel<i8>, %t: !handshake.control<>,
                      %a: !handshake.control<>, ...)
    -> (!handshake.channel<i8>, !handshake.control<>, !handshake.channel<i3>)
    attributes {argNames = ["x", "t", "a"], resNames = ["o", "k", "v"]} {
  %o, %k, %v = view_queue %x take(%t) ask(%a)
      {numSlots = 4 : i64, rates = array<i64: 1>} : <i8>
  end %o, %k, %v : <i8>, <>, <i3>
}

// With no slot, the view of a channel fed from outside: two readers of one
// token, asked about with the token shown. The count is one bit (0 or 1
// token on `ins`), then the token: 9 bits.
// CHECK-LABEL: handshake.func @noSlot
// CHECK: %outs:2, %took:2, %view = view_queue %arg0 take(%arg1, %arg2) ask(%arg3) {numSlots = 0 : i64, peek = 1 : i64, rates = array<i64: 1, 1>} : <i8>
// CHECK: end %outs#0, %outs#1, %took#0, %took#1, %view : <i8>, <i8>, <>, <>, <i9>
handshake.func @noSlot(%in: !handshake.channel<i8>, %t0: !handshake.control<>,
                       %t1: !handshake.control<>, %a: !handshake.control<>, ...)
    -> (!handshake.channel<i8>, !handshake.channel<i8>, !handshake.control<>,
        !handshake.control<>, !handshake.channel<i9>)
    attributes {argNames = ["in", "t0", "t1", "a"],
                resNames = ["o0", "o1", "k0", "k1", "v"]} {
  %o:2, %k:2, %v = view_queue %in take(%t0, %t1) ask(%a)
      {numSlots = 0 : i64, rates = array<i64: 1, 1>, peek = 1 : i64} : <i8>
  end %o#0, %o#1, %k#0, %k#1, %v : <i8>, <i8>, <>, <>, <i9>
}

// With no slot and an ask with no token shown, the view is the count's bit;
// with no ask, a reader alone.
// CHECK-LABEL: handshake.func @noSlotCount
// CHECK: %outs, %took, %view = view_queue %arg0 take(%arg1) ask(%arg2) {numSlots = 0 : i64, rates = array<i64: 1>} : <i32>
// CHECK: %outs_0, %took_1 = view_queue %arg3 take(%arg4) {numSlots = 0 : i64, rates = array<i64: 1>} : <i32>
// CHECK: end %outs, %took, %view, %outs_0, %took_1 : <i32>, <>, <i1>, <i32>, <>
handshake.func @noSlotCount(%x: !handshake.channel<i32>, %t: !handshake.control<>,
                            %a: !handshake.control<>, %y: !handshake.channel<i32>,
                            %u: !handshake.control<>, ...)
    -> (!handshake.channel<i32>, !handshake.control<>, !handshake.channel<i1>,
        !handshake.channel<i32>, !handshake.control<>)
    attributes {argNames = ["x", "t", "a", "y", "u"], resNames = ["o", "k", "v", "p", "l"]} {
  %o, %k, %v = view_queue %x take(%t) ask(%a) {numSlots = 0 : i64, rates = array<i64: 1>} : <i32>
  %p, %l = view_queue %y take(%u) {numSlots = 0 : i64, rates = array<i64: 1>} : <i32>
  end %o, %k, %v, %p, %l : <i32>, <>, <i1>, <i32>, <>
}

// The generic form, with every segment and type written out, is the same op.
// CHECK-LABEL: handshake.func @generic
// CHECK: %outs, %took = view_queue %arg0 take(%arg1) {numSlots = 2 : i64, rates = array<i64: 1>} : <i8>
// CHECK: end %outs, %took : <i8>, <>
handshake.func @generic(%in: !handshake.channel<i8>, %t: !handshake.control<>, ...)
    -> (!handshake.channel<i8>, !handshake.control<>)
    attributes {argNames = ["in", "t"], resNames = ["o", "k"]} {
  %q:2 = "handshake.view_queue"(%in, %t) <{numSlots = 2 : i64,
      rates = array<i64: 1>,
      operandSegmentSizes = array<i32: 1, 1, 0>,
      resultSegmentSizes = array<i32: 1, 1, 0>}>
      : (!handshake.channel<i8>, !handshake.control<>)
      -> (!handshake.channel<i8>, !handshake.control<>)
  end %q#0, %q#1 : <i8>, <>
}
