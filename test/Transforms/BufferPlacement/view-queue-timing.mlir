// The view queue's row in the FPGA model (components.json). It is composed,
// not measured: latency 0, so the placer keeps every operand-result pair a
// combinational path, as it does for a unit with no row; the mux's 1.117 ns
// (a LUT level with its routing) on the valid and ready paths, where a take
// request reaches its tokens' valid in the cycle it arrives; and no data
// delay, since no data path runs from an input to an output (the tokens and
// the answers leave registers). A placer that models the handshake signals
// (fpl22) reads it: two queues in a row, the first one's reader pushing its
// tokens into the second, take 2.234 ns on the valid path, which a 2.0 ns
// period cuts between them and a 4.0 ns one does not. With the row's valid
// and ready at zero, or no row, nothing is placed at 2.0 ns either.
//
// REQUIRES: cbc
// RUN: dynamatic-opt %s --handshake-place-buffers="algorithm=fpl22 solver=cbc timeout=30 target-period=2.0 timing-models=%dynamatic_src_root/data/components.json spec-timing-models=%dynamatic_src_root/data/spec-timing.json" --remove-operation-names 2>/dev/null | FileCheck %s
// RUN: dynamatic-opt %s --handshake-place-buffers="algorithm=fpl22 solver=cbc timeout=30 target-period=4.0 timing-models=%dynamatic_src_root/data/components.json spec-timing-models=%dynamatic_src_root/data/spec-timing.json" --remove-operation-names 2>/dev/null | FileCheck %s --check-prefix=LOOSE

// CHECK-LABEL: handshake.func @chain
// CHECK:       %[[O:.*]], %{{.*}} = view_queue %arg0 take(%arg1)
// CHECK:       %[[B:.*]] = buffer %[[O]]
// CHECK:       view_queue %{{.*}} take(%arg2)

// (`end %`: the function's own line names its result "end" too, and a
// plain `end` would match there, leaving nothing for the NOT to look at.)
// LOOSE-LABEL: handshake.func @chain
// LOOSE-NOT:   buffer
// LOOSE:       end %
handshake.func @chain(%x: !handshake.channel<i8>, %t1: !handshake.control<>,
                      %t2: !handshake.control<>, %start: !handshake.control<>, ...)
    -> (!handshake.channel<i8>, !handshake.control<>, !handshake.control<>,
        !handshake.control<>)
    attributes {argNames = ["x", "t1", "t2", "start"],
                resNames = ["o", "k1", "k2", "end"],
                handshake.frequencies = []} {
  %o1, %k1 = view_queue %x take(%t1) {handshake.bb = 0 : ui32,
      numSlots = 2 : i64, rates = array<i64: 1>} : <i8>
  %o2, %k2 = view_queue %o1 take(%t2) {handshake.bb = 0 : ui32,
      numSlots = 2 : i64, rates = array<i64: 1>} : <i8>
  end %o2, %k1, %k2, %start : <i8>, <>, <>, <>
}
