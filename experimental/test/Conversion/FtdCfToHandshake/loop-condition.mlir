// RUN: dynamatic-opt %s --ftd-lower-cf-to-handshake | FileCheck %s

// Whether the loop runs again is decided by %a and %b on one side of it, by %c
// and %d on the other. Each side reads its own two only: the others are tokens
// that do not come when it runs.

// CHECK-LABEL: handshake.func @loop(
// CHECK-DAG:     %[[SIDE:[0-9]+]] = cmpi eq
// CHECK-DAG:     %[[A:[0-9]+]] = cmpi slt
// CHECK-DAG:     %[[B:[0-9]+]] = cmpi sgt
// CHECK-DAG:     %[[C:[0-9]+]] = cmpi sle
// CHECK-DAG:     %[[D:[0-9]+]] = cmpi sge
// CHECK-DAG:     %[[AGAIN:[0-9]+]] = mux %[[SIDE]] [%[[TWO:[0-9]+]], %[[ONE:[0-9]+]]] {ftd.skip, handshake.bb = 0
// CHECK-DAG:     %[[TWO]] = mux %[[C]] [%{{[0-9]+}}, %[[D]]] {
// CHECK-DAG:     %[[ONE]] = mux %[[A]] [%{{[0-9]+}}, %[[B]]] {
// CHECK-DAG:     init %[[AGAIN]] {
func.func @loop(%n: i32, %x: i32) -> i32 {
  %c1 = arith.constant 1 : i32
  cf.br ^header(%x : i32)
^header(%i: i32):
  %next = arith.addi %i, %c1 : i32
  %side = arith.cmpi eq, %i, %n : i32
  cf.cond_br %side, ^one, ^two
^one:
  %a = arith.cmpi slt, %i, %n : i32
  cf.cond_br %a, ^one_more, ^exit
^one_more:
  %b = arith.cmpi sgt, %i, %n : i32
  cf.cond_br %b, ^header(%next : i32), ^exit
^two:
  %c = arith.cmpi sle, %i, %n : i32
  cf.cond_br %c, ^two_more, ^exit
^two_more:
  %d = arith.cmpi sge, %i, %n : i32
  cf.cond_br %d, ^header(%next : i32), ^exit
^exit:
  return %n : i32
}
