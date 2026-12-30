// RUN: dynamatic-opt %s --split-input-file --ftd-lower-cf-to-handshake --handshake-combine-steering-logic | FileCheck %s

// An argument is a token on every run of the function: when the block that
// takes it does not run, it is dropped like any value of the entry block.

// CHECK-LABEL: handshake.func @argument(
// CHECK-DAG:     %[[P:[0-9]+]] = cmpi slt, %in0, %in1
// CHECK-DAG:     %[[A:[a-zA-Z0-9_]+]], %{{.*}} = cond_br %[[P]], %in0
// CHECK-DAG:     muli %[[A]], %[[A]]
func.func @argument(%a: i32, %b: i32) -> i32 {
  %p = arith.cmpi slt, %a, %b : i32
  cf.cond_br %p, ^take, ^join(%b : i32)
^take:
  %s = arith.muli %a, %a : i32
  cf.br ^join(%s : i32)
^join(%v: i32):
  return %v : i32
}
