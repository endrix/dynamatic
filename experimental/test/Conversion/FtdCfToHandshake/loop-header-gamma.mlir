// RUN: dynamatic-opt %s --split-input-file --ftd-lower-cf-to-handshake --handshake-combine-steering-logic | FileCheck %s

// One of two latches sends a value the loop header produces. The GAMMA that
// chooses between them is in the header too, and the value must be dropped when
// it chooses the other one (and when the loop ends), or it stays behind.

// CHECK-LABEL: handshake.func @keepOrChange(
// CHECK-DAG:     %[[S:[0-9]+]] = muli
// CHECK-DAG:     %[[MORE:[0-9]+]] = cmpi slt
// CHECK-DAG:     %[[KEEP:[0-9]+]] = cmpi eq
// CHECK-DAG:     %[[CHANGE:[0-9]+]] = noti %[[KEEP]]
// CHECK-DAG:     %[[DROP:[0-9]+]] = mux %[[MORE]] [%{{[0-9]+}}, %[[CHANGE]]]
// CHECK-DAG:     %{{.*}}, %[[KEPT:[a-zA-Z0-9_]+]] = cond_br %[[DROP]], %[[S]] {
// CHECK-DAG:     mux %[[KEEP]] [%{{.*}}, %[[KEPT]]] {ftd.GAMMA
func.func @keepOrChange(%n: i32, %x: i32) -> i32 {
  cf.br ^header(%x : i32)
^header(%v: i32):
  %s = arith.muli %v, %v : i32
  %more = arith.cmpi slt, %v, %n : i32
  cf.cond_br %more, ^body, ^exit
^body:
  %w = arith.addi %v, %v : i32
  %keep = arith.cmpi eq, %w, %n : i32
  cf.cond_br %keep, ^square, ^double
^square:
  cf.br ^header(%s : i32)
^double:
  cf.br ^header(%w : i32)
^exit:
  return %v : i32
}
