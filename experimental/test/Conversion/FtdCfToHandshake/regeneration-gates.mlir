// RUN: dynamatic-opt %s --split-input-file --ftd-lower-cf-to-handshake --handshake-combine-steering-logic | FileCheck %s

// A gate in a loop takes a value from before the loop in every iteration, like
// any other operation, and needs it regenerated.

// CHECK-LABEL: handshake.func @gammaInLoop(
// CHECK-DAG:     %[[X:[0-9]+]] = mux %{{.*}} [%in1, %[[AGAIN:[a-zA-Z0-9_]+]]] {ftd.regen
// CHECK-DAG:     %[[AGAIN]], %{{.*}} = cond_br %{{.*}}, %[[X]] {
// CHECK-DAG:     %[[P:[0-9]+]] = cmpi slt, %{{.*}}, %[[AGAIN]] {
// CHECK-DAG:     %[[TAKEN:[a-zA-Z0-9_]+]], %{{.*}} = cond_br %[[P]], %[[AGAIN]] {
// CHECK-DAG:     mux %[[P]] [%{{.*}}, %[[TAKEN]]] {ftd.GAMMA
func.func @gammaInLoop(%n: i32, %x: i32) -> i32 {
  %c0 = arith.constant 0 : i32
  cf.br ^header(%c0 : i32)
^header(%i: i32):
  %more = arith.cmpi slt, %i, %n : i32
  cf.cond_br %more, ^body, ^exit
^body:
  %p = arith.cmpi slt, %i, %x : i32
  cf.cond_br %p, ^latch(%x : i32), ^other
^other:
  %t = arith.muli %i, %i : i32
  cf.br ^latch(%t : i32)
^latch(%v: i32):
  %next = arith.addi %i, %v : i32
  cf.br ^header(%next : i32)
^exit:
  return %i : i32
}
