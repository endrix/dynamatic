// RUN: dynamatic-opt %s --handshake-deactivate-mem-dependencies --split-input-file | FileCheck %s

// CHECK-LABEL:   handshake.func @test0(
handshake.func @test0(%var1: <i32>, %var0: memref<8xi32>, %var2: memref<8xi8>, %var0_start: <>, %var2_start: <>, %start: <>) -> (var0_end: <>, var2_end: <>, end: <>) {
  %0 = lsq[%var2 : memref<8xi8>] start(%var2_start) groups(%start: [store(%addressResult_12, %dataResult_13)]) end(%start) {handshake.name = "lsq0", loadQueueDepth = 16 : ui32, storeQueueDepth = 16 : ui32} : <i32>, <i8>
  %1:2 = lsq[%var0 : memref<8xi32>] start(%var0_start) groups(%start: [load(%addressResult_10), store(%addressResult_14, %dataResult_15)]) end(%start) {handshake.name = "lsq1", loadQueueDepth = 16 : ui32, storeQueueDepth = 16 : ui32} : <i32>, <i32>
  %22 = constant %start {handshake.bb = 0 : ui32, handshake.name = "constant6", value = 0 : i32} : <>, <i32>

// ^bb1:

  // CHECK: = load[
  // CHECK-SAME: #handshake<deps[{
  // CHECK-SAME: dstAccess : "store3"
  // CHECK-SAME: isActive : true
  // CHECK-SAME: }]
  %addressResult_10, %dataResult_11 = load[%22] %1#0 {handshake.bb = 1 : ui32, handshake.deps = #handshake<deps[{dstAccess : "store3", loopDepth : 0, distance : 0, isActive : true}]>, handshake.name = "load1"} : <i32>, <i32>, <i32>, <i32>
  %23 = trunci %dataResult_11 {handshake.bb = 1 : ui32, handshake.name = "trunci0"} : <i32> to <i8>
  %addressResult_12, %dataResult_13 = store[%22] %23 {handshake.bb = 1 : ui32, handshake.deps = #handshake<deps[{dstAccess : "store0", loopDepth : 0, distance : 0, isActive : true}]>, handshake.name = "store2"} : <i32>, <i8>, <i32>, <i8>
  %addressResult_14, %dataResult_15 = store[%22] %var1 {handshake.bb = 1 : ui32, handshake.name = "store3"} : <i32>, <i32>, <i32>, <i32>
  end {handshake.bb = 1 : ui32, handshake.name = "end0"} %1#1, %0, %start : <>, <>, <>
}

// -----

// CHECK-LABEL:   handshake.func @shrsi_giid(
handshake.func @shrsi_giid(%var5: <i8>, %var1: memref<2xi16>, %var1_start: <>, %start: <>) -> (var1_end: <>, end: <>) {
  %0:2 = lsq[%var1 : memref<2xi16>] start(%var1_start) groups(%start: [load(%addressResult), store(%addressResult_0, %dataResult_1)]) end(%start) {handshake.name = "lsq0", loadQueueDepth = 16 : ui32, storeQueueDepth = 16 : ui32} : <i32>, <i16>
  %1 = constant %start {handshake.bb = 0 : ui32, handshake.name = "constant0", value = 0 : i32} : <>, <i32>
  // CHECK: = load[
  // CHECK-SAME: #handshake<deps[{
  // CHECK-SAME: dstAccess : "store1"
  // CHECK-SAME: isActive : false
  // CHECK-SAME: }]
  %addressResult, %dataResult = load[%1] %0#0 {handshake.bb = 0 : ui32, handshake.deps = #handshake<deps[{dstAccess : "store1", loopDepth : 0, distance : 0, isActive : true}]>, handshake.name = "load0"} : <i32>, <i16>, <i32>, <i16>
  %2 = extsi %dataResult {handshake.bb = 0 : ui32, handshake.name = "extsi0"} : <i16> to <i32>
  %3 = extui %var5 {handshake.bb = 0 : ui32, handshake.name = "extui0"} : <i8> to <i32>
  %4 = shrsi %2, %3 {handshake.bb = 0 : ui32, handshake.name = "shrsi0"} : <i32>
  %5 = trunci %4 {handshake.bb = 0 : ui32, handshake.name = "trunci0"} : <i32> to <i16>
  %addressResult_0, %dataResult_1 = store[%1] %5 {handshake.bb = 0 : ui32, handshake.name = "store1"} : <i32>, <i16>, <i32>, <i16>
  end {handshake.bb = 0 : ui32, handshake.name = "end0"} %0#1, %start : <>, <>
}

// -----

// The load's block cannot reach the store's block: the entry forks its control
// to both and a join brings them back, the shape a function has once two
// regions run in parallel. There is no path on which the store could be shown
// to depend on the load, so the dependence must stay active; an empty path set
// is not a proof of enforcement.
// CHECK-LABEL:   handshake.func @war_unreachable(
handshake.func @war_unreachable(%arg0: memref<8xi32>, %arg1: !handshake.control<>, %arg2: !handshake.control<>, ...) -> (!handshake.control<>, !handshake.control<>) attributes {argNames = ["a", "a_start", "start"], resNames = ["a_end", "end"]} {
  %0:2 = lsq[%arg0 : memref<8xi32>] start(%arg1) groups(%result: [load(%addressResult)], %result_0: [store(%addressResult_1, %dataResult_2)]) end(%arg2) {handshake.name = "lsq0", loadQueueDepth = 16 : ui32, storeQueueDepth = 16 : ui32} : <i32>, <i32>
  %1:2 = fork [2] %arg2 {handshake.bb = 0 : ui32, handshake.name = "fork0"} : <>
  %2 = constant %arg2 {handshake.bb = 0 : ui32, handshake.name = "constant0", value = 3 : i32} : <>, <i32>
  %3:2 = fork [2] %2 {handshake.bb = 0 : ui32, handshake.name = "fork1"} : <i32>
  %4 = br %1#0 {handshake.bb = 0 : ui32, handshake.name = "br0"} : <>
  %5 = br %1#1 {handshake.bb = 0 : ui32, handshake.name = "br1"} : <>
  %6 = br %3#0 {handshake.bb = 0 : ui32, handshake.name = "br2"} : <i32>
  %7 = br %3#1 {handshake.bb = 0 : ui32, handshake.name = "br3"} : <i32>
  %result, %index = control_merge [%4]  {handshake.bb = 1 : ui32, handshake.name = "control_merge0"} : [<>] to <>, <i1>
  // CHECK: = load[
  // CHECK-SAME: #handshake<deps[{
  // CHECK-SAME: dstAccess : "store0"
  // CHECK-SAME: isActive : true
  // CHECK-SAME: }]
  %addressResult, %dataResult = load[%6] %0#0 {handshake.bb = 1 : ui32, handshake.deps = #handshake<deps[{dstAccess : "store0", loopDepth : 0, distance : 0, isActive : true}]>, handshake.name = "load0"} : <i32>, <i32>, <i32>, <i32>
  %8 = br %result {handshake.bb = 1 : ui32, handshake.name = "br4"} : <>
  %result_0, %index_3 = control_merge [%5]  {handshake.bb = 2 : ui32, handshake.name = "control_merge1"} : [<>] to <>, <i1>
  %9 = constant %result_0 {handshake.bb = 2 : ui32, handshake.name = "constant1", value = 1 : i32} : <>, <i32>
  %addressResult_1, %dataResult_2 = store[%7] %9 {handshake.bb = 2 : ui32, handshake.name = "store0"} : <i32>, <i32>, <i32>, <i32>
  %10 = br %result_0 {handshake.bb = 2 : ui32, handshake.name = "br5"} : <>
  %11 = join %8, %10 {handshake.bb = 3 : ui32, handshake.name = "join0"} : <>
  %result_4, %index_5 = control_merge [%11]  {handshake.bb = 3 : ui32, handshake.name = "control_merge2"} : [<>] to <>, <i1>
  end {handshake.bb = 3 : ui32, handshake.name = "end0"} %0#1, %result_4 : <>, <>
}

// -----

// The stored value goes through units that only an actor network has. The check
// does not know which input their results come from, so the dependence stays
// active, and the pass must not stop on them.
// CHECK-LABEL:   handshake.func @through_split_and_concat(
handshake.func @through_split_and_concat(%var1: memref<2xi16>, %var1_start: <>, %start: <>) -> (var1_end: <>, end: <>) {
  %0:2 = lsq[%var1 : memref<2xi16>] start(%var1_start) groups(%start: [load(%addressResult), store(%addressResult_0, %dataResult_1)]) end(%start) {handshake.name = "lsq0", loadQueueDepth = 16 : ui32, storeQueueDepth = 16 : ui32} : <i32>, <i16>
  %1 = constant %start {handshake.bb = 0 : ui32, handshake.name = "constant0", value = 0 : i32} : <>, <i32>
  // CHECK: = load[
  // CHECK-SAME: dstAccess : "store1"
  // CHECK-SAME: isActive : true
  %addressResult, %dataResult = load[%1] %0#0 {handshake.bb = 0 : ui32, handshake.deps = #handshake<deps[{dstAccess : "store1", loopDepth : 0, distance : 0, isActive : true}]>, handshake.name = "load0"} : <i32>, <i16>, <i32>, <i16>
  %2:2 = split %dataResult {handshake.bb = 0 : ui32, handshake.name = "split0", offsets = array<i64: 0, 8>} : <i16> to <i8>, <i8>
  %3 = "handshake.concat"(%2#0, %2#1) {handshake.bb = 0 : ui32, handshake.name = "concat0"} : (!handshake.channel<i8>, !handshake.channel<i8>) -> !handshake.channel<i16>
  %addressResult_0, %dataResult_1 = store[%1] %3 {handshake.bb = 0 : ui32, handshake.name = "store1"} : <i32>, <i16>, <i32>, <i16>
  end {handshake.bb = 0 : ui32, handshake.name = "end0"} %0#1, %start : <>, <>
}
