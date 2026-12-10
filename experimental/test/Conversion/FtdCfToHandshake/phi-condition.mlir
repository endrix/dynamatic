// RUN: dynamatic-opt --force-memory-interface=force-mc=true --ftd-lower-cf-to-handshake --handshake-combine-steering-logic %s | FileCheck %s

// A branch whose condition is a phi. `addGsaGates` runs before
// `lowerSignature` and reroutes the phi's uses to its GSA mux, whose result is
// a channel; the branch's condition is then that channel, and reading it
// through `cf.cond_br`'s typed `getCondition()` (a cast to an `i1`) aborted
// ("cast<Ty>() argument of incompatible type!"). `--lower-cf-to-handshake`
// built both functions all along.

// Gamma: the phi of two values, one per side of the first branch. Its gate
// is the GSA mux the second branch steers by: the returned values go through
// branches on it, and the CFG annotation names it as block 3's condition.
// CHECK-LABEL:   handshake.func @phiCond(
// CHECK-SAME:      cfg.edges = "{{.*}}[3,4,5,[[GN:mux[0-9]+]]]{{.*}}"
// CHECK:           cond_br %[[G:[0-9]+]], %arg3 {
// CHECK:           %[[G]] = mux %arg0 [%{{.*}}, %{{.*}}] {ftd.GAMMA, {{.*}}handshake.name = "[[GN]]"}
func.func @phiCond(%p: i1, %q: i1, %r: i1, %a: i64, %b: i64) -> i64 {
  cf.cond_br %p, ^x, ^y
^x:
  cf.br ^m(%q : i1)
^y:
  cf.br ^m(%r : i1)
^m(%c: i1):
  cf.cond_br %c, ^t, ^f
^t:
  return %a : i64
^f:
  return %b : i64
}

// Mu: the loop's condition is a value the loop carries. Its gate takes the
// argument on entry and the backedge's value after, and the loop's branch
// steers by it.
// CHECK-LABEL:   handshake.func @muCond(
// CHECK-SAME:      cfg.edges = "{{.*}}[1,2,3,[[MN:mux[0-9]+]]]{{.*}}"
// CHECK:           %[[M:[0-9]+]] = mux %{{[0-9]+}} [%arg0, %{{[0-9]+}}] {ftd.MU, {{.*}}handshake.name = "[[MN]]"}
// CHECK:           cond_br %[[M]], %result
func.func @muCond(%p: i1, %n: i32) -> i32 {
  %c0 = arith.constant 0 : i32
  %c1 = arith.constant 1 : i32
  cf.br ^h(%p, %c0 : i1, i32)
^h(%b: i1, %k: i32):
  cf.cond_br %b, ^body, ^exit
^body:
  %k2 = arith.addi %k, %c1 : i32
  %b2 = arith.cmpi slt, %k2, %n : i32
  cf.br ^h(%b2, %k2 : i1, i32)
^exit:
  return %k : i32
}
