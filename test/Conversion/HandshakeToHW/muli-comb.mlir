// REQUIRES: ghdl
// RUN: rm -rf %t && mkdir -p %t
// RUN: dynamatic-opt --lower-handshake-to-hw %s > %t/comb.hw
// RUN: FileCheck %s --input-file=%t/comb.hw
// RUN: export-rtl %t/comb.hw %t/vhdl %dynamatic_src_root/data/rtl-config-vhdl.json --dynamatic-path %dynamatic_src_root --hdl vhdl
// RUN: FileCheck %s --input-file=%t/vhdl/handshake_muli_0.vhd --check-prefix=UNIT
// RUN: cd %t/vhdl && ghdl -i --std=08 *.vhd && ghdl -m --std=08 comb
// RUN: set -f; ! python3 %dynamatic_src_root/tools/unit-generators/vhdl/vhdl-unit-generator.py -n bad -o %t/bad.vhd -t muli -p bitwidth=8 latency=1 impl="'comb'" 2>&1 | FileCheck %s --check-prefix=BAD

// The product of no latency (IMPL "comb", rule D1m of the elastic round): a
// muli whose hw.parameters name it, of latency 0, reaches the RTL config
// with both, and the generator writes the low bits of the product on the
// operands' wires with the operands joined -- no register. Its
// latency is 0 or it is refused.

// CHECK: hw.module.extern @handshake_muli_0({{.*}}) attributes {hw.name = "handshake.muli", hw.parameters = {DATA_TYPE = !handshake.channel<i16>, IMPL = "comb", LATENCY = 0 : ui32, STEP = 1 : ui32}}

// UNIT:      architecture arch of handshake_muli_0 is
// UNIT:        join_inputs : entity work.handshake_muli_0_join(arch)
// UNIT:          ins_valid(0) => lhs_valid,
// UNIT-NEXT:     ins_valid(1) => rhs_valid,
// UNIT:        result <= std_logic_vector(resize(unsigned(lhs) * unsigned(rhs), 16));
// UNIT-NOT:    rising_edge

// BAD: muli: impl 'comb' has latency 0, not 1
handshake.func @comb(%a: !handshake.channel<i16>, %b: !handshake.channel<i16>, %start: !handshake.control<>, ...) -> (!handshake.channel<i16>, !handshake.control<>) attributes {argNames = ["a", "b", "start"], resNames = ["p", "end"]} {
  %p = muli %a, %b {handshake.name = "mul0", latency = 0, hw.parameters = {IMPL = "comb"}} : <i16>
  end {handshake.name = "end0"} %p, %start : <i16>, <>
}
