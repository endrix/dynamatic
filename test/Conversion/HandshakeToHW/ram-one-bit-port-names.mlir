// REQUIRES: ghdl
// RUN: rm -rf %t && mkdir -p %t
// RUN: dynamatic-opt %s --lower-handshake-to-hw > %t/hw.mlir
// RUN: export-rtl %t/hw.mlir %t/rtl %dynamatic_src_root/data/rtl-config-vhdl.json --dynamatic-path %dynamatic_src_root --hdl vhdl
// RUN: FileCheck %s --input-file=%t/rtl/flags.vhd
// RUN: cd %t/rtl && ghdl -i --std=08 *.vhd && ghdl -m --std=08 flags

// A ONE-BIT SIGNAL IS A VECTOR BY ITS PORT'S NAME, NOT ITS INSTANCE'S. The
// writer declares a one-bit raw signal std_logic, except the address and
// data signals of a memory, which the generated RAM and controller declare
// std_logic_vector(0 downto 0) at one bit. It told them apart by the
// signal's name, `<instance>_<port>`, anywhere in it: a RAM of booleans whose
// instances are named for what they address (MPEG-4's `DCRaddressing`
// actor under the elastic round) had its `loadEn` and `storeEn` declared as
// vectors too, which GHDL refuses ("can't associate ... with port
// loadEn"). The port's name decides.

// CHECK-DAG: signal dcr_addressing_mem_mc_loadEn : std_logic;
// CHECK-DAG: signal dcr_addressing_mem_mc_storeEn : std_logic;
// CHECK-DAG: signal dcr_addressing_mem_mc_loadAddr : std_logic_vector(1 downto 0);
// CHECK-DAG: signal dcr_addressing_mem_mc_storeData : std_logic_vector(0 downto 0);
// CHECK-DAG: signal dcr_addressing_mem_ram_loadData : std_logic_vector(0 downto 0);
module {
  handshake.func @flags(%a: !handshake.channel<i2>, %d: !handshake.channel<i1>, %l: !handshake.channel<i2>,
                        %start: !handshake.control<>, ...) -> (!handshake.channel<i1>, !handshake.control<>)
      attributes {argNames = ["sa", "sd", "la", "start"], resNames = ["out0", "end"]} {
    %s:3 = fork [3] %start : <>
    %ld, %done = mem_controller[%mem : memref<4xi1>] %s#0 (%cnt, %sa, %sd, %la) %s#1 {connectedBlocks = [0 : i32], handshake.name = "dcr_addressing_mem_mc"} : (!handshake.channel<i32>, !handshake.channel<i2>, !handshake.channel<i1>, !handshake.channel<i2>) -> !handshake.channel<i1>
    %mem = "handshake.ram"() <{initialValue = dense<false> : tensor<4xi1>}> {handshake.name = "dcr_addressing_mem_ram"} : () -> memref<4xi1>
    %cnt = constant %s#2 {value = 1 : i32, handshake.bb = 0 : ui32} : <>, <i32>
    %sa, %sd = store[%a] %d {handshake.bb = 0 : ui32} : <i2>, <i1>, <i2>, <i1>
    %la, %lv = load[%l] %ld {handshake.bb = 0 : ui32} : <i2>, <i1>, <i2>, <i1>
    end {handshake.bb = 0 : ui32} %lv, %done : <i1>, <>
  }
}
