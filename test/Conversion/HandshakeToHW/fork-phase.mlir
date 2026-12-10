// RUN: dynamatic-opt %s --lower-handshake-to-hw --split-input-file | FileCheck %s

// An eager fork's form (`PHASE_FORM`). From three outputs on the fork keeps
// its state against a phase unless the op's hw.parameters say 0: then it
// keeps one register an output at every size. The parameter reaches the RTL
// either way, in the unsigned encoding; a lazy fork has no state and takes
// none.

// CHECK-LABEL: hw.module @phase(
// CHECK:         hw.module.extern @handshake_fork_0({{.*}}PHASE_FORM = 1 : ui32
handshake.func @phase(%a: !handshake.channel<i10>) -> (!handshake.channel<i10>, !handshake.channel<i10>, !handshake.channel<i10>)
    attributes {argNames = ["in0"], resNames = ["out0", "out1", "out2"]} {
  %f:3 = fork [3] %a : <i10>
  end %f#0, %f#1, %f#2 : <i10>, <i10>, <i10>
}

// -----

// CHECK-LABEL: hw.module @plain(
// CHECK:         hw.module.extern @handshake_fork_0({{.*}}PHASE_FORM = 0 : ui32
handshake.func @plain(%a: !handshake.channel<i10>) -> (!handshake.channel<i10>, !handshake.channel<i10>, !handshake.channel<i10>)
    attributes {argNames = ["in0"], resNames = ["out0", "out1", "out2"]} {
  %f:3 = fork [3] %a {hw.parameters = {PHASE_FORM = 0 : i64}} : <i10>
  end %f#0, %f#1, %f#2 : <i10>, <i10>, <i10>
}

// -----

// CHECK-LABEL: hw.module @lazy(
// CHECK:         hw.module.extern @handshake_lazy_fork_0(
// CHECK-NOT:     PHASE_FORM
handshake.func @lazy(%a: !handshake.channel<i10>) -> (!handshake.channel<i10>, !handshake.channel<i10>)
    attributes {argNames = ["in0"], resNames = ["out0", "out1"]} {
  %f:2 = lazy_fork [2] %a : <i10>
  end %f#0, %f#1 : <i10>, <i10>
}
