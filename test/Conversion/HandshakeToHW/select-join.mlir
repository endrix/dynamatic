// REQUIRES: ghdl
// RUN: rm -rf %t && mkdir -p %t
// RUN: dynamatic-opt %s --lower-handshake-to-hw > %t/seljoin.hw
// RUN: FileCheck %s --input-file=%t/seljoin.hw --check-prefix=HW
// RUN: export-rtl %t/seljoin.hw %t/vhdl %dynamatic_src_root/data/rtl-config-vhdl.json --dynamatic-path %dynamatic_src_root --hdl vhdl
// RUN: FileCheck %s --input-file=%t/vhdl/seljoin.vhd
// RUN: ls %t/vhdl | FileCheck %s --check-prefix=FILES
// RUN: cd %t/vhdl && ghdl -i --std=08 *.vhd %S/Inputs/select-join-tb.vhd && ghdl -m --std=08 tb && ghdl -r --std=08 tb --ieee-asserts=disable 2>&1 | FileCheck %s --check-prefix=SIM

// The two forms of a select. Dynamatic's leaves with its condition and the
// value it chooses, and takes the other value when that one comes: two
// registers hold the antitoken (handshake_select_antitokens). A select
// whose hw.parameters say ANTITOKENS = 0 takes its three inputs together:
// a join with a multiplexer on the data, no register (the generic entity
// handshake_select_join). A value that changes once the select's consumer
// has taken the result (the answer of a state unit written on that
// transfer) must not be left offered at a select, so such a select takes
// this form.

// The parameter reaches the unit in the unsigned encoding; a select
// without it carries none.
// HW-DAG: hw.module.extern @handshake_select_0({{.*}}hw.name = "handshake.select", hw.parameters = {ANTITOKEN_DEPTH = 1 : ui32, DATA_TYPE = !handshake.channel<i12>}}
// HW-DAG: hw.module.extern @handshake_select_1({{.*}}hw.name = "handshake.select", hw.parameters = {ANTITOKENS = 0 : ui32, ANTITOKEN_DEPTH = 1 : ui32, DATA_TYPE = !handshake.channel<i12>}}

// CHECK-DAG: select0 : entity work.handshake_select(arch) generic map(12)
// CHECK-DAG: select1 : entity work.handshake_select_join(arch) generic map(12)

// FILES-DAG: handshake_select_join.vhd
// FILES-DAG: handshake_select.vhd

// The condition and the true value come in cycle 1, the false value in
// cycle 5. The early form's result leaves in the cycle after its inputs are
// offered, and its unchosen value is taken four cycles later; the join
// form's result leaves when the third input comes, and all three inputs
// are taken in that one cycle.
// SIM: early: result in cycle 2, the value it does not choose taken in cycle 6
// SIM: together: result in cycle 6, inputs taken in cycles 6 6 6

handshake.func @seljoin(%c: !handshake.channel<i1>, %a: !handshake.channel<i12>, %b: !handshake.channel<i12>, %d: !handshake.channel<i1>, %e: !handshake.channel<i12>, %f: !handshake.channel<i12>) -> (!handshake.channel<i12>, !handshake.channel<i12>)
    attributes {argNames = ["c", "a", "b", "d", "e", "f"], resNames = ["early", "together"]} {
  %early = select %c[%a, %b] : <i1>, <i12>
  %together = select %d[%e, %f] {hw.parameters = {ANTITOKENS = 0 : ui32}} : <i1>, <i12>
  end %early, %together : <i12>, <i12>
}
