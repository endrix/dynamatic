// The row the watched merge has in the FPGA model (components.json),
// composed, not measured (TimingInformation.md says how): the merge's row
// with a fork's added, 1.117 to 1.127 ns on the data, 1.217 ns on valid,
// 1.223 ns on ready.
//
// Two watched merges in a row, the first one's output an input of the
// second, take 2.25 ns on the data path. A placer that models only the
// data (fpga20) cuts between them at a 2.0 ns period, and so does one that
// models the handshake signals too (fpl22); at 4.0 ns neither does. With
// the row taken out of the model neither cuts at 2.0 ns (run by hand, with
// a copy of the file: p6/out/wm-lit-try).
//
// REQUIRES: cbc
// RUN: dynamatic-opt %s --handshake-place-buffers="algorithm=fpga20 solver=cbc timeout=30 target-period=2.0 timing-models=%dynamatic_src_root/data/components.json spec-timing-models=%dynamatic_src_root/data/spec-timing.json" --remove-operation-names 2>/dev/null | FileCheck %s
// RUN: dynamatic-opt %s --handshake-place-buffers="algorithm=fpl22 solver=cbc timeout=30 target-period=2.0 timing-models=%dynamatic_src_root/data/components.json spec-timing-models=%dynamatic_src_root/data/spec-timing.json" --remove-operation-names 2>/dev/null | FileCheck %s
// RUN: dynamatic-opt %s --handshake-place-buffers="algorithm=fpga20 solver=cbc timeout=30 target-period=4.0 timing-models=%dynamatic_src_root/data/components.json spec-timing-models=%dynamatic_src_root/data/spec-timing.json" --remove-operation-names 2>/dev/null | FileCheck %s --check-prefix=LOOSE
// RUN: dynamatic-opt %s --handshake-place-buffers="algorithm=fpl22 solver=cbc timeout=30 target-period=4.0 timing-models=%dynamatic_src_root/data/components.json spec-timing-models=%dynamatic_src_root/data/spec-timing.json" --remove-operation-names 2>/dev/null | FileCheck %s --check-prefix=LOOSE

// CHECK-LABEL: handshake.func @merges
// CHECK:       %[[M:.*]], %{{.*}} = watched_merge %arg0, %arg1
// CHECK:       %[[B:.*]] = buffer %[[M]]
// CHECK:       watched_merge %{{.*}}, %arg2

// (`end %`: the function's own line names its result "end" too, and a
// plain `end` would match there, leaving nothing for the NOT to look at.)
// LOOSE-LABEL: handshake.func @merges
// LOOSE:       %[[M:.*]], %{{.*}} = watched_merge %arg0, %arg1
// LOOSE-NOT:   buffer
// LOOSE:       watched_merge %[[M]], %arg2
// LOOSE:       end %
handshake.func @merges(%a: !handshake.channel<i8>, %b: !handshake.channel<i8>,
                       %c: !handshake.channel<i8>, %start: !handshake.control<>, ...)
    -> (!handshake.channel<i8>, !handshake.control<>, !handshake.control<>,
        !handshake.control<>, !handshake.control<>, !handshake.control<>)
    attributes {argNames = ["a", "b", "c", "start"],
                resNames = ["o", "la", "lb", "lm", "lc", "end"],
                handshake.frequencies = []} {
  %m, %l:2 = watched_merge %a, %b {handshake.bb = 0 : ui32} : <i8>
  %o, %k:2 = watched_merge %m, %c {handshake.bb = 0 : ui32} : <i8>
  end %o, %l#0, %l#1, %k#0, %k#1, %start : <i8>, <>, <>, <>, <>, <>
}
