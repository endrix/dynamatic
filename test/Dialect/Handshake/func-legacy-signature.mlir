// RUN: dynamatic-opt %s --split-input-file | FileCheck %s
// RUN: dynamatic-opt %s --split-input-file | dynamatic-opt --split-input-file | FileCheck %s

// The form handshake.func was printed in before the port names moved next to
// the ports: types with their dialect prefix, a trailing `...`, and the names
// as attributes. It is still read, and printed in the current form.

// CHECK-LABEL: handshake.func @legacy(%a: <i32>, %m: memref<4xi32>, %start: <>) -> (res: <i32>, done: <>) {
// CHECK-NEXT:    end %a, %start : <i32>, <>
handshake.func @legacy(%arg0: !handshake.channel<i32>, %arg1: memref<4xi32>, %arg2: !handshake.control<>, ...) -> (!handshake.channel<i32>, !handshake.control<>) attributes {argNames = ["a", "m", "start"], resNames = ["res", "done"]} {
  end %arg0, %arg2 : <i32>, <>
}

// -----

// Without names, the arguments are named by their SSA names
// CHECK-LABEL: handshake.func @legacyUnnamed(%a: <i32>, %start: <>) -> (out0: <i32>, out1: <>) {
handshake.func @legacyUnnamed(%a: !handshake.channel<i32>, %start: !handshake.control<>, ...) -> (!handshake.channel<i32>, !handshake.control<>) {
  end %a, %start : <i32>, <>
}

// -----

// A declaration
// CHECK-LABEL: handshake.func private @legacyExternal(<i32>, <>) -> (res: <>) attributes {argNames = ["a", "start"]}
handshake.func private @legacyExternal(!handshake.channel<i32>, !handshake.control<>, ...) -> !handshake.control<> attributes {argNames = ["a", "start"], resNames = ["res"]}

// -----

// No argument but the `...`
// CHECK-LABEL: handshake.func @legacyNoArguments() -> (out0: <>) {
handshake.func @legacyNoArguments(...) -> !handshake.control<> {
  %0 = source : <>
  end %0 : <>
}
