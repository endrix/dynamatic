// RUN: dynamatic-opt %s --handshake-combine-steering-logic | FileCheck %s

// All values a loop regenerates share the loop's init. Of the four muxes below,
// only the two that regenerate %p are redundant. The third one regenerates a
// value %p selects, but is not %p, and the last one starts from the same value
// but is sent another one by the latch, on a branch it is the condition of.
// Merging them on having %p somewhere upstream gave their consumers the wrong
// value, or one of the wrong type.

// CHECK-LABEL:   handshake.func @regenerated(
// CHECK-DAG:       %[[I:.*]] = init %c {
// CHECK-DAG:       %[[G:.*]] = mux %p [%x, %y] {handshake.bb = 0
// CHECK-DAG:       %[[P:.*]] = mux %[[I]] [%p, %[[PT:[a-zA-Z0-9_]+]]] {handshake.bb = 1
// CHECK-DAG:       %[[PT]], %[[PF:[a-zA-Z0-9_]+]] = cond_br %c, %[[P]] {
// CHECK-DAG:       %[[V:.*]] = mux %[[I]] [%[[G]], %[[VT:[a-zA-Z0-9_]+]]] {handshake.bb = 1
// CHECK-DAG:       %[[VT]], %[[VF:[a-zA-Z0-9_]+]] = cond_br %c, %[[V]] {
// CHECK-DAG:       %[[M:.*]] = mux %[[I]] [%p, %[[MT:[a-zA-Z0-9_]+]]] {handshake.bb = 1
// CHECK-DAG:       %[[MT]], %[[MF:[a-zA-Z0-9_]+]] = cond_br %[[M]], %z {
// CHECK:           end {{.*}} %[[PF]], %[[PF]], %[[VF]], %[[MF]], %start
handshake.func @regenerated(%c: <i1>, %p: <i1>, %x: <i1>, %y: <i1>, %z: <i1>, %start: <>) -> (<i1>, <i1>, <i1>, <i1>, <>) {
  %g = mux %p [%x, %y] {handshake.bb = 0 : ui32, handshake.name = "gamma"} : <i1>, [<i1>, <i1>] to <i1>
  %i = init %c {handshake.bb = 1 : ui32, handshake.name = "init0"} : <i1>
  %p1 = mux %i [%p, %p1T] {handshake.bb = 1 : ui32, handshake.name = "regen_p1"} : <i1>, [<i1>, <i1>] to <i1>
  %p1T, %p1F = cond_br %c, %p1 {handshake.bb = 1 : ui32, handshake.name = "br_p1"} : <i1>, <i1>
  %p2 = mux %i [%p, %p2T] {handshake.bb = 1 : ui32, handshake.name = "regen_p2"} : <i1>, [<i1>, <i1>] to <i1>
  %p2T, %p2F = cond_br %c, %p2 {handshake.bb = 1 : ui32, handshake.name = "br_p2"} : <i1>, <i1>
  %v = mux %i [%g, %vT] {handshake.bb = 1 : ui32, handshake.name = "regen_v"} : <i1>, [<i1>, <i1>] to <i1>
  %vT, %vF = cond_br %c, %v {handshake.bb = 1 : ui32, handshake.name = "br_v"} : <i1>, <i1>
  %m = mux %i [%p, %mT] {handshake.bb = 1 : ui32, handshake.name = "mu"} : <i1>, [<i1>, <i1>] to <i1>
  %mT, %mF = cond_br %m, %z {handshake.bb = 1 : ui32, handshake.name = "br_m"} : <i1>, <i1>
  end {handshake.bb = 2 : ui32, handshake.name = "end0"} %p1F, %p2F, %vF, %mF, %start : <i1>, <i1>, <i1>, <i1>, <>
}
