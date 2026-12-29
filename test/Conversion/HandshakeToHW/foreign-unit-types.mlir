// RUN: dynamatic-opt %s --lower-handshake-to-hw --allow-unregistered-dialect | FileCheck %s

// A unit of another dialect stays in the module with its own types. A channel
// of floats is one of its bits everywhere else, so the unit reads and makes it
// through casts, for its own lowering to remove; an integer channel and a
// control need none.
// CHECK-LABEL: hw.module @floats(in %x : !handshake.channel<i32>, in %n : !handshake.channel<i8>, in %c : !handshake.control<>,
// CHECK:         %[[X:.*]] = builtin.unrealized_conversion_cast %x : !handshake.channel<i32> to !handshake.channel<f32>
// CHECK:         %[[U:.*]]:2 = "other.unit"(%[[X]], %n, %c)
// CHECK-SAME:      (!handshake.channel<f32>, !handshake.channel<i8>, !handshake.control<>) -> (!handshake.channel<f32>, !handshake.channel<i8>)
// CHECK:         %[[Y:.*]] = builtin.unrealized_conversion_cast %[[U]]#0 : !handshake.channel<f32> to !handshake.channel<i32>
// CHECK:         hw.output %[[Y]], %[[U]]#1
handshake.func @floats(%x: !handshake.channel<f32>, %n: !handshake.channel<i8>, %c: !handshake.control<>, ...)
    -> (!handshake.channel<f32>, !handshake.channel<i8>)
    attributes {argNames = ["x", "n", "c"], resNames = ["y", "m"]} {
  %u:2 = "other.unit"(%x, %n, %c) {handshake.name = "unit0"}
      : (!handshake.channel<f32>, !handshake.channel<i8>, !handshake.control<>)
      -> (!handshake.channel<f32>, !handshake.channel<i8>)
  end {handshake.name = "end0"} %u#0, %u#1 : <f32>, <i8>
}
