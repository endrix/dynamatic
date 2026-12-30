// A component whose dependency is in no configuration is an error that names
// the dependency, not a crash.
// RUN: rm -rf %t && split-file %s %t
// RUN: not export-rtl %t/hw.mlir %t/rtl %t/config.json --dynamatic-path %S/../../.. --hdl verilog 2>&1 | FileCheck %s

// CHECK: error: Failed to generate RTL component "missing", a dependency of "unit"
// CHECK-NOT: Stack dump

//--- config.json
[
  { "name": "handshake.sink", "generic": "$DYNAMATIC/data/verilog/handshake/sink.v",
    "module-name": "unit", "dependencies": ["missing"], "hdl": "verilog" }
]

//--- hw.mlir
hw.module @top(in %a : !handshake.channel<i8>, in %clk : i1, in %rst : i1) {
  hw.instance "sink0" @sink(ins: %a: !handshake.channel<i8>, clk: %clk: i1, rst: %rst: i1) -> ()
  hw.output
}
hw.module.extern @sink(in %ins : !handshake.channel<i8>, in %clk : i1, in %rst : i1) attributes {hw.name = "handshake.sink", hw.parameters = {}}
