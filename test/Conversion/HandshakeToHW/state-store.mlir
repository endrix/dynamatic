// RUN: dynamatic-opt %s --lower-handshake-to-hw --split-input-file | FileCheck %s

// A state store lowers to an instance of an external module whose ports are
// the RTL's names (`ask<i>`, `set<j>`, `next<k>`, `go<l>`; `val<i>`,
// `ack<p>`: no `_` before an index, which the exporter would read as an
// array) and whose parameters are the ones the unit generator takes, each a
// Python literal: the op's attributes, and the width of each `set` channel
// (SET_WIDTHS). An init is its field's bits as an unsigned decimal.

// CHECK-LABEL: hw.module @counter(
// CHECK: hw.instance "state_store0" @handshake_state_store_0(ask0: %aD: !handshake.control<>, ask1: %a0: !handshake.control<>, set0: %s0: !handshake.channel<i32>, next0: %n0: !handshake.channel<i2>, next1: %n1: !handshake.channel<i2>, go0: %g0: !handshake.control<>, clk: %clk: i1, rst: %rst: i1) -> (val0: !handshake.channel<i2>, val1: !handshake.channel<i32>, ack0: !handshake.control<>, ack1: !handshake.control<>)
// CHECK: hw.module.extern @handshake_state_store_0(in %ask0 : !handshake.control<>, in %ask1 : !handshake.control<>, in %set0 : !handshake.channel<i32>, in %next0 : !handshake.channel<i2>, in %next1 : !handshake.channel<i2>, in %go0 : !handshake.control<>, in %clk : i1, in %rst : i1, out val0 : !handshake.channel<i2>, out val1 : !handshake.channel<i32>, out ack0 : !handshake.control<>, out ack1 : !handshake.control<>) attributes {hw.name = "handshake.state_store", hw.parameters = {FIELD_ARRAY = "[]", FIELD_ELEM = "[]", FIELD_INITS = "[5,0]", FIELD_WIDTHS = "[32,2]", FSM_FIELD = "1", READ_FIELDS = "{{\[\[}}1],[0]]", SET_WIDTHS = "[32]", WRITE_FLOATS = "[]", WRITE_GO = "[0,-1]", WRITE_ITEMS = "{{\[\[}}0,32,0,0],[]]", WRITE_NEXT = "[0,1]", WRITE_SET = "[0,-1]"}}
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

// -----

// A register array beside a scalar, a field wider than 64 bits and an init
// of all ones: the array attributes as given, the inits as unsigned
// decimals at their fields' widths (2^64 + 1 at 80 bits, 127 at 7), FSM_FIELD
// -1 for none.
// CHECK-LABEL: hw.module @registers(
// CHECK: hw.module.extern @handshake_state_store_0(in %ask0 : !handshake.control<>, in %set0 : !handshake.channel<i101>, in %clk : i1, in %rst : i1, out val0 : !handshake.channel<i103>, out ack0 : !handshake.control<>) attributes {hw.name = "handshake.state_store", hw.parameters = {FIELD_ARRAY = "[0,0,-1,-1]", FIELD_ELEM = "[0,1,0,0]", FIELD_INITS = "[0,9,18446744073709551617,127]", FIELD_WIDTHS = "[8,8,80,7]", FSM_FIELD = "-1", READ_FIELDS = "{{\[\[}}0,1,2,3]]", SET_WIDTHS = "[101]", WRITE_FLOATS = "[]", WRITE_GO = "[-1]", WRITE_ITEMS = "{{\[\[}}0,1,1,0,1,1,2,0,2,8,3,0,10,80,0,2,90,7,0,3]]", WRITE_NEXT = "[-1]", WRITE_SET = "[0]"}}
handshake.func @registers(%a0: !handshake.control<>, %s0: !handshake.channel<i101>, ...)
    -> (!handshake.channel<i103>, !handshake.control<>)
    attributes {argNames = ["a0", "s0"], resNames = ["v0", "k0"]} {
  %v, %k = state_store ask(%a0) set(%s0 : <i101>)
      {fieldWidths = array<i64: 8, 8, 80, 7>,
       fieldInits = [0 : i8, 9 : i8, 18446744073709551617 : i80, -1 : i7],
       fieldArray = array<i64: 0, 0, -1, -1>, fieldElem = array<i64: 0, 1, 0, 0>,
       readFields = [array<i64: 0, 1, 2, 3>],
       writeSet = array<i64: 0>, writeNext = array<i64: -1>, writeGo = array<i64: -1>,
       writeItems = [array<i64: 0, 1, 1, 0, 1, 1, 2, 0, 2, 8, 3, 0, 10, 80, 0, 2, 90, 7, 0, 3>]}
  end %v, %k : <i103>, <>
}

// -----

// Float fields: the module's ports and the RTL's parameters know only
// bits. A float channel is a channel of its width, an init is the float's
// bits (0.5 in f32 is 1056964608), SET_WIDTHS has the float set's width
// beside the integer set's, and WRITE_FLOATS gives each write port's float
// sets as pairs of a set and a field ("[]" where no port has one).
// CHECK-LABEL: hw.module @floats(
// CHECK: hw.module.extern @handshake_state_store_0(in %ask0 : !handshake.control<>, in %ask1 : !handshake.control<>, in %set0 : !handshake.channel<i8>, in %set1 : !handshake.channel<i32>, in %go0 : !handshake.control<>, in %clk : i1, in %rst : i1, out val0 : !handshake.channel<i32>, out val1 : !handshake.channel<i8>, out ack0 : !handshake.control<>)
// CHECK-SAME: FIELD_INITS = "[1056964608,0]"
// CHECK-SAME: FIELD_WIDTHS = "[32,8]"
// CHECK-SAME: READ_FIELDS = "{{\[\[}}0],[1]]"
// CHECK-SAME: SET_WIDTHS = "[8,32]"
// CHECK-SAME: WRITE_FLOATS = "{{\[\[}}1,0]]"
// CHECK-SAME: WRITE_ITEMS = "{{\[\[}}0,8,0,1]]"
handshake.func @floats(%a0: !handshake.control<>, %a1: !handshake.control<>,
                       %s0: !handshake.channel<i8>, %s1: !handshake.channel<f32>,
                       %g0: !handshake.control<>, ...)
    -> (!handshake.channel<f32>, !handshake.channel<i8>, !handshake.control<>)
    attributes {argNames = ["a0", "a1", "s0", "s1", "g0"],
                resNames = ["v0", "v1", "k0"]} {
  %v:2, %k = state_store ask(%a0, %a1) set(%s0 : <i8>, %s1 : <f32>) go(%g0)
      {fieldWidths = array<i64: 32, 8>,
       fieldInits = [5.000000e-01 : f32, 0 : i8],
       readFields = [array<i64: 0>, array<i64: 1>],
       writeSet = array<i64: 0>, writeNext = array<i64: -1>, writeGo = array<i64: 0>,
       writeItems = [array<i64: 0, 8, 0, 1>], writeFloats = [array<i64: 1, 0>]}
  end %v#0, %v#1, %k : <f32>, <i8>, <>
}

// -----

// Two stores alike share a module; one of another init has its own.
// CHECK-LABEL: hw.module @shared(
// CHECK: hw.instance "state_store0" @handshake_state_store_0(
// CHECK: hw.instance "state_store1" @handshake_state_store_0(
// CHECK: hw.instance "state_store2" @handshake_state_store_1(
// CHECK: hw.module.extern @handshake_state_store_0({{.*}}FIELD_INITS = "[0]"
// CHECK: hw.module.extern @handshake_state_store_1({{.*}}FIELD_INITS = "[1]"
// CHECK-NOT: hw.module.extern @handshake_state_store_2
handshake.func @shared(%a: !handshake.control<>, %g: !handshake.control<>,
                       %b: !handshake.control<>, %h: !handshake.control<>,
                       %c: !handshake.control<>, %i: !handshake.control<>, ...)
    -> (!handshake.channel<i4>, !handshake.control<>, !handshake.channel<i4>,
        !handshake.control<>, !handshake.channel<i4>, !handshake.control<>)
    attributes {argNames = ["a", "g", "b", "h", "c", "i"],
                resNames = ["v0", "k0", "v1", "k1", "v2", "k2"]} {
  %v0, %k0 = state_store ask(%a) go(%g) {fieldWidths = array<i64: 4>, fieldInits = [0 : i4],
      readFields = [array<i64: 0>], writeSet = array<i64: -1>, writeNext = array<i64: -1>,
      writeGo = array<i64: 0>, writeItems = [array<i64>]}
  %v1, %k1 = state_store ask(%b) go(%h) {fieldWidths = array<i64: 4>, fieldInits = [0 : i4],
      readFields = [array<i64: 0>], writeSet = array<i64: -1>, writeNext = array<i64: -1>,
      writeGo = array<i64: 0>, writeItems = [array<i64>]}
  %v2, %k2 = state_store ask(%c) go(%i) {fieldWidths = array<i64: 4>, fieldInits = [1 : i4],
      readFields = [array<i64: 0>], writeSet = array<i64: -1>, writeNext = array<i64: -1>,
      writeGo = array<i64: 0>, writeItems = [array<i64>]}
  end %v0, %k0, %v1, %k1, %v2, %k2 : <i4>, <>, <i4>, <>, <i4>, <>
}
