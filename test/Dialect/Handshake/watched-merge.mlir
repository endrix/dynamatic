// RUN: dynamatic-opt %s | dynamatic-opt | FileCheck %s

// A watched merge prints and parses back as itself: its inputs, its
// attributes and the one type its inputs and its output share. The result
// types follow from the inputs (the output's is theirs, and each input has
// its control), so the types `end` prints are the ones inferred. The
// results print as `out` and `lefts`.

// The description's example: two writers of one port.
// CHECK-LABEL: handshake.func @two
// CHECK: %out, %lefts:2 = watched_merge %arg0, %arg1 : <i32>
// CHECK: end %out, %lefts#0, %lefts#1 : <i32>, <>, <>
handshake.func @two(%a: !handshake.channel<i32>, %b: !handshake.channel<i32>, ...)
    -> (!handshake.channel<i32>, !handshake.control<>, !handshake.control<>)
    attributes {argNames = ["a", "b"], resNames = ["o", "la", "lb"]} {
  %o, %l:2 = watched_merge %a, %b : <i32>
  end %o, %l#0, %l#1 : <i32>, <>, <>
}

// Three writers, each `left` behind its slot.
// CHECK-LABEL: handshake.func @three
// CHECK: %out, %lefts:3 = watched_merge %arg0, %arg1, %arg2 {leftSlots} : <i7>
// CHECK: end %out, %lefts#0, %lefts#1, %lefts#2 : <i7>, <>, <>, <>
handshake.func @three(%a: !handshake.channel<i7>, %b: !handshake.channel<i7>,
                      %c: !handshake.channel<i7>, ...)
    -> (!handshake.channel<i7>, !handshake.control<>, !handshake.control<>,
        !handshake.control<>)
    attributes {argNames = ["a", "b", "c"], resNames = ["o", "la", "lb", "lc"]} {
  %o, %l:3 = watched_merge %a, %b, %c {leftSlots} : <i7>
  end %o, %l#0, %l#1, %l#2 : <i7>, <>, <>, <>
}

// Tokens of no data, and an attribute of the unit's own beside the op's.
// CHECK-LABEL: handshake.func @controls
// CHECK: %out, %lefts:2 = watched_merge %arg0, %arg1 {handshake.name = "sync", leftSlots} : <>
// CHECK: end %out, %lefts#0, %lefts#1 : <>, <>, <>
handshake.func @controls(%a: !handshake.control<>, %b: !handshake.control<>, ...)
    -> (!handshake.control<>, !handshake.control<>, !handshake.control<>)
    attributes {argNames = ["a", "b"], resNames = ["o", "la", "lb"]} {
  %o, %l:2 = watched_merge %a, %b {handshake.name = "sync", leftSlots} : <>
  end %o, %l#0, %l#1 : <>, <>, <>
}

// One writer: the watch alone.
// CHECK-LABEL: handshake.func @one
// CHECK: %out, %lefts = watched_merge %arg0 : <i1>
// CHECK: end %out, %lefts : <i1>, <>
handshake.func @one(%a: !handshake.channel<i1>, ...)
    -> (!handshake.channel<i1>, !handshake.control<>)
    attributes {argNames = ["a"], resNames = ["o", "la"]} {
  %o, %l = watched_merge %a : <i1>
  end %o, %l : <i1>, <>
}

// The generic form, its types stated, is the same op.
// CHECK-LABEL: handshake.func @generic
// CHECK: %out, %lefts:2 = watched_merge %arg0, %arg1 {leftSlots} : <i8>
handshake.func @generic(%a: !handshake.channel<i8>, %b: !handshake.channel<i8>, ...)
    -> (!handshake.channel<i8>, !handshake.control<>, !handshake.control<>)
    attributes {argNames = ["a", "b"], resNames = ["o", "la", "lb"]} {
  %o, %l:2 = "handshake.watched_merge"(%a, %b) <{leftSlots}>
      : (!handshake.channel<i8>, !handshake.channel<i8>)
      -> (!handshake.channel<i8>, !handshake.control<>, !handshake.control<>)
  end %o, %l#0, %l#1 : <i8>, <>, <>
}
