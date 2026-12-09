// RUN: dynamatic-opt %s | dynamatic-opt | FileCheck %s

// A state store prints and parses back as itself. Its operands are the
// groups after their keywords, each `set` and `next` with its type; its
// result types follow from the attributes (an answer the widths of its read
// port's fields added, a control a write port), so the types `end` prints
// are the ones inferred. The defaults (fsmField -1, fieldArray and
// fieldElem empty) are left out. The results print as `vals` and `acks`.

// The description's example: a counter of 32 bits (reset to 5) and the
// schedule's state of 2 bits. A decision reads the state (read port 0); a
// firing reads the counter (read port 1) and writes it back with its next
// state once its pushes have left (write port 0: set, next, go); another
// only moves the schedule (write port 1: a next alone).
// CHECK-LABEL: handshake.func @counter
// CHECK: %vals:2, %acks:2 = state_store ask(%arg0, %arg1) set(%arg2 : <i32>) next(%arg3 : <i2>, %arg4 : <i2>) go(%arg5) {fieldInits = [5 : i32, 0 : i2], fieldWidths = array<i64: 32, 2>, fsmField = 1 : i64, readFields = [array<i64: 1>, array<i64: 0>], writeGo = array<i64: 0, -1>, writeItems = [array<i64: 0, 32, 0, 0>, array<i64>], writeNext = array<i64: 0, 1>, writeSet = array<i64: 0, -1>}
// CHECK: end %vals#0, %vals#1, %acks#0, %acks#1 : <i2>, <i32>, <>, <>
handshake.func @counter(%aD: !handshake.control<>, %a0: !handshake.control<>,
                        %s0: !handshake.channel<i32>, %n0: !handshake.channel<i2>,
                        %n1: !handshake.channel<i2>, %g0: !handshake.control<>, ...)
    -> (!handshake.channel<i2>, !handshake.channel<i32>, !handshake.control<>,
        !handshake.control<>)
    attributes {argNames = ["aD", "a0", "s0", "n0", "n1", "g0"],
                resNames = ["vD", "v0", "k0", "k1"]} {
  %v:2, %k:2 = state_store ask(%aD, %a0) set(%s0 : <i32>) next(%n0 : <i2>, %n1 : <i2>) go(%g0)
      {fieldWidths = array<i64: 32, 2>, fieldInits = [5 : i32, 0 : i2],
       fsmField = 1 : i64,
       readFields = [array<i64: 1>, array<i64: 0>],
       writeSet = array<i64: 0, -1>, writeNext = array<i64: 0, 1>,
       writeGo = array<i64: 0, -1>,
       writeItems = [array<i64: 0, 32, 0, 0>, array<i64>]}
  end %v#0, %v#1, %k#0, %k#1 : <i2>, <i32>, <>, <>
}

// A register array of four elements of 8 bits (fields 0 to 3, the last
// reset to 7) and a flag (field 4, reset to 1). Write port 0's set holds the
// array's enable (bit 0), index (bits 1-2) and value (bits 3-10), and the
// flag (bit 11); write port 1 has a go alone and writes nothing. The array
// attributes print since they are not the defaults.
// CHECK-LABEL: handshake.func @registers
// CHECK: %vals, %acks:2 = state_store ask(%arg0) set(%arg1 : <i12>) go(%arg2) {fieldArray = array<i64: 0, 0, 0, 0, -1>, fieldElem = array<i64: 0, 1, 2, 3, 0>, fieldInits = [0 : i8, 0 : i8, 0 : i8, 7 : i8, true], fieldWidths = array<i64: 8, 8, 8, 8, 1>, readFields = [array<i64: 0, 1, 2, 3, 4>], writeGo = array<i64: -1, 0>, writeItems = [array<i64: 0, 1, 1, 0, 1, 2, 2, 0, 3, 8, 3, 0, 11, 1, 0, 4>, array<i64>], writeNext = array<i64: -1, -1>, writeSet = array<i64: 0, -1>}
// CHECK: end %vals, %acks#0, %acks#1 : <i33>, <>, <>
handshake.func @registers(%a0: !handshake.control<>, %s0: !handshake.channel<i12>,
                          %g0: !handshake.control<>, ...)
    -> (!handshake.channel<i33>, !handshake.control<>, !handshake.control<>)
    attributes {argNames = ["a0", "s0", "g0"], resNames = ["v0", "k0", "k1"]} {
  %v, %k:2 = state_store ask(%a0) set(%s0 : <i12>) go(%g0)
      {fieldWidths = array<i64: 8, 8, 8, 8, 1>,
       fieldInits = [0 : i8, 0 : i8, 0 : i8, 7 : i8, true],
       fieldArray = array<i64: 0, 0, 0, 0, -1>, fieldElem = array<i64: 0, 1, 2, 3, 0>,
       readFields = [array<i64: 0, 1, 2, 3, 4>],
       writeSet = array<i64: 0, -1>, writeNext = array<i64: -1, -1>,
       writeGo = array<i64: -1, 0>,
       writeItems = [array<i64: 0, 1, 1, 0, 1, 2, 2, 0, 3, 8, 3, 0, 11, 1, 0, 4>, array<i64>]}
  end %v, %k#0, %k#1 : <i33>, <>, <>
}

// The same array written two ways by two ports: port 0 through the array's
// enable, index and value (one element a take), port 1 directly, elements 0
// and 2 at once (items of kind 0 on an element: a firing that writes
// several elements, which one index cannot say).
// CHECK-LABEL: handshake.func @directElements
// CHECK: %vals, %acks:2 = state_store ask(%arg0) set(%arg1 : <i11>, %arg2 : <i16>) {fieldArray = array<i64: 0, 0, 0, 0, -1>, fieldElem = array<i64: 0, 1, 2, 3, 0>, fieldInits = [0 : i8, 0 : i8, 0 : i8, 7 : i8, true], fieldWidths = array<i64: 8, 8, 8, 8, 1>, readFields = [array<i64: 0, 1, 2, 3, 4>], writeGo = array<i64: -1, -1>, writeItems = [array<i64: 0, 1, 1, 0, 1, 2, 2, 0, 3, 8, 3, 0>, array<i64: 0, 8, 0, 0, 8, 8, 0, 2>], writeNext = array<i64: -1, -1>, writeSet = array<i64: 0, 1>}
// CHECK: end %vals, %acks#0, %acks#1 : <i33>, <>, <>
handshake.func @directElements(%a0: !handshake.control<>, %s0: !handshake.channel<i11>,
                               %s1: !handshake.channel<i16>, ...)
    -> (!handshake.channel<i33>, !handshake.control<>, !handshake.control<>)
    attributes {argNames = ["a0", "s0", "s1"], resNames = ["v0", "k0", "k1"]} {
  %v, %k:2 = state_store ask(%a0) set(%s0 : <i11>, %s1 : <i16>)
      {fieldWidths = array<i64: 8, 8, 8, 8, 1>,
       fieldInits = [0 : i8, 0 : i8, 0 : i8, 7 : i8, true],
       fieldArray = array<i64: 0, 0, 0, 0, -1>, fieldElem = array<i64: 0, 1, 2, 3, 0>,
       readFields = [array<i64: 0, 1, 2, 3, 4>],
       writeSet = array<i64: 0, 1>, writeNext = array<i64: -1, -1>,
       writeGo = array<i64: -1, -1>,
       writeItems = [array<i64: 0, 1, 1, 0, 1, 2, 2, 0, 3, 8, 3, 0>, array<i64: 0, 8, 0, 0, 8, 8, 0, 2>]}
  end %v, %k#0, %k#1 : <i33>, <>, <>
}

// A field wider than 64 bits, and its init (2^64 + 1); an i7 init of all
// ones prints as -1. No fsm field, no next: 'fsmField' is left out.
// CHECK-LABEL: handshake.func @wide
// CHECK: %vals, %acks = state_store ask(%arg0) set(%arg1 : <i87>) {fieldInits = [18446744073709551617 : i80, -1 : i7], fieldWidths = array<i64: 80, 7>, readFields = [array<i64: 0, 1>], writeGo = array<i64: -1>, writeItems = [array<i64: 0, 80, 0, 0, 80, 7, 0, 1>], writeNext = array<i64: -1>, writeSet = array<i64: 0>}
// CHECK: end %vals, %acks : <i87>, <>
handshake.func @wide(%a0: !handshake.control<>, %s0: !handshake.channel<i87>, ...)
    -> (!handshake.channel<i87>, !handshake.control<>)
    attributes {argNames = ["a0", "s0"], resNames = ["v0", "k0"]} {
  %v, %k = state_store ask(%a0) set(%s0 : <i87>)
      {fieldWidths = array<i64: 80, 7>,
       fieldInits = [18446744073709551617 : i80, -1 : i7],
       readFields = [array<i64: 0, 1>],
       writeSet = array<i64: 0>, writeNext = array<i64: -1>, writeGo = array<i64: -1>,
       writeItems = [array<i64: 0, 80, 0, 0, 80, 7, 0, 1>]}
  end %v, %k : <i87>, <>
}

// Float fields. Fields 0 and 1 are floats of 32 bits (their inits float
// attributes), field 2 a counter of 8 bits. A float field is answered
// alone, on a read port of its own whose answer is of the float's type
// (read ports 0 and 1); the counter is on read port 2. Write port 0 takes
// the counter in its integer set and field 0 whole in a float set
// (`writeFloats`: pairs of a set and a field), with its go: one take for
// everything the firing writes. `writeFloats` prints since a port has one.
// CHECK-LABEL: handshake.func @floats
// CHECK: %vals:3, %acks = state_store ask(%arg0, %arg1, %arg2) set(%arg3 : <i8>, %arg4 : <f32>) go(%arg5) {fieldInits = [5.000000e-01 : f32, 0.000000e+00 : f32, 0 : i8], fieldWidths = array<i64: 32, 32, 8>, readFields = [array<i64: 0>, array<i64: 1>, array<i64: 2>], writeFloats = [array<i64: 1, 0>], writeGo = array<i64: 0>, writeItems = [array<i64: 0, 8, 0, 2>], writeNext = array<i64: -1>, writeSet = array<i64: 0>}
// CHECK: end %vals#0, %vals#1, %vals#2, %acks : <f32>, <f32>, <i8>, <>
handshake.func @floats(%a0: !handshake.control<>, %a1: !handshake.control<>,
                       %a2: !handshake.control<>, %s0: !handshake.channel<i8>,
                       %s1: !handshake.channel<f32>, %g0: !handshake.control<>, ...)
    -> (!handshake.channel<f32>, !handshake.channel<f32>, !handshake.channel<i8>,
        !handshake.control<>)
    attributes {argNames = ["a0", "a1", "a2", "s0", "s1", "g0"],
                resNames = ["v0", "v1", "v2", "k0"]} {
  %v:3, %k = state_store ask(%a0, %a1, %a2) set(%s0 : <i8>, %s1 : <f32>) go(%g0)
      {fieldWidths = array<i64: 32, 32, 8>,
       fieldInits = [5.000000e-01 : f32, 0.000000e+00 : f32, 0 : i8],
       readFields = [array<i64: 0>, array<i64: 1>, array<i64: 2>],
       writeSet = array<i64: 0>, writeNext = array<i64: -1>, writeGo = array<i64: 0>,
       writeItems = [array<i64: 0, 8, 0, 2>], writeFloats = [array<i64: 1, 0>]}
  end %v#0, %v#1, %v#2, %k : <f32>, <f32>, <i8>, <>
}

// A float field written alone: the port has no integer set, a float set
// and a go.
// CHECK-LABEL: handshake.func @floatAlone
// CHECK: %vals, %acks = state_store ask(%arg0) set(%arg1 : <f32>) go(%arg2) {fieldInits = [5.000000e-01 : f32], fieldWidths = array<i64: 32>, readFields = [array<i64: 0>], writeFloats = [array<i64: 0, 0>], writeGo = array<i64: 0>, writeItems = [array<i64>], writeNext = array<i64: -1>, writeSet = array<i64: -1>}
// CHECK: end %vals, %acks : <f32>, <>
handshake.func @floatAlone(%a0: !handshake.control<>, %s0: !handshake.channel<f32>,
                           %g0: !handshake.control<>, ...)
    -> (!handshake.channel<f32>, !handshake.control<>)
    attributes {argNames = ["a0", "s0", "g0"], resNames = ["v0", "k0"]} {
  %v, %k = state_store ask(%a0) set(%s0 : <f32>) go(%g0)
      {fieldWidths = array<i64: 32>, fieldInits = [5.000000e-01 : f32],
       readFields = [array<i64: 0>],
       writeSet = array<i64: -1>, writeNext = array<i64: -1>, writeGo = array<i64: 0>,
       writeItems = [array<i64>], writeFloats = [array<i64: 0, 0>]}
  end %v, %k : <f32>, <>
}

// The generic form, every segment and default written out, is the same op:
// a store of one field whose only write port is a go.
// CHECK-LABEL: handshake.func @generic
// CHECK: %vals, %acks = state_store ask(%arg0) go(%arg1) {fieldInits = [3 : i4], fieldWidths = array<i64: 4>, readFields = [array<i64: 0>], writeGo = array<i64: 0>, writeItems = [array<i64>], writeNext = array<i64: -1>, writeSet = array<i64: -1>}
// CHECK: end %vals, %acks : <i4>, <>
handshake.func @generic(%a0: !handshake.control<>, %g0: !handshake.control<>, ...)
    -> (!handshake.channel<i4>, !handshake.control<>)
    attributes {argNames = ["a0", "g0"], resNames = ["v0", "k0"]} {
  %q:2 = "handshake.state_store"(%a0, %g0) <{fieldWidths = array<i64: 4>,
      fieldInits = [3 : i4], fsmField = -1 : i64, fieldArray = array<i64>,
      fieldElem = array<i64>, readFields = [array<i64: 0>],
      writeSet = array<i64: -1>, writeNext = array<i64: -1>, writeGo = array<i64: 0>,
      writeItems = [array<i64>], writeFloats = [],
      operandSegmentSizes = array<i32: 1, 0, 0, 1>,
      resultSegmentSizes = array<i32: 1, 1>}>
      : (!handshake.control<>, !handshake.control<>)
      -> (!handshake.channel<i4>, !handshake.control<>)
  end %q#0, %q#1 : <i4>, <>
}
