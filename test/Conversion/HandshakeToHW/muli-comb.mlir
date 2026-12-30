// RUN: dynamatic-opt --lower-handshake-to-hw %s | FileCheck %s

// The product of no latency (IMPL "comb"): a muli whose hw.parameters name
// it, of latency 0, reaches the RTL config with both.

// CHECK: hw.module.extern @handshake_muli_0({{.*}}) attributes {hw.name = "handshake.muli", hw.parameters = {DATA_TYPE = !handshake.channel<i16>, IMPL = "comb", LATENCY = 0 : ui32, STEP = 1 : ui32}}

handshake.func @comb(%a: !handshake.channel<i16>, %b: !handshake.channel<i16>, %start: !handshake.control<>, ...) -> (!handshake.channel<i16>, !handshake.control<>) attributes {argNames = ["a", "b", "start"], resNames = ["p", "end"]} {
  %p = muli %a, %b {handshake.name = "mul0", latency = 0, hw.parameters = {IMPL = "comb"}} : <i16>
  end {handshake.name = "end0"} %p, %start : <i16>, <>
}
