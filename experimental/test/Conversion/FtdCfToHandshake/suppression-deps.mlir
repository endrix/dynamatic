// The suppression of a value for a GAMMA reads the control dependences of the
// blocks that steer the GAMMA. It once read them from a freed set, which
// dropped some of them or crashed on some runs only. The second RUN line fills
// freed memory with a pattern (glibc's MALLOC_PERTURB_; other C libraries
// ignore it), with which such a read fails on every run.
//
// RUN: dynamatic-opt %s --ftd-lower-cf-to-handshake --handshake-combine-steering-logic | FileCheck %s
// RUN: env MALLOC_PERTURB_=165 dynamatic-opt %s --ftd-lower-cf-to-handshake --handshake-combine-steering-logic | FileCheck %s

// %x is taken when %p and then %q hold.

// CHECK-LABEL: handshake.func @choice(
// CHECK-DAG:     %[[X:[0-9]+]] = muli
// CHECK-DAG:     %[[P:[0-9]+]] = cmpi slt, %in0, %in1
// CHECK-DAG:     %[[XP:[a-zA-Z0-9_]+]], %{{.*}} = cond_br %[[P]], %[[X]] {
// CHECK-DAG:     %[[Q:[0-9]+]] = cmpi eq, %[[XP]],
// CHECK-DAG:     %[[XQ:[a-zA-Z0-9_]+]], %{{.*}} = cond_br %[[Q]], %[[XP]] {
// CHECK-DAG:     %[[U:[0-9]+]] = addi %[[XQ]], %[[XQ]]
// CHECK-DAG:     %[[INNER:[0-9]+]] = mux %[[Q]] [%{{.*}}, %[[U]]] {ftd.GAMMA
// CHECK-DAG:     %[[R:[0-9]+]] = mux %[[P]] [%{{.*}}, %[[INNER]]] {ftd.GAMMA
// CHECK:         end {{.*}} %[[R]], %start
func.func @choice(%a: i32, %b: i32) -> i32 {
  %x = arith.muli %a, %b : i32
  %p = arith.cmpi slt, %a, %b : i32
  cf.cond_br %p, ^one, ^two
^one:
  %q = arith.cmpi eq, %x, %b : i32
  cf.cond_br %q, ^three, ^four
^two:
  %s = arith.subi %a, %b : i32
  cf.br ^join(%s : i32)
^three:
  %u = arith.addi %x, %x : i32
  cf.br ^join(%u : i32)
^four:
  %v = arith.ori %a, %b : i32
  cf.br ^join(%v : i32)
^join(%r: i32):
  return %r : i32
}
