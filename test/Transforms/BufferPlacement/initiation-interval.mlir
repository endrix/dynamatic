// A unit whose implementation is chosen before placement and runs one
// operation at a time carries its initiation interval next to its latency,
// and the MILP reads it. The loops below multiply once an iteration with a
// sequential multiplier: 9 cycles an operand pair, so a loop cannot run
// faster than a token every 9 cycles. Without the interval the placer
// models the same unit as pipelined and gives the loop a token a cycle.
//
// The II the placer arrives at is read through the pass that uses it,
// --handshake-size-select-depth: a select whose data inputs are D cycles
// apart gets an antitoken depth of ceil(D / II). @read_back has one of 18
// cycles and one of 19, so depths of 2 and 3 hold for an II from 9 to 9.5 and
// no other, and without the interval (an II of 1) they are 18 and 19.
//
// Under fpga24 the interval is the CFDFC's II, which bounds the latency of
// every cycle from above (the paper's Equation 5, 1 <= latency <= II): one
// cycle on each back edge is enough, since the token then waits for the
// multiplier. (The placer once made every cycle's latency equal to the II, 9
// here. Simulated, both circuits take a product every 9 cycles, exactly.)
//
// REQUIRES: cbc
// RUN: dynamatic-opt %s --handshake-place-buffers="algorithm=fpga24 solver=cbc timeout=30 timing-models=%dynamatic_src_root/data/components.json spec-timing-models=%dynamatic_src_root/data/spec-timing.json" --handshake-size-select-depth 2>/dev/null | FileCheck %s --check-prefix=FPGA24
// RUN: dynamatic-opt %s --handshake-place-buffers="algorithm=fpga20 solver=cbc timeout=30 timing-models=%dynamatic_src_root/data/components.json spec-timing-models=%dynamatic_src_root/data/spec-timing.json" --handshake-size-select-depth 2>/dev/null | FileCheck %s
// RUN: dynamatic-opt %s --handshake-place-buffers="algorithm=fpga20 solver=cbc timeout=30 timing-models=%dynamatic_src_root/data/components.json spec-timing-models=%dynamatic_src_root/data/spec-timing.json" -o /dev/null 2>&1 | FileCheck %s --check-prefix=REMARK
// RUN: sed 's/initiation_interval = 9 : i64, //' %s | dynamatic-opt --handshake-place-buffers="algorithm=fpga20 solver=cbc timeout=30 timing-models=%dynamatic_src_root/data/components.json spec-timing-models=%dynamatic_src_root/data/spec-timing.json" --handshake-size-select-depth 2>/dev/null | FileCheck %s --check-prefix=NOII

// REMARK: remark: buffer placement: mul_seq takes a token every 9 cycles, not every cycle

// FPGA24-LABEL: handshake.func @loop
// FPGA24-NOT:   COUNTER_BUFFER
// FPGA24:       buffer %trueResult, bufferType = COUNTER_BUFFER, numSlots = 1, dvLatency = 1 {
// FPGA24-NOT:   COUNTER_BUFFER
// FPGA24:       buffer %trueResult_0, bufferType = COUNTER_BUFFER, numSlots = 1, dvLatency = 1 {
// FPGA24-NOT:   COUNTER_BUFFER
// FPGA24:       end

handshake.func @loop(%arg0: !handshake.channel<i32>, %arg1: !handshake.control<>, ...) -> (!handshake.channel<i32>, !handshake.control<>) attributes {argNames = ["i0", "start"], resNames = ["out", "end"], handshake.frequencies = [[0, 1, 1, 0], [1, 1, 63, 1], [1, 2, 1, 0]]} {
  %i0 = br %arg0 {handshake.bb = 0 : ui32} : <i32>
  %c0 = br %arg1 {handshake.bb = 0 : ui32} : <>
  %i = mux %index [%i0, %ti] {handshake.bb = 1 : ui32} : <i1>, [<i32>, <i32>] to <i32>
  %ctrl, %index = control_merge [%c0, %tc] {handshake.bb = 1 : ui32} : [<>, <>] to <>, <i1>
  %i2:4 = fork [4] %i {handshake.bb = 1 : ui32} : <i32>
  %s = source {handshake.bb = 1 : ui32} : <>
  %n = constant %s {handshake.bb = 1 : ui32, value = 64 : i32} : <>, <i32>
  %cond = cmpi slt, %i2#0, %n {handshake.bb = 1 : ui32} : <i32>
  %cond2:2 = fork [2] %cond {handshake.bb = 1 : ui32} : <i1>
  %s2 = source {handshake.bb = 1 : ui32} : <>
  %one = constant %s2 {handshake.bb = 1 : ui32, value = 1 : i32} : <>, <i32>
  %next = addi %i2#1, %one {handshake.bb = 1 : ui32} : <i32>
  %ti, %fi = cond_br %cond2#0, %next {handshake.bb = 1 : ui32} : <i1>, <i32>
  %tc, %fc = cond_br %cond2#1, %ctrl {handshake.bb = 1 : ui32} : <i1>, <>
  // 32 bits at 4 multiplier bits a cycle: a product every ceil(32 / 4) + 1
  // cycles, and one multiplication at a time
  %prod = muli %i2#2, %i2#3 {handshake.bb = 1 : ui32, handshake.name = "mul_seq", hw.parameters = {IMPL = "sequential", STEP = 4 : i64}, initiation_interval = 9 : i64, latency = 9 : i64} : <i32>
  sink %prod {handshake.bb = 1 : ui32} : <i32>
  %out = br %fi {handshake.bb = 2 : ui32} : <i32>
  %done = br %fc {handshake.bb = 2 : ui32} : <>
  end %out, %done : <i32>, <>
}

// CHECK-LABEL:  handshake.func @read_back
// CHECK:        select {{.*}} {antitokenDepth = 2 : i64, {{.*}}handshake.name = "sel18"}
// CHECK:        select {{.*}} {antitokenDepth = 3 : i64, {{.*}}handshake.name = "sel19"}
// FPGA24-LABEL: handshake.func @read_back
// FPGA24:       select {{.*}} {antitokenDepth = 2 : i64, {{.*}}handshake.name = "sel18"}
// FPGA24:       select {{.*}} {antitokenDepth = 3 : i64, {{.*}}handshake.name = "sel19"}
// NOII-LABEL:   handshake.func @read_back
// NOII:         select {{.*}} {antitokenDepth = 18 : i64, {{.*}}handshake.name = "sel18"}
// NOII:         select {{.*}} {antitokenDepth = 19 : i64, {{.*}}handshake.name = "sel19"}
handshake.func @read_back(%arg0: !handshake.channel<i32>, %arg1: !handshake.control<>, ...) -> (!handshake.channel<i32>, !handshake.control<>) attributes {argNames = ["i0", "start"], resNames = ["out", "end"], handshake.frequencies = [[0, 1, 1, 0], [1, 1, 63, 1], [1, 2, 1, 0]]} {
  %i0 = br %arg0 {handshake.bb = 0 : ui32} : <i32>
  %c0 = br %arg1 {handshake.bb = 0 : ui32} : <>
  %i = mux %index [%i0, %ti] {handshake.bb = 1 : ui32} : <i1>, [<i32>, <i32>] to <i32>
  %ctrl, %index = control_merge [%c0, %tc] {handshake.bb = 1 : ui32} : [<>, <>] to <>, <i1>
  %i2:6 = fork [6] %i {handshake.bb = 1 : ui32} : <i32>
  %s = source {handshake.bb = 1 : ui32} : <>
  %n = constant %s {handshake.bb = 1 : ui32, value = 64 : i32} : <>, <i32>
  %cond = cmpi slt, %i2#0, %n {handshake.bb = 1 : ui32} : <i32>
  %cond2:4 = fork [4] %cond {handshake.bb = 1 : ui32} : <i1>
  %s2 = source {handshake.bb = 1 : ui32} : <>
  %one = constant %s2 {handshake.bb = 1 : ui32, value = 1 : i32} : <>, <i32>
  %next = addi %i2#1, %one {handshake.bb = 1 : ui32} : <i32>
  %ti, %fi = cond_br %cond2#0, %next {handshake.bb = 1 : ui32} : <i1>, <i32>
  %tc, %fc = cond_br %cond2#1, %ctrl {handshake.bb = 1 : ui32} : <i1>, <>
  %prod = muli %i2#2, %i2#3 {handshake.bb = 1 : ui32, handshake.name = "mul_seq2", hw.parameters = {IMPL = "sequential", STEP = 4 : i64}, initiation_interval = 9 : i64, latency = 9 : i64} : <i32>
  %p:2 = fork [2] %prod {handshake.bb = 1 : ui32} : <i32>
  %s3 = source {handshake.bb = 1 : ui32} : <>
  %three = constant %s3 {handshake.bb = 1 : ui32, value = 3 : i32} : <>, <i32>
  %s4 = source {handshake.bb = 1 : ui32} : <>
  %five = constant %s4 {handshake.bb = 1 : ui32, value = 5 : i32} : <>, <i32>
  // 9 + 9 and 9 + 10 cycles behind the iteration variable
  %late18 = muli %p#0, %three {handshake.bb = 1 : ui32, latency = 9 : i64} : <i32>
  %late19 = muli %p#1, %five {handshake.bb = 1 : ui32, latency = 10 : i64} : <i32>
  %sel18 = select %cond2#2 [%late18, %i2#4] {handshake.bb = 1 : ui32, handshake.name = "sel18"} : <i1>, <i32>
  %sel19 = select %cond2#3 [%late19, %i2#5] {handshake.bb = 1 : ui32, handshake.name = "sel19"} : <i1>, <i32>
  sink %sel18 {handshake.bb = 1 : ui32} : <i32>
  sink %sel19 {handshake.bb = 1 : ui32} : <i32>
  %out = br %fi {handshake.bb = 2 : ui32} : <i32>
  %done = br %fc {handshake.bb = 2 : ui32} : <>
  end %out, %done : <i32>, <>
}
