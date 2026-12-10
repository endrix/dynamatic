// The two rows the elastic round's new units have in the FPGA model
// (components.json), composed, not measured (TimingInformation.md says how).
//
// handshake.state_store: latency 0, 1.117 ns on the valid path (a write
// port's channels reach its acknowledgment's valid through one LUT), no
// ready or data delay. A placer that models the handshake signals (fpl22)
// reads it: two stores in a row, the first one's acknowledgment the second
// one's go, take 2.234 ns on the valid path, which a 2.0 ns period cuts
// between them and a 4.0 ns one does not.
//
// handshake.view_queue.no_slot, the row TimingDatabase::getModel takes for
// a view queue with no slot: as the view queue's, and 1.117 ns of data delay
// besides, since a take's token is `ins` itself. A placer that models only
// the data (fpga20) reads it: two views with no slot in a row, the first
// one's reader the second one's ins, take 2.234 ns on the data path and are
// cut at 2.0 ns; two queues of two slots, whose tokens leave registers (the
// base row, no data delay), are not.
//
// With the store's row taken out or its delays zeroed, the stores are not
// cut at 2.0 ns; with the no-slot row taken out, the views fall to the base
// row and are not cut under fpga20 either (p6/timing-controls.sh ran those).
//
// REQUIRES: cbc
// RUN: dynamatic-opt %s --handshake-place-buffers="algorithm=fpl22 solver=cbc timeout=30 target-period=2.0 timing-models=%dynamatic_src_root/data/components.json spec-timing-models=%dynamatic_src_root/data/spec-timing.json" --remove-operation-names 2>/dev/null | FileCheck %s
// RUN: dynamatic-opt %s --handshake-place-buffers="algorithm=fpl22 solver=cbc timeout=30 target-period=4.0 timing-models=%dynamatic_src_root/data/components.json spec-timing-models=%dynamatic_src_root/data/spec-timing.json" --remove-operation-names 2>/dev/null | FileCheck %s --check-prefix=LOOSE
// RUN: dynamatic-opt %s --handshake-place-buffers="algorithm=fpga20 solver=cbc timeout=30 target-period=2.0 timing-models=%dynamatic_src_root/data/components.json spec-timing-models=%dynamatic_src_root/data/spec-timing.json" --remove-operation-names 2>/dev/null | FileCheck %s --check-prefix=DATA

// CHECK-LABEL: handshake.func @stores
// CHECK:       %{{.*}}, %[[K:.*]] = state_store ask(%arg0) go(%arg1)
// CHECK:       %[[B:.*]] = buffer %[[K]]
// CHECK:       state_store ask(%arg2) go(%[[B]])

// (`end %`: the function's own line names its result "end" too, and a
// plain `end` would match there, leaving nothing for the NOT to look at.)
// LOOSE-LABEL: handshake.func @stores
// LOOSE-NOT:   buffer
// LOOSE:       end %

// DATA-LABEL:  handshake.func @stores
// DATA-NOT:    buffer
// DATA:        end %
// DATA-LABEL:  handshake.func @views
// DATA:        %[[O:.*]], %{{.*}} = view_queue %arg0 take(%arg1)
// DATA:        %[[B:.*]] = buffer %[[O]]
// DATA:        view_queue %[[B]] take(%arg2)
// DATA-LABEL:  handshake.func @queues
// DATA-NOT:    buffer
// DATA:        end %
handshake.func @stores(%a: !handshake.control<>, %g: !handshake.control<>,
                       %b: !handshake.control<>, %start: !handshake.control<>, ...)
    -> (!handshake.channel<i4>, !handshake.channel<i4>, !handshake.control<>,
        !handshake.control<>)
    attributes {argNames = ["a", "g", "b", "start"],
                resNames = ["v1", "v2", "k2", "end"],
                handshake.frequencies = []} {
  %v1, %k1 = state_store ask(%a) go(%g) {handshake.bb = 0 : ui32,
      fieldWidths = array<i64: 4>, fieldInits = [0 : i4],
      readFields = [array<i64: 0>], writeSet = array<i64: -1>,
      writeNext = array<i64: -1>, writeGo = array<i64: 0>, writeItems = [array<i64>]}
  %v2, %k2 = state_store ask(%b) go(%k1) {handshake.bb = 0 : ui32,
      fieldWidths = array<i64: 4>, fieldInits = [0 : i4],
      readFields = [array<i64: 0>], writeSet = array<i64: -1>,
      writeNext = array<i64: -1>, writeGo = array<i64: 0>, writeItems = [array<i64>]}
  end %v1, %v2, %k2, %start : <i4>, <i4>, <>, <>
}
handshake.func @views(%x: !handshake.channel<i8>, %t1: !handshake.control<>,
                      %t2: !handshake.control<>, %start: !handshake.control<>, ...)
    -> (!handshake.channel<i8>, !handshake.control<>, !handshake.control<>,
        !handshake.control<>)
    attributes {argNames = ["x", "t1", "t2", "start"],
                resNames = ["o", "k1", "k2", "end"],
                handshake.frequencies = []} {
  %o1, %k1 = view_queue %x take(%t1) {handshake.bb = 0 : ui32,
      numSlots = 0 : i64, rates = array<i64: 1>} : <i8>
  %o2, %k2 = view_queue %o1 take(%t2) {handshake.bb = 0 : ui32,
      numSlots = 0 : i64, rates = array<i64: 1>} : <i8>
  end %o2, %k1, %k2, %start : <i8>, <>, <>, <>
}
handshake.func @queues(%x: !handshake.channel<i8>, %t1: !handshake.control<>,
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
