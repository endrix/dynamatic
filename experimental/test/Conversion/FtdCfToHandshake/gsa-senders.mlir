// RUN: dynamatic-opt %s --split-input-file --ftd-lower-cf-to-handshake --handshake-combine-steering-logic | FileCheck %s

// A phi takes an operand when it is reached from a block that sends it. Here %a
// is sent by a block that is only reached through the producer of %t.

// CHECK-LABEL: handshake.func @sentPastProducer(
// CHECK-DAG:     %[[P:[0-9]+]] = cmpi slt, %in0, %in1
// CHECK-DAG:     %[[T:[0-9]+]] = muli %{{.*}}, %{{.*}} {
// CHECK-DAG:     %[[Q:[0-9]+]] = cmpi slt, %[[T]],
// CHECK-DAG:     %[[ONE:[a-zA-Z0-9_]+]], %{{.*}} = cond_br %[[P]], %in0
// CHECK-DAG:     %{{.*}}, %[[A:[a-zA-Z0-9_]+]] = cond_br %[[Q]], %[[ONE]]
// CHECK-DAG:     %[[INNER:[0-9]+]] = mux %[[Q]] [%[[A]], %{{.*}}] {ftd.GAMMA
// CHECK-DAG:     %[[U:[0-9]+]] = mux %[[P]] [%{{.*}}, %[[INNER]]] {ftd.GAMMA
// CHECK:         end {{.*}} %[[U]], %start
func.func @sentPastProducer(%a: i32, %b: i32) -> i32 {
  %p = arith.cmpi slt, %a, %b : i32
  cf.cond_br %p, ^one, ^join(%b : i32)
^one:
  %t = arith.muli %a, %b : i32
  %q = arith.cmpi slt, %t, %b : i32
  cf.cond_br %q, ^join(%t : i32), ^two
^two:
  cf.br ^join(%a : i32)
^join(%u: i32):
  return %u : i32
}

// -----

// %x is sent from before the loop and by a latch: the MU takes it as its
// initial value, and the GAMMA of its loop side takes it as well.

// CHECK-LABEL: handshake.func @sentAgain(
// CHECK-DAG:     %[[V:[0-9]+]] = mux %{{.*}} [%in1, %[[NEXT:[0-9]+]]] {ftd.MU
// CHECK-DAG:     %[[X:[0-9]+]] = mux %{{.*}} [%in1, %{{.*}}] {ftd.regen
// CHECK-DAG:     %[[BODY:[a-zA-Z0-9_]+]], %{{.*}} = cond_br %{{.*}}, %[[V]] {
// CHECK-DAG:     %[[W:[0-9]+]] = addi %[[BODY]], %[[BODY]]
// CHECK-DAG:     %[[AGAIN:[0-9]+]] = cmpi eq, %[[W]],
// CHECK-DAG:     %[[NEXT]] = mux %[[AGAIN]] [%{{.*}}, %{{.*}}] {ftd.GAMMA
func.func @sentAgain(%n: i32, %x: i32) -> i32 {
  cf.br ^header(%x : i32)
^header(%v: i32):
  %more = arith.cmpi slt, %v, %n : i32
  cf.cond_br %more, ^body, ^exit
^body:
  %w = arith.addi %v, %v : i32
  %again = arith.cmpi eq, %w, %n : i32
  cf.cond_br %again, ^reset, ^change
^reset:
  cf.br ^header(%x : i32)
^change:
  cf.br ^header(%w : i32)
^exit:
  return %v : i32
}

// -----

// A phi with one input chooses nothing, and has no gate even where every path
// from its senders' dominator reaches it.

// CHECK-LABEL: handshake.func @oneInput(
// CHECK-DAG:     %[[P:[0-9]+]] = cmpi slt, %in0, %in1
// CHECK-DAG:     %[[V:[0-9]+]] = addi %in0, %in1
// CHECK-DAG:     %{{.*}}, %[[X:[a-zA-Z0-9_]+]] = cond_br %[[P]], %[[V]]
// CHECK-DAG:     muli %[[X]],
// CHECK:         mux %[[P]]
// CHECK-NOT:     = mux
func.func @oneInput(%a: i32, %b: i32) -> i32 {
  %v = arith.addi %a, %b : i32
  %p = arith.cmpi slt, %a, %b : i32
  cf.cond_br %p, ^exit(%a : i32), ^one
^one:
  cf.br ^two(%v : i32)
^two(%x: i32):
  %w = arith.muli %x, %a : i32
  cf.br ^exit(%w : i32)
^exit(%y: i32):
  return %y : i32
}
