// REQUIRES: ghdl
// RUN: rm -rf %t && mkdir -p %t
// RUN: dynamatic-opt %s --lower-handshake-to-hw > %t/sc.hw
// RUN: export-rtl %t/sc.hw %t/vhdl %dynamatic_src_root/data/rtl-config-vhdl.json --dynamatic-path %dynamatic_src_root --hdl vhdl
// RUN: cd %t/vhdl && ghdl -a --std=08 handshake_split_0.vhd handshake_split_1.vhd handshake_concat_0.vhd handshake_concat_1.vhd sc.vhd sc_wrapper.vhd && ghdl -e --std=08 sc_wrapper
// RUN: cat %t/vhdl/handshake_split_0.vhd %t/vhdl/handshake_split_1.vhd %t/vhdl/handshake_concat_0.vhd %t/vhdl/handshake_concat_1.vhd | FileCheck %s --check-prefix=UNIT
// RUN: FileCheck %s --check-prefix=TOP --input-file=%t/vhdl/sc.vhd

// A split and a concat through the exporter: the windows reach the unit
// generator as lists through the configuration's command, each unit is
// written under its module's name, the instances map the RTL's ports by
// name, and the design elaborates. A split of one output is the window and
// no register; a concat of one input a wire.

// UNIT: -- handshake_split_0 : split({'input_width': 96, 'offsets': [0, 32, 40], 'widths': [32, 8, 56]})
// UNIT: entity handshake_split_0 is
// UNIT: outs2 : out std_logic_vector(56 - 1 downto 0)
// UNIT: generateBlocks : for i in 3 - 1 downto 0 generate
// UNIT: outs0 <= ins(31 downto 0);
// UNIT: outs1 <= ins(39 downto 32);
// UNIT: outs2 <= ins(95 downto 40);
// UNIT: -- handshake_split_1 : split({'input_width': 8, 'offsets': [3], 'widths': [4]})
// UNIT-NOT: regblock
// UNIT: outs0 <= ins(6 downto 3);
// UNIT-NEXT: outs0_valid <= ins_valid;
// UNIT-NEXT: ins_ready   <= outs0_ready;
// UNIT: -- handshake_concat_0 : concat({'widths': [32, 8, 56]})
// UNIT: insReady(i) <= validBelow and readyOf(i);
// UNIT: outs(31 downto 0) <= ins0;
// UNIT: outs(39 downto 32) <= ins1;
// UNIT: outs(95 downto 40) <= ins2;
// UNIT: -- handshake_concat_1 : concat({'widths': [4]})
// UNIT: outs(3 downto 0) <= ins0;
// UNIT-NEXT: outs_valid <= ins0_valid;
// UNIT-NEXT: ins0_ready <= outs_ready;

// TOP: split0 : entity work.handshake_split_0(arch)
// TOP: outs1 => split0_outs1,
// TOP: outs1_valid => split0_outs1_valid,
// TOP: concat0 : entity work.handshake_concat_0(arch)
// TOP: ins2 => split0_outs2,
handshake.func @sc(%state: !handshake.channel<i96>, %b: !handshake.channel<i8>, ...)
    -> (!handshake.channel<i96>, !handshake.channel<i4>)
    attributes {argNames = ["state", "b"], resNames = ["fields", "w"]} {
  %a, %c, %d = split %state {offsets = array<i64: 0, 32, 40>, handshake.name = "split0"} : <i96> to <i32>, <i8>, <i56>
  %n = concat %a, %c, %d {handshake.name = "concat0"} : <i32>, <i8>, <i56> to <i96>
  %w = split %b {offsets = array<i64: 3>, handshake.name = "split1"} : <i8> to <i4>
  %x = concat %w {handshake.name = "concat1"} : <i4> to <i4>
  end %n, %x : <i96>, <i4>
}
