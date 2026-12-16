// REQUIRES: yosys, verilator
// RUN: rm -rf %t && split-file %s %t
// RUN: dynamatic-opt %t/keywords.mlir --lower-handshake-to-hw > %t/keywords.hw
// RUN: export-rtl %t/keywords.hw %t/v %dynamatic_src_root/data/rtl-config-verilog.json --dynamatic-path %dynamatic_src_root --hdl verilog
// RUN: FileCheck %s --input-file=%t/v/table.v --check-prefix=TOP
// RUN: FileCheck %s --input-file=%t/v/module.v --check-prefix=MOD
// RUN: FileCheck %s --input-file=%t/v/table_wrapper.v --check-prefix=WRAP
// RUN: yosys -q -p "read_verilog -defer -sv -noassert %t/v/*.v; hierarchy -check -top table_wrapper; proc; flatten; check -assert"
// RUN: verilator --lint-only -Wno-fatal --top-module table_wrapper %t/v/*.v
// RUN: dynamatic-opt %t/space.mlir --lower-handshake-to-hw > %t/space.hw
// RUN: not export-rtl %t/space.hw %t/s %dynamatic_src_root/data/rtl-config-verilog.json --dynamatic-path %dynamatic_src_root --hdl verilog 2>&1 | FileCheck %s --check-prefix=SPACE

// AN IR NAME THAT IS NO VERILOG IDENTIFIER IS WRITTEN ESCAPED. The Verilog
// export writes the IR's names: a module's, its ports', its instances', and
// its wires', which join an instance's name and its module's port's. A name
// that is a SystemVerilog keyword (a network named `table`, a port named
// `output`, an instance named `begin`, a wire `always` + `_` + `ff`) or that
// holds a character no simple identifier does (`out.0`) is written as an
// escaped identifier (`\table `), and every other name as it is. Yosys
// (read_verilog -sv) and Verilator read the export as SystemVerilog, and
// both refused it before. The backslash and the space are no part of the
// name: yosys, Verilator and OpenSTA keep the IR's.

// TOP-LABEL: module \table (
// TOP: input [7:0] \wire ,
// TOP: input  wire_valid,
// TOP: input [7:0] \reg ,
// TOP: output [7:0] \output ,
// TOP: output  output_valid,
// TOP: output [7:0] \out.0 ,
// TOP: output  \out.0_valid
// TOP: wire [7:0] \always_ff ;
// TOP: wire [7:0] always_bit;
// TOP: assign \output  = \always_ff ;
// TOP: assign always_ff_ready = output_ready;
// TOP: assign \out.0_valid  = always_bit_valid;
// TOP: assign always_bit_ready = \out.0_ready ;
// TOP: \module  \always (
// TOP-NEXT: .\input  (\wire ),
// TOP-NEXT: .input_valid (wire_valid),
// TOP: .ff (\always_ff ),
// TOP: .\bit  (always_bit),

// MOD-LABEL: module \module (
// MOD: input [7:0] \input ,
// MOD: input [7:0] \logic ,
// MOD: output [7:0] \bit ,
// MOD: fork_type #(.SIZE(2), .DATA_TYPE(8), .PHASE_FORM(1)) \begin (
// MOD-NEXT: .ins (\input ),
// MOD: addi #(.DATA_TYPE(8)) \end (
// MOD: .rhs (\logic ),
// MOD: .result (end_result),

// WRAP-LABEL: module table_wrapper(
// WRAP: \table  table_wrapped(

// A name no Verilog identifier holds, escaped or not (white space in it), is
// refused, not written broken.
// SPACE: error: 'hw.module' op the output name "out 0" cannot be written as a Verilog identifier

//--- keywords.mlir
handshake.func @table(%wire: !handshake.channel<i8>, %reg: !handshake.channel<i8>, %start: !handshake.control<>, ...)
    -> (!handshake.channel<i8>, !handshake.channel<i8>, !handshake.control<>)
    attributes {argNames = ["wire", "reg", "start"], resNames = ["output", "out.0", "end"]} {
  %ff, %bit = instance @module(%wire, %reg) {handshake.name = "always"} : (!handshake.channel<i8>, !handshake.channel<i8>) -> (!handshake.channel<i8>, !handshake.channel<i8>)
  end {handshake.bb = 0 : ui32} %ff, %bit, %start : <i8>, <i8>, <>
}
handshake.func @module(%input: !handshake.channel<i8>, %logic: !handshake.channel<i8>)
    -> (!handshake.channel<i8>, !handshake.channel<i8>)
    attributes {argNames = ["input", "logic"], resNames = ["ff", "bit"]} {
  %f:2 = fork [2] %input {handshake.name = "begin", handshake.bb = 0 : ui32} : <i8>
  %s = addi %f#0, %logic {handshake.name = "end", handshake.bb = 0 : ui32} : <i8>
  end {handshake.bb = 0 : ui32} %s, %f#1 : <i8>, <i8>
}

//--- space.mlir
handshake.func @top(%a: !handshake.channel<i8>, ...) -> (!handshake.channel<i8>)
    attributes {argNames = ["a"], resNames = ["out 0"]} {
  end {handshake.bb = 0 : ui32} %a : <i8>
}
