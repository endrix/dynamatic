// An elastic round's state and its view queues are sized units: each is timed
// by the entry for the smallest size at or above its own, as a fork is. A
// queue's size is the larger of its readers and its slots, since both grow
// its delays -- the readers an OR over their takes and a priority among them,
// the slots the answer's multiplexer and the head's arithmetic -- and a
// store's is the largest of its write ports, its fields and its read ports.
//
// The model in Inputs gives size 2 a 0.001 ns valid path and size 4 a 1.5 ns
// one, so two units in a row need a buffer between them only when the size-4
// entry is read. A slotless queue has rows of its own, and they are the other
// way round (1.5 ns at size 2, 0.001 at size 4), so a slotless queue timed by
// the slotted rows -- or a slotted one by the slotless rows -- gives exactly
// the opposite verdict to the one checked here.
//
// REQUIRES: cbc
// RUN: dynamatic-opt %s --split-input-file --handshake-place-buffers="algorithm=fpl22 solver=cbc timeout=30 target-period=2.0 timing-models=%S/Inputs/state-queue-sizes.json spec-timing-models=%dynamatic_src_root/data/spec-timing.json" --remove-operation-names 2>/dev/null | FileCheck %s
//
// The second run reads a model with the size-2 rows alone, where every unit
// above that size says which entry it wanted before falling back to the
// largest. That names the size each op is given directly, rather than
// through a placement, which is what the read-port dimension needs here: the
// placer does react to it, but only through the row the size picks, and in
// @store_reads the second store is size 1 and reads the cheap row, so the
// chain fits the period whatever the first store is charged.
// RUN: dynamatic-opt %s --split-input-file --handshake-place-buffers="algorithm=fpl22 solver=cbc timeout=30 target-period=2.0 timing-models=%S/Inputs/state-queue-sizes-small.json spec-timing-models=%dynamatic_src_root/data/spec-timing.json" -o /dev/null 2>&1 | FileCheck %s --check-prefix=SIZE
//
// The RATED run is the first run's model and period over the same file; only
// @rated's prefix differs, since a queue with a rated reader has no entry to
// read at any size.
// RUN: dynamatic-opt %s --split-input-file --handshake-place-buffers="algorithm=fpl22 solver=cbc timeout=30 target-period=2.0 timing-models=%S/Inputs/state-queue-sizes.json spec-timing-models=%dynamatic_src_root/data/spec-timing.json" --remove-operation-names 2>/dev/null | FileCheck %s --check-prefix=RATED

// The sizes the ops are given, split by split: @shallow's queues are size 2
// and say nothing; @deep's slots and @wide's readers make theirs size 4;
// @slotless_small's are size 2 of the slotless rows and @slotless_wide's
// size 4 of them; @store_small's is size 2, and @store_fields' fields,
// @store_reads' read ports and @store_writers' write ports each make theirs
// size 4.
// SIZE:     no timing model for "handshake.view_queue.size.4"
// SIZE:     no timing model for "handshake.view_queue.size.4"
// SIZE:     no timing model for "handshake.view_queue.no_slot.size.4"
// SIZE:     no timing model for "handshake.state_store.size.4"
// SIZE:     no timing model for "handshake.state_store.size.4"
// SIZE:     no timing model for "handshake.state_store.size.4"

// One reader and two slots: size 2, and the 0.001 ns row fits twice over.
// CHECK-LABEL: handshake.func @shallow
// CHECK-NOT:   buffer
// CHECK:       end %
handshake.func @shallow(%x: !handshake.channel<i8>, %t0: !handshake.control<>,
                        %t1: !handshake.control<>, %start: !handshake.control<>, ...)
    -> (!handshake.channel<i8>, !handshake.control<>, !handshake.control<>,
        !handshake.control<>)
    attributes {argNames = ["x", "t0", "t1", "start"],
                resNames = ["o", "k0", "k1", "end"],
                handshake.frequencies = []} {
  %o1, %k1 = view_queue %x take(%t0) {handshake.bb = 0 : ui32,
      numSlots = 2 : i64, rates = array<i64: 1>} : <i8>
  %o2, %k2 = view_queue %o1 take(%t1) {handshake.bb = 0 : ui32,
      numSlots = 2 : i64, rates = array<i64: 1>} : <i8>
  end %o2, %k1, %k2, %start : <i8>, <>, <>, <>
}

// -----

// One reader and four slots: the slots make it size 4, so the 1.5 ns row is
// read and a 2.0 ns period cuts between the two queues.
// CHECK-LABEL: handshake.func @deep
// CHECK:       %[[O:.*]], %{{.*}} = view_queue %arg0 take(%arg1)
// CHECK:       %[[B:.*]] = buffer %[[O]]
// CHECK:       view_queue %[[B]] take(%arg2)
handshake.func @deep(%x: !handshake.channel<i8>, %t0: !handshake.control<>,
                     %t1: !handshake.control<>, %start: !handshake.control<>, ...)
    -> (!handshake.channel<i8>, !handshake.control<>, !handshake.control<>,
        !handshake.control<>)
    attributes {argNames = ["x", "t0", "t1", "start"],
                resNames = ["o", "k0", "k1", "end"],
                handshake.frequencies = []} {
  %o1, %k1 = view_queue %x take(%t0) {handshake.bb = 0 : ui32,
      numSlots = 4 : i64, rates = array<i64: 1>} : <i8>
  %o2, %k2 = view_queue %o1 take(%t1) {handshake.bb = 0 : ui32,
      numSlots = 4 : i64, rates = array<i64: 1>} : <i8>
  end %o2, %k1, %k2, %start : <i8>, <>, <>, <>
}

// -----

// Four readers and one slot: the readers make it size 4. Each queue takes
// from arguments of its own, and every result it does not use is sunk: a
// value in a handshake function has exactly one use.
// CHECK-LABEL: handshake.func @wide
// CHECK:       %[[O:.*]]:4, %{{.*}} = view_queue %arg0 take(%arg1, %arg2, %arg3, %arg4)
// CHECK:       %[[B:.*]] = buffer %[[O]]#0
// CHECK:       view_queue %[[B]] take(
handshake.func @wide(%x: !handshake.channel<i8>, %a0: !handshake.control<>,
                       %a1: !handshake.control<>, %a2: !handshake.control<>,
                       %a3: !handshake.control<>, %b0: !handshake.control<>,
                       %b1: !handshake.control<>, %b2: !handshake.control<>,
                       %b3: !handshake.control<>, %start: !handshake.control<>, ...)
    -> (!handshake.channel<i8>, !handshake.control<>)
    attributes {argNames = ["x", "a0", "a1", "a2", "a3", "b0", "b1", "b2", "b3", "start"],
                resNames = ["o", "end"],
                handshake.frequencies = []} {
  %o1:4, %k1:4 = view_queue %x take(%a0, %a1, %a2, %a3) {handshake.bb = 0 : ui32,
      numSlots = 1 : i64, rates = array<i64: 1, 1, 1, 1>} : <i8>
  %o2:4, %k2:4 = view_queue %o1#0 take(%b0, %b1, %b2, %b3) {handshake.bb = 0 : ui32,
      numSlots = 1 : i64, rates = array<i64: 1, 1, 1, 1>} : <i8>
  sink %o1#1 {handshake.bb = 0 : ui32} : <i8>
  sink %o1#2 {handshake.bb = 0 : ui32} : <i8>
  sink %o1#3 {handshake.bb = 0 : ui32} : <i8>
  sink %o2#1 {handshake.bb = 0 : ui32} : <i8>
  sink %o2#2 {handshake.bb = 0 : ui32} : <i8>
  sink %o2#3 {handshake.bb = 0 : ui32} : <i8>
  sink %k1#0 {handshake.bb = 0 : ui32} : <>
  sink %k1#1 {handshake.bb = 0 : ui32} : <>
  sink %k1#2 {handshake.bb = 0 : ui32} : <>
  sink %k1#3 {handshake.bb = 0 : ui32} : <>
  sink %k2#0 {handshake.bb = 0 : ui32} : <>
  sink %k2#1 {handshake.bb = 0 : ui32} : <>
  sink %k2#2 {handshake.bb = 0 : ui32} : <>
  sink %k2#3 {handshake.bb = 0 : ui32} : <>
  end %o2#0, %start : <i8>, <>
}

// -----

// No slot and two readers: the slotless rows are read, where size 2 is the
// dear one, so a buffer goes in where a slotted queue of the same size has
// none (@shallow).
// CHECK-LABEL: handshake.func @slotless_small
// CHECK:       %[[O:.*]], %{{.*}} = view_queue %arg0 take(%arg1)
// CHECK:       %[[B:.*]] = buffer %[[O]]
// CHECK:       view_queue %[[B]] take(%arg2)
handshake.func @slotless_small(%x: !handshake.channel<i8>, %t0: !handshake.control<>,
                               %t1: !handshake.control<>, %start: !handshake.control<>, ...)
    -> (!handshake.channel<i8>, !handshake.control<>, !handshake.control<>,
        !handshake.control<>)
    attributes {argNames = ["x", "t0", "t1", "start"],
                resNames = ["o", "k0", "k1", "end"],
                handshake.frequencies = []} {
  %o1, %k1 = view_queue %x take(%t0) {handshake.bb = 0 : ui32,
      numSlots = 0 : i64, rates = array<i64: 1>} : <i8>
  %o2, %k2 = view_queue %o1 take(%t1) {handshake.bb = 0 : ui32,
      numSlots = 0 : i64, rates = array<i64: 1>} : <i8>
  end %o2, %k1, %k2, %start : <i8>, <>, <>, <>
}

// -----

// No slot and four readers: the slotless row at size 4 is the cheap one, so
// nothing is placed where a slotted queue of that size is cut (@wide).
// CHECK-LABEL: handshake.func @slotless_wide
// CHECK-NOT:   buffer
// CHECK:       end %
handshake.func @slotless_wide(%x: !handshake.channel<i8>, %a0: !handshake.control<>,
                       %a1: !handshake.control<>, %a2: !handshake.control<>,
                       %a3: !handshake.control<>, %b0: !handshake.control<>,
                       %b1: !handshake.control<>, %b2: !handshake.control<>,
                       %b3: !handshake.control<>, %start: !handshake.control<>, ...)
    -> (!handshake.channel<i8>, !handshake.control<>)
    attributes {argNames = ["x", "a0", "a1", "a2", "a3", "b0", "b1", "b2", "b3", "start"],
                resNames = ["o", "end"],
                handshake.frequencies = []} {
  %o1:4, %k1:4 = view_queue %x take(%a0, %a1, %a2, %a3) {handshake.bb = 0 : ui32,
      numSlots = 0 : i64, rates = array<i64: 1, 1, 1, 1>} : <i8>
  %o2:4, %k2:4 = view_queue %o1#0 take(%b0, %b1, %b2, %b3) {handshake.bb = 0 : ui32,
      numSlots = 0 : i64, rates = array<i64: 1, 1, 1, 1>} : <i8>
  sink %o1#1 {handshake.bb = 0 : ui32} : <i8>
  sink %o1#2 {handshake.bb = 0 : ui32} : <i8>
  sink %o1#3 {handshake.bb = 0 : ui32} : <i8>
  sink %o2#1 {handshake.bb = 0 : ui32} : <i8>
  sink %o2#2 {handshake.bb = 0 : ui32} : <i8>
  sink %o2#3 {handshake.bb = 0 : ui32} : <i8>
  sink %k1#0 {handshake.bb = 0 : ui32} : <>
  sink %k1#1 {handshake.bb = 0 : ui32} : <>
  sink %k1#2 {handshake.bb = 0 : ui32} : <>
  sink %k1#3 {handshake.bb = 0 : ui32} : <>
  sink %k2#0 {handshake.bb = 0 : ui32} : <>
  sink %k2#1 {handshake.bb = 0 : ui32} : <>
  sink %k2#2 {handshake.bb = 0 : ui32} : <>
  sink %k2#3 {handshake.bb = 0 : ui32} : <>
  end %o2#0, %start : <i8>, <>
}

// -----

// Two fields, one write port, one read port: size 2.
// CHECK-LABEL: handshake.func @store_small
// CHECK-NOT:   buffer
// CHECK:       end %
handshake.func @store_small(%a: !handshake.control<>, %g: !handshake.control<>,
                            %b: !handshake.control<>, %start: !handshake.control<>, ...)
    -> (!handshake.channel<i8>, !handshake.channel<i8>, !handshake.control<>,
        !handshake.control<>)
    attributes {argNames = ["a", "g", "b", "start"],
                resNames = ["v1", "v2", "k2", "end"],
                handshake.frequencies = []} {
  %v1, %k1 = state_store ask(%a) go(%g) {handshake.bb = 0 : ui32,
      fieldWidths = array<i64: 4, 4>, fieldInits = [0 : i4, 0 : i4],
      readFields = [array<i64: 0, 1>], writeSet = array<i64: -1>,
      writeNext = array<i64: -1>, writeGo = array<i64: 0>, writeItems = [array<i64>]}
  %v2, %k2 = state_store ask(%b) go(%k1) {handshake.bb = 0 : ui32,
      fieldWidths = array<i64: 4, 4>, fieldInits = [0 : i4, 0 : i4],
      readFields = [array<i64: 0, 1>], writeSet = array<i64: -1>,
      writeNext = array<i64: -1>, writeGo = array<i64: 0>, writeItems = [array<i64>]}
  end %v1, %v2, %k2, %start : <i8>, <i8>, <>, <>
}

// -----

// Four fields: the fields make it size 4, so the 1.5 ns row is read.
// CHECK-LABEL: handshake.func @store_fields
// CHECK:       %{{.*}}, %[[K:.*]] = state_store ask(%arg0) go(%arg1)
// CHECK:       %[[B:.*]] = buffer %[[K]]
// CHECK:       state_store ask(%arg2) go(%[[B]])
handshake.func @store_fields(%a: !handshake.control<>, %g: !handshake.control<>,
                             %b: !handshake.control<>, %start: !handshake.control<>, ...)
    -> (!handshake.channel<i16>, !handshake.channel<i16>, !handshake.control<>,
        !handshake.control<>)
    attributes {argNames = ["a", "g", "b", "start"],
                resNames = ["v1", "v2", "k2", "end"],
                handshake.frequencies = []} {
  %v1, %k1 = state_store ask(%a) go(%g) {handshake.bb = 0 : ui32,
      fieldWidths = array<i64: 4, 4, 4, 4>,
      fieldInits = [0 : i4, 0 : i4, 0 : i4, 0 : i4],
      readFields = [array<i64: 0, 1, 2, 3>], writeSet = array<i64: -1>,
      writeNext = array<i64: -1>, writeGo = array<i64: 0>, writeItems = [array<i64>]}
  %v2, %k2 = state_store ask(%b) go(%k1) {handshake.bb = 0 : ui32,
      fieldWidths = array<i64: 4, 4, 4, 4>,
      fieldInits = [0 : i4, 0 : i4, 0 : i4, 0 : i4],
      readFields = [array<i64: 0, 1, 2, 3>], writeSet = array<i64: -1>,
      writeNext = array<i64: -1>, writeGo = array<i64: 0>, writeItems = [array<i64>]}
  end %v1, %v2, %k2, %start : <i16>, <i16>, <>, <>
}

// -----

// One field and four read ports: the read ports make it size 4 (the SIZE run
// above shows it asking for that entry). The registers drive one answer per
// port, which is why the port count sizes the unit. Nothing is placed here
// because the SECOND store has one field and one read port, so it is size 1
// and takes the cheap size-2 row; give it four read ports too and a buffer
// appears. Only the size is checked here.
// CHECK-LABEL: handshake.func @store_reads
// CHECK:       state_store ask(%arg0, %arg1, %arg2, %arg3)
handshake.func @store_reads(%a0: !handshake.control<>, %a1: !handshake.control<>,
                            %a2: !handshake.control<>, %a3: !handshake.control<>,
                            %g: !handshake.control<>, %b: !handshake.control<>,
                            %start: !handshake.control<>, ...)
    -> (!handshake.channel<i4>, !handshake.channel<i4>, !handshake.control<>,
        !handshake.control<>)
    attributes {argNames = ["a0", "a1", "a2", "a3", "g", "b", "start"],
                resNames = ["v1", "v2", "k2", "end"],
                handshake.frequencies = []} {
  %v1:4, %k1 = state_store ask(%a0, %a1, %a2, %a3) go(%g) {handshake.bb = 0 : ui32,
      fieldWidths = array<i64: 4>, fieldInits = [0 : i4],
      readFields = [array<i64: 0>, array<i64: 0>, array<i64: 0>, array<i64: 0>],
      writeSet = array<i64: -1>, writeNext = array<i64: -1>,
      writeGo = array<i64: 0>, writeItems = [array<i64>]}
  %v2, %k2 = state_store ask(%b) go(%k1) {handshake.bb = 0 : ui32,
      fieldWidths = array<i64: 4>, fieldInits = [0 : i4],
      readFields = [array<i64: 0>], writeSet = array<i64: -1>,
      writeNext = array<i64: -1>, writeGo = array<i64: 0>, writeItems = [array<i64>]}
  sink %v1#1 {handshake.bb = 0 : ui32} : <i4>
  sink %v1#2 {handshake.bb = 0 : ui32} : <i4>
  sink %v1#3 {handshake.bb = 0 : ui32} : <i4>
  end %v1#0, %v2, %k2, %start : <i4>, <i4>, <>, <>
}

// -----

// One field, one read port and four write ports: the write ports make it
// size 4. Each port carries a `go` of its own, as an exported store's ports
// do. Both stores here are four ports wide -- the second's gos are the
// first's acknowledgments -- so the chain is two dear rows and the period
// cuts it, which a size that ignored the write ports would not do.
// CHECK-LABEL: handshake.func @store_writers
// CHECK:       %{{.*}}, %[[K:.*]]:4 = state_store ask(%arg0) go(%arg1, %arg2, %arg3, %arg4)
// CHECK:       %[[B:.*]] = buffer %[[K]]#0
// CHECK:       state_store ask(%arg5) go(%[[B]],
handshake.func @store_writers(%a: !handshake.control<>, %g0: !handshake.control<>,
                              %g1: !handshake.control<>, %g2: !handshake.control<>,
                              %g3: !handshake.control<>, %b: !handshake.control<>,
                              %start: !handshake.control<>, ...)
    -> (!handshake.channel<i4>, !handshake.channel<i4>, !handshake.control<>,
        !handshake.control<>, !handshake.control<>, !handshake.control<>,
        !handshake.control<>)
    attributes {argNames = ["a", "g0", "g1", "g2", "g3", "b", "start"],
                resNames = ["v1", "v2", "k0", "k1", "k2", "k3", "end"],
                handshake.frequencies = []} {
  %v1, %k1:4 = state_store ask(%a) go(%g0, %g1, %g2, %g3) {handshake.bb = 0 : ui32,
      fieldWidths = array<i64: 4>, fieldInits = [0 : i4],
      readFields = [array<i64: 0>], writeSet = array<i64: -1, -1, -1, -1>,
      writeNext = array<i64: -1, -1, -1, -1>,
      writeGo = array<i64: 0, 1, 2, 3>,
      writeItems = [array<i64>, array<i64>, array<i64>, array<i64>]}
  %v2, %k2:4 = state_store ask(%b) go(%k1#0, %k1#1, %k1#2, %k1#3)
      {handshake.bb = 0 : ui32,
      fieldWidths = array<i64: 4>, fieldInits = [0 : i4],
      readFields = [array<i64: 0>], writeSet = array<i64: -1, -1, -1, -1>,
      writeNext = array<i64: -1, -1, -1, -1>,
      writeGo = array<i64: 0, 1, 2, 3>,
      writeItems = [array<i64>, array<i64>, array<i64>, array<i64>]}
  end %v1, %v2, %k2#0, %k2#1, %k2#2, %k2#3, %start : <i4>, <i4>, <>, <>, <>, <>, <>
}

// -----

// A reader of a rate above one takes its tokens serially and waits for the
// whole rate, which no characterized shape is: its `owe` counter drives the
// same address arithmetic the depth does, and the two do not compose, so
// `getModel` returns no entry for such a queue rather than a number that is
// too small. Two of them in a row are therefore timed at nothing and no
// buffer is placed, where the same pair at rate one is cut (@deep).
// RATED-LABEL: handshake.func @rated
// RATED-NOT:   buffer
// RATED:       end %
handshake.func @rated(%x: !handshake.channel<i8>, %t0: !handshake.control<>,
                      %t1: !handshake.control<>, %start: !handshake.control<>, ...)
    -> (!handshake.channel<i8>, !handshake.control<>, !handshake.control<>,
        !handshake.control<>)
    attributes {argNames = ["x", "t0", "t1", "start"],
                resNames = ["o", "k0", "k1", "end"],
                handshake.frequencies = []} {
  %o1, %k1 = view_queue %x take(%t0) {handshake.bb = 0 : ui32,
      numSlots = 4 : i64, rates = array<i64: 2>, serial = array<i64: 0>,
      waitWhole = array<i64: 0>} : <i8>
  %o2, %k2 = view_queue %o1 take(%t1) {handshake.bb = 0 : ui32,
      numSlots = 4 : i64, rates = array<i64: 2>, serial = array<i64: 0>,
      waitWhole = array<i64: 0>} : <i8>
  end %o2, %k1, %k2, %start : <i8>, <>, <>, <>
}
