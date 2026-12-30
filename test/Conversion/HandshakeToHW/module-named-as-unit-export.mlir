// RUN: rm -rf %t && mkdir -p %t
// RUN: dynamatic-opt %s --lower-handshake-to-hw > %t/sink.hw
// RUN: not export-rtl %t/sink.hw %t/out %dynamatic_src_root/data/rtl-config-verilog.json --dynamatic-path %dynamatic_src_root --hdl verilog 2>&1 | FileCheck %s

// A module named as a component it instantiates, whatever the case: its
// file would replace the component's.
// CHECK: the module is named as an RTL component the design instantiates ("Sink", in any case)

handshake.func @Sink(%a: !handshake.channel<i8>, %start: !handshake.control<>) -> (!handshake.control<>) attributes {argNames = ["a", "start"], resNames = ["end"]} {
  sink %a {handshake.name = "sink0"} : <i8>
  end {handshake.name = "end0"} %start : <>
}
