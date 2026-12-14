// The split's and the concat's rows in the FPGA model (components.json),
// composed, not measured: a split is the eager fork's control with its data
// wires, so the fork's row; a concat the binary units' join with its data
// wires, so their valid and ready and no data delay. The placer reads both:
// the state's fields read off a split, added, and written back through a
// concat, at a period no path reaches, places nothing and keeps the units
// as they are.
//
// REQUIRES: cbc
// RUN: dynamatic-opt %s --handshake-place-buffers="algorithm=fpl22 solver=cbc timeout=30 target-period=4.0 timing-models=%dynamatic_src_root/data/components.json spec-timing-models=%dynamatic_src_root/data/spec-timing.json" --remove-operation-names 2>/dev/null | FileCheck %s

// CHECK-LABEL: handshake.func @fields
// CHECK-NOT:   buffer
// CHECK:       split
// CHECK-NOT:   buffer
// CHECK:       concat
// CHECK-NOT:   buffer
// CHECK:       end {handshake.bb
handshake.func @fields(%state: !handshake.channel<i64>, %start: !handshake.control<>, ...)
    -> (!handshake.channel<i64>, !handshake.control<>)
    attributes {argNames = ["state", "start"], resNames = ["next", "end"],
                handshake.frequencies = []} {
  %a, %b = split %state {handshake.bb = 0 : ui32, offsets = array<i64: 0, 32>} : <i64> to <i32>, <i32>
  %f:2 = fork [2] %a {handshake.bb = 0 : ui32} : <i32>
  %s = addi %f#0, %b {handshake.bb = 0 : ui32} : <i32>
  %n = concat %f#1, %s {handshake.bb = 0 : ui32} : <i32>, <i32> to <i64>
  end {handshake.bb = 0 : ui32} %n, %start : <i64>, <>
}
