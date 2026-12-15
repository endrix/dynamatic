// RUN: %export-verilog
// RUN: FileCheck %s -input-file %t/test.v --check-prefix=VERILOG
// RUN: %export-smv > %t.smv.log 2>&1 || true
// RUN: FileCheck %s < %t.smv.log

// THE SMV BACKEND REFUSES A UNIT IT DOES NOT HAVE. `esa-unit-impl` names
// the sequential divider on a cell-library target. The VHDL and the Verilog
// configurations build one (the Verilog one data/verilog/arith/
// divider_sequential.v's divsi_sequential, the VHDL unit's twin); the SMV
// configuration's entries are constrained to the pipelined implementation,
// so an operation that asks for the sequential one finds no component
// instead of quietly getting the pipelined model back at another latency.

// VERILOG: divsi_sequential #(.DATA_TYPE(32)) d(
// CHECK: Failed to find matching RTL component
module {
  hw.module @test(in %a : !handshake.channel<i32>, in %b : !handshake.channel<i32>, in %clk : i1, in %rst : i1, out out0 : !handshake.channel<i32>) {
    %d.result = hw.instance "d" @handshake_divsi_0(lhs: %a: !handshake.channel<i32>, rhs: %b: !handshake.channel<i32>, clk: %clk: i1, rst: %rst: i1) -> (result: !handshake.channel<i32>)
    hw.output %d.result : !handshake.channel<i32>
  }
  hw.module.extern @handshake_divsi_0(in %lhs : !handshake.channel<i32>, in %rhs : !handshake.channel<i32>, in %clk : i1, in %rst : i1, out result : !handshake.channel<i32>) attributes {hw.name = "handshake.divsi", hw.parameters = {DATA_TYPE = !handshake.channel<i32>, IMPL = "sequential", LATENCY = 33 : ui32}}
}
