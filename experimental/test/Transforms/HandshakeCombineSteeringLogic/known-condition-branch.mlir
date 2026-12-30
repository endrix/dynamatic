// RUN: dynamatic-opt %s --handshake-combine-steering-logic | FileCheck %s

// The inner branch steers the outer one's true output by itself, i.e., the
// output is both its condition and its data. Its condition is known to be true,
// so it is replaced by its data. It is one user of the output with two uses;
// replacing it once per use read the already erased branch, which crashed, left
// two operations with one name, or gave a branch operands of other types.

// CHECK-LABEL:   handshake.func @conditionIsData(
// CHECK-SAME:      %[[C:[a-z]+]]: <i1>
// CHECK:           %[[T:.*]], %[[F:.*]] = cond_br %[[C]], %[[C]] {handshake.bb = 0 : ui32, handshake.name = "outer"}
// CHECK-NOT:       cond_br
// CHECK:           merge %[[T]], %[[F]]
// CHECK-NOT:       cond_br
// CHECK:           end
handshake.func @conditionIsData(%c: <i1>, %start: <>) -> (<i1>, <>) {
  %t, %f = cond_br %c, %c {handshake.bb = 0 : ui32, handshake.name = "outer"} : <i1>, <i1>
  %tt, %tf = cond_br %t, %t {handshake.bb = 1 : ui32, handshake.name = "inner"} : <i1>, <i1>
  %m = merge %tt, %f {handshake.bb = 2 : ui32, handshake.name = "merge0"} : <i1>
  end {handshake.bb = 2 : ui32, handshake.name = "end0"} %m, %start : <i1>, <>
}
