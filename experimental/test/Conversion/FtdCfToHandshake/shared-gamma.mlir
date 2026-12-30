// RUN: dynamatic-opt %s --split-input-file --ftd-lower-cf-to-handshake --handshake-combine-steering-logic | FileCheck %s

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

// -----

// ^after runs whether the loop does or not, so the tests of ^head and ^loop
// choose between trees that read the same: they are bypassed, and one tree is
// left. The condition of ^loop has a token per iteration, and the GAMMA it
// would select takes one.

// CHECK-LABEL: handshake.func @loopExit(
// CHECK-COUNT-3: {ftd.GAMMA
// CHECK-NOT:     {ftd.GAMMA
func.func @loopExit(%x: i32, %y: i32) -> i32 {
  %a = arith.cmpi eq, %x, %y : i32
  cf.cond_br %a, ^head, ^join(%y : i32)
^head:
  %b = arith.cmpi slt, %x, %y : i32
  cf.cond_br %b, ^after, ^loop(%x : i32)
^loop(%i: i32):
  %next = arith.addi %i, %y : i32
  %more = arith.cmpi slt, %next, %y : i32
  cf.cond_br %more, ^loop(%next : i32), ^after
^after:
  %c = arith.cmpi sgt, %x, %y : i32
  cf.cond_br %c, ^one, ^two
^one:
  %x1 = arith.ori %x, %y : i32
  cf.br ^join(%x1 : i32)
^two:
  %x2 = arith.andi %x, %y : i32
  %d = arith.cmpi ne, %x2, %y : i32
  cf.cond_br %d, ^three, ^join(%x2 : i32)
^three:
  %x3 = arith.xori %x, %y : i32
  cf.br ^join(%x3 : i32)
^join(%r: i32):
  return %r : i32
}
