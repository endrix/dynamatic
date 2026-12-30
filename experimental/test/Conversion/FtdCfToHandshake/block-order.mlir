// RUN: dynamatic-opt %s --ftd-lower-cf-to-handshake --handshake-combine-steering-logic | FileCheck %s

// Blocks are numbered so that each comes after its dominators, and the GAMMAs
// of a phi are nested in that order. A sort with `dominates` as comparator,
// which is no strict weak order, gave this many blocks another one.

// CHECK-LABEL: handshake.func @tree(
// CHECK-DAG:     %[[FIRST:[0-9]+]] = cmpi slt, %{{.*}}, %{{.*}} {handshake.bb = 0 :
// CHECK-DAG:     %[[R:[0-9]+]] = mux %[[FIRST]] [%{{.*}}, %{{.*}}] {ftd.GAMMA, handshake.bb = 23 :
// CHECK:         end {{.*}} %[[R]], %start
func.func @tree(%a: i32, %b: i32) -> i32 {
  %v0 = arith.muli %a, %b : i32
  %c0 = arith.cmpi slt, %v0, %b : i32
  cf.cond_br %c0, ^b1, ^b8
^b1:
  %v1 = arith.muli %v0, %b : i32
  %c1 = arith.cmpi slt, %v1, %b : i32
  cf.cond_br %c1, ^b2, ^b5
^b2:
  %v2 = arith.muli %v1, %b : i32
  %c2 = arith.cmpi slt, %v2, %b : i32
  cf.cond_br %c2, ^b3, ^b4
^b3:
  %v3 = arith.addi %v2, %b : i32
  cf.br ^join(%v3 : i32)
^b4:
  %v4 = arith.addi %v2, %b : i32
  cf.br ^join(%v4 : i32)
^b5:
  %v5 = arith.muli %v1, %b : i32
  %c5 = arith.cmpi slt, %v5, %b : i32
  cf.cond_br %c5, ^b6, ^b7
^b6:
  %v6 = arith.addi %v5, %b : i32
  cf.br ^join(%v6 : i32)
^b7:
  %v7 = arith.addi %v5, %b : i32
  cf.br ^join(%v7 : i32)
^b8:
  %v8 = arith.muli %v0, %b : i32
  %c8 = arith.cmpi slt, %v8, %b : i32
  cf.cond_br %c8, ^b9, ^b16
^b9:
  %v9 = arith.muli %v8, %b : i32
  %c9 = arith.cmpi slt, %v9, %b : i32
  cf.cond_br %c9, ^b10, ^b11
^b10:
  %v10 = arith.addi %v9, %b : i32
  cf.br ^join(%v10 : i32)
^b11:
  %v11 = arith.muli %v9, %b : i32
  %c11 = arith.cmpi slt, %v11, %b : i32
  cf.cond_br %c11, ^b12, ^b13
^b12:
  %v12 = arith.addi %v11, %b : i32
  cf.br ^join(%v12 : i32)
^b13:
  %v13 = arith.muli %v11, %b : i32
  %c13 = arith.cmpi slt, %v13, %b : i32
  cf.cond_br %c13, ^b14, ^b15
^b14:
  %v14 = arith.addi %v13, %b : i32
  cf.br ^join(%v14 : i32)
^b15:
  %v15 = arith.addi %v13, %b : i32
  cf.br ^join(%v15 : i32)
^b16:
  %v16 = arith.muli %v8, %b : i32
  %c16 = arith.cmpi slt, %v16, %b : i32
  cf.cond_br %c16, ^b17, ^b18
^b17:
  %v17 = arith.addi %v16, %b : i32
  cf.br ^join(%v17 : i32)
^b18:
  %v18 = arith.muli %v16, %b : i32
  %c18 = arith.cmpi slt, %v18, %b : i32
  cf.cond_br %c18, ^b19, ^b22
^b19:
  %v19 = arith.muli %v18, %b : i32
  %c19 = arith.cmpi slt, %v19, %b : i32
  cf.cond_br %c19, ^b20, ^b21
^b20:
  %v20 = arith.addi %v19, %b : i32
  cf.br ^join(%v20 : i32)
^b21:
  %v21 = arith.addi %v19, %b : i32
  cf.br ^join(%v21 : i32)
^b22:
  %v22 = arith.addi %v18, %b : i32
  cf.br ^join(%v22 : i32)
^join(%r: i32):
  return %r : i32
}
