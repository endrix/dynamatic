// REQUIRES: ghdl
// RUN: rm -rf %t && mkdir -p %t
// RUN: dynamatic-opt %s --lower-handshake-to-hw > %t/genunits5.hw
// RUN: export-rtl %t/genunits5.hw %t/vhdl %dynamatic_src_root/data/rtl-config-vhdl.json --dynamatic-path %dynamatic_src_root --hdl vhdl
// RUN: FileCheck %s --input-file=%t/vhdl/genunits5.vhd
// RUN: ls %t/vhdl | FileCheck %s --check-prefix=FILES
// RUN: cd %t/vhdl && ghdl -i --std=08 *.vhd && ghdl -m --std=08 genunits5

// The mux and the control merge: generic entities
// (data/vhdl/handshake/generic), one of two, with or without data; whether a
// mux keeps the slot behind its select (TEHB) is a generic, and any TEHB but 0
// keeps it. A unit on speculative channels is generated.

// CHECK-DAG: mux0 : entity work.handshake_mux(arch) generic map(2, 12, 1, 1)
// CHECK-DAG: mux1 : entity work.handshake_mux(arch) generic map(3, 12, 2, 0)
// CHECK-DAG: mux2 : entity work.handshake_mux_dataless(arch) generic map(2, 1, 1)
// CHECK-DAG: mux3 : entity work.handshake_mux_dataless(arch) generic map(3, 2, 0)
// CHECK-DAG: mux4 : entity work.handshake_mux_{{[0-9]+}}(arch)
// CHECK-DAG: mux5 : entity work.handshake_mux(arch) generic map(2, 12, 1, 2)
// CHECK-DAG: cmerge0 : entity work.handshake_control_merge_dataless(arch) generic map(2, 1)
// CHECK-DAG: cmerge1 : entity work.handshake_control_merge_dataless(arch) generic map(3, 2)
// CHECK-DAG: cmerge2 : entity work.handshake_control_merge(arch) generic map(2, 12, 1)
// CHECK-DAG: cmerge3 : entity work.handshake_control_merge_{{[0-9]+}}(arch)

// FILES:      handshake_control_merge.vhd
// FILES-NEXT: handshake_control_merge_{{[0-9]+}}.vhd
// FILES-NEXT: handshake_control_merge_dataless.vhd
// FILES:      handshake_mux.vhd
// FILES-NEXT: handshake_mux_{{[0-9]+}}.vhd
// FILES-NEXT: handshake_mux_dataless.vhd

handshake.func @genunits5(%a: !handshake.channel<i12>, %b: !handshake.channel<i12>, %sel: !handshake.channel<i1>, %sel2: !handshake.channel<i2>, %sel3: !handshake.channel<i1>, %selc: !handshake.channel<i1>, %selc2: !handshake.channel<i2>, %x: !handshake.control<>, %y: !handshake.control<>, %z: !handshake.control<>, %s: !handshake.channel<i12, [spec: i1]>, %t: !handshake.channel<i12, [spec: i1]>, %ss: !handshake.channel<i1, [spec: i1]>, %start: !handshake.control<>) -> (!handshake.channel<i12>, !handshake.control<>, !handshake.channel<i12, [spec: i1]>, !handshake.channel<i12>, !handshake.channel<i1>, !handshake.channel<i12, [spec: i1]>, !handshake.channel<i1, [spec: i1]>, !handshake.control<>) attributes {argNames = ["a", "b", "sel", "sel2", "sel3", "selc", "selc2", "x", "y", "z", "s", "t", "ss", "start"], resNames = ["om", "oj", "oms", "ocd", "oci", "ocs", "ocsi", "end"]} {
  %a0, %a1, %a2, %a3 = fork [4] %a {handshake.name = "fork0"} : <i12>
  %b0, %b1, %b2 = fork [3] %b {handshake.name = "fork1"} : <i12>
  %m0 = mux %sel [%a0, %b0] {handshake.name = "mux0"} : <i1>, [<i12>, <i12>] to <i12>
  %m1 = mux %sel2 [%m0, %a1, %b1] {handshake.name = "mux1", hw.parameters = {TEHB = 0 : i64}} : <i2>, [<i12>, <i12>, <i12>] to <i12>
  %m5 = mux %sel3 [%m1, %a3] {handshake.name = "mux5", hw.parameters = {TEHB = 2 : i64}} : <i1>, [<i12>, <i12>] to <i12>
  %x0, %x1, %x2, %x3 = fork [4] %x {handshake.name = "fork2"} : <>
  %y0, %y1, %y2 = fork [3] %y {handshake.name = "fork3"} : <>
  %z0, %z1 = fork [2] %z {handshake.name = "fork4"} : <>
  %m2 = mux %selc [%x0, %y0] {handshake.name = "mux2"} : <i1>, [<>, <>] to <>
  %m3 = mux %selc2 [%m2, %x1, %y1] {handshake.name = "mux3", hw.parameters = {TEHB = 0 : i64}} : <i2>, [<>, <>, <>] to <>
  %s0, %s1 = fork [2] %s {handshake.name = "fork5"} : <i12, [spec: i1]>
  %t0, %t1 = fork [2] %t {handshake.name = "fork6"} : <i12, [spec: i1]>
  %m4 = mux %ss [%s0, %t0] {handshake.name = "mux4"} : <i1, [spec: i1]>, [<i12, [spec: i1]>, <i12, [spec: i1]>] to <i12, [spec: i1]>
  %cm0, %ci0 = control_merge [%x2, %y2] {handshake.name = "cmerge0"} : [<>, <>] to <>, <i1>
  sink %ci0 {handshake.name = "sink0"} : <i1>
  %cm1, %ci1 = control_merge [%cm0, %x3, %z0] {handshake.name = "cmerge1"} : [<>, <>, <>] to <>, <i2>
  sink %ci1 {handshake.name = "sink1"} : <i2>
  %cm2, %ci2 = control_merge [%a2, %b2] {handshake.name = "cmerge2"} : [<i12>, <i12>] to <i12>, <i1>
  %cm3, %ci3 = control_merge [%s1, %t1] {handshake.name = "cmerge3"} : [<i12, [spec: i1]>, <i12, [spec: i1]>] to <i12, [spec: i1]>, <i1, [spec: i1]>
  %j = join %m3, %cm1, %z1 {handshake.name = "join0"} : <>
  end {handshake.name = "end0"} %m5, %j, %m4, %cm2, %ci2, %cm3, %ci3, %start : <i12>, <>, <i12, [spec: i1]>, <i12>, <i1>, <i12, [spec: i1]>, <i1, [spec: i1]>, <>
}
