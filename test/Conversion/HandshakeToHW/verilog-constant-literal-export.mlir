// REQUIRES: yosys, verilator
// RUN: rm -rf %t && mkdir -p %t
// RUN: dynamatic-opt %s --lower-handshake-to-hw > %t/wide.hw
// RUN: export-rtl %t/wide.hw %t/v %dynamatic_src_root/data/rtl-config-verilog.json --dynamatic-path %dynamatic_src_root --hdl verilog
// RUN: yosys -q -p "read_verilog -defer -sv -noassert %t/v/*.v; hierarchy -check -top wide_wrapper; proc; flatten; check -assert; sat -verify -prove a[0] 1'b1 -prove a[8191:1] 8191'd0 -prove b 1'b1 -prove c 8'd42"
// RUN: verilator --cc --build -Wno-fatal --Mdir %t/obj --top-module wide_wrapper %t/v/*.v
// RUN: FileCheck %s --input-file=%t/v/wide.v
// RUN: FileCheck %s --input-file=%t/v/handshake_constant.v --check-prefix=UNIT

// A CONSTANT'S VALUE IS A SIZED BINARY LITERAL IN THE VERILOG EXPORT. The
// generic handshake_constant takes its bits as `<width>'b<bits>`, the VHDL
// generic's bit string written as the Verilog number it is, and drives it as
// it is: no loop over the bits, so no width meets Verilator's limit on
// unrolling a generate loop (3,074 iterations at its default settings). The
// 8,192-bit constant is Gemmini's width; the export reads in Yosys, which
// proves each output's bits, and Verilator builds it with its defaults.

// CHECK-LABEL: module wide(
// CHECK-DAG: handshake_constant #(.VALUE(8192'b{{0+}}1), .DATA_WIDTH(8192)) {{[a-z_0-9]+}}(
// CHECK-DAG: handshake_constant #(.VALUE(1'b1), .DATA_WIDTH(1)) {{[a-z_0-9]+}}(
// CHECK-DAG: handshake_constant #(.VALUE(8'b00101010), .DATA_WIDTH(8)) {{[a-z_0-9]+}}(

// UNIT-LABEL: module handshake_constant
// UNIT-NOT: generate
// UNIT: assign outs = VALUE;
// UNIT-NOT: generate
// UNIT: endmodule

handshake.func @wide(%sa: !handshake.control<>, %sb: !handshake.control<>, %sc: !handshake.control<>, %start: !handshake.control<>, ...) -> (!handshake.channel<i8192>, !handshake.channel<i1>, !handshake.channel<i8>, !handshake.control<>) attributes {argNames = ["sa", "sb", "sc", "start"], resNames = ["a", "b", "c", "end"]} {
  %a = constant %sa {value = 1 : i8192} : <>, <i8192>
  %b = constant %sb {value = 1 : i1} : <>, <i1>
  %c = constant %sc {value = 42 : i8} : <>, <i8>
  end %a, %b, %c, %start : <i8192>, <i1>, <i8>, <>
}
