// RUN: dynamatic-opt %s --ftd-lower-cf-to-handshake --handshake-combine-steering-logic | FileCheck %s

// ^both is reached from ^one and from ^two, so the GAMMA on %c that chooses
// between its values is twice in the tree, below the GAMMA on %b and below the
// one on %d. They read the same, but a run of the function takes one of the
// two: a shared one leaves a token in front of the other.

// CHECK-LABEL: handshake.func @routes(
// CHECK-DAG:     %[[A:[0-9]+]] = cmpi eq
// CHECK-DAG:     %[[R:[0-9]+]] = mux %[[A]] [%[[TWO:[0-9]+]], %[[ONE:[0-9]+]]] {ftd.GAMMA
// CHECK-DAG:     %[[TWO]] = mux %{{.*}} [%{{.*}}, %[[C2:[0-9]+]]] {ftd.GAMMA
// CHECK-DAG:     %[[C2]] = mux %{{.*}} [%{{.*}}, %{{.*}}] {ftd.GAMMA
// CHECK-DAG:     %[[ONE]] = mux %{{.*}} [%{{.*}}, %[[C1:[0-9]+]]] {ftd.GAMMA
// CHECK-DAG:     %[[C1]] = mux %{{.*}} [%{{.*}}, %{{.*}}] {ftd.GAMMA
// CHECK:         end {{.*}} %[[R]], %start
func.func @routes(%x: i32, %y: i32) -> i32 {
  %a = arith.cmpi eq, %x, %y : i32
  %c = arith.cmpi sle, %x, %y : i32
  cf.cond_br %a, ^one, ^two
^one:
  %x1 = arith.addi %x, %y : i32
  %b = arith.cmpi slt, %x1, %y : i32
  cf.cond_br %b, ^both, ^join(%x1 : i32)
^two:
  %x4 = arith.muli %x, %y : i32
  %d = arith.cmpi sgt, %x4, %y : i32
  cf.cond_br %d, ^both, ^join(%x4 : i32)
^both:
  %x2 = arith.ori %x, %y : i32
  cf.cond_br %c, ^join(%x2 : i32), ^last
^last:
  %x3 = arith.andi %x, %y : i32
  cf.br ^join(%x3 : i32)
^join(%r: i32):
  return %r : i32
}
