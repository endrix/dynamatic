// REQUIRES: ghdl
// RUN: rm -rf %t && mkdir -p %t
// RUN: dynamatic-opt %s --lower-handshake-to-hw > %t/vq.hw
// RUN: export-rtl %t/vq.hw %t/vhdl %dynamatic_src_root/data/rtl-config-vhdl.json --dynamatic-path %dynamatic_src_root --hdl vhdl
// RUN: cd %t/vhdl && ghdl -a --std=08 handshake_view_queue_0.vhd handshake_view_queue_1.vhd handshake_view_queue_2.vhd handshake_view_queue_3.vhd handshake_view_queue_4.vhd forms.vhd forms_wrapper.vhd && ghdl -e --std=08 forms_wrapper
// RUN: cat %t/vhdl/handshake_view_queue_0.vhd %t/vhdl/handshake_view_queue_1.vhd %t/vhdl/handshake_view_queue_2.vhd %t/vhdl/handshake_view_queue_3.vhd %t/vhdl/handshake_view_queue_4.vhd | FileCheck %s --check-prefix=UNIT
// RUN: FileCheck %s --check-prefix=TOP --input-file=%t/vhdl/forms.vhd

// Every form of the view queue through the exporter: the parameters reach
// the unit generator through the configuration's command (the readers as a
// quoted string through the shell and the generator's parameter parsing),
// each unit is written under its module's name, the instances map the RTL's
// ports by name, and the design elaborates. The last is the view with no
// slot: the readers' outputs and the view are wires from `ins`.

// UNIT: -- handshake_view_queue_0 : view_queue({'num_slots': 2, 'bitwidth': 8, 'readers': '1,1', 'peek': 1, 'view': 1})
// UNIT: entity handshake_view_queue_0 is
// UNIT: cview : out std_logic_vector(9 downto 0);
// UNIT: -- handshake_view_queue_1 : view_queue({'num_slots': 128, 'bitwidth': 32, 'readers': '64sw', 'peek': 0, 'view': 0})
// UNIT: can0 <= '1' when count >= 64 or (owed0 = '1' and count >= 1) else '0';
// UNIT: -- handshake_view_queue_2 : view_queue({'num_slots': 4, 'bitwidth': 8, 'readers': '2', 'peek': 0, 'view': 0})
// UNIT: outs0 : out std_logic_vector(15 downto 0);
// UNIT: outs0 <= mem((head + 1) mod 4) & mem((head + 0) mod 4);
// UNIT: -- handshake_view_queue_3 : view_queue({'num_slots': 4, 'bitwidth': 8, 'readers': '1', 'peek': 0, 'view': 1})
// UNIT: cview : out std_logic_vector(2 downto 0);
// UNIT: -- handshake_view_queue_4 : view_queue({'num_slots': 0, 'bitwidth': 8, 'readers': '1,1', 'peek': 1, 'view': 1})
// UNIT: cview : out std_logic_vector(8 downto 0);
// UNIT: outs1 <= ins;
// UNIT: cview_c <= ins & ins_valid;

// TOP:      view_queue0 : entity work.handshake_view_queue_0(arch)
// TOP-NEXT:   port map(
// TOP-NEXT:     ins => x,
// TOP-NEXT:     ins_valid => x_valid,
// TOP-NEXT:     ins_ready => x_ready,
// TOP-NEXT:     take0_valid => t0_valid,
// TOP-NEXT:     take0_ready => t0_ready,
// TOP-NEXT:     take1_valid => t1_valid,
// TOP-NEXT:     take1_ready => t1_ready,
// TOP-NEXT:     cask_valid => a_valid,
// TOP-NEXT:     cask_ready => a_ready,
handshake.func @forms(%x: !handshake.channel<i8>, %t0: !handshake.control<>,
                      %t1: !handshake.control<>, %a: !handshake.control<>,
                      %s: !handshake.channel<i32>, %st: !handshake.control<>,
                      %w: !handshake.channel<i8>, %wt: !handshake.control<>,
                      %b: !handshake.channel<i8>, %bt: !handshake.control<>,
                      %ba: !handshake.control<>, %z: !handshake.channel<i8>,
                      %zt0: !handshake.control<>, %zt1: !handshake.control<>,
                      %za: !handshake.control<>, ...)
    -> (!handshake.channel<i8>, !handshake.channel<i8>, !handshake.control<>,
        !handshake.control<>, !handshake.channel<i10>,
        !handshake.channel<i32>, !handshake.control<>,
        !handshake.channel<i16>, !handshake.control<>,
        !handshake.channel<i8>, !handshake.control<>, !handshake.channel<i3>,
        !handshake.channel<i8>, !handshake.channel<i8>, !handshake.control<>,
        !handshake.control<>, !handshake.channel<i9>)
    attributes {argNames = ["x", "t0", "t1", "a", "s", "st", "w", "wt", "b",
                            "bt", "ba", "z", "zt0", "zt1", "za"],
                resNames = ["o0", "o1", "k0", "k1", "v", "so", "sk", "wo", "wk",
                            "bo", "bk", "bv", "zo0", "zo1", "zk0", "zk1", "zv"]} {
  %o:2, %k:2, %v = view_queue %x take(%t0, %t1) ask(%a)
      {numSlots = 2 : i64, rates = array<i64: 1, 1>, peek = 1 : i64} : <i8>
  %so, %sk = view_queue %s take(%st) {numSlots = 128 : i64, rates = array<i64: 64>,
      serial = array<i64: 0>, waitWhole = array<i64: 0>} : <i32>
  %wo, %wk = view_queue %w take(%wt) {numSlots = 4 : i64, rates = array<i64: 2>} : <i8>
  %bo, %bk, %bv = view_queue %b take(%bt) ask(%ba)
      {numSlots = 4 : i64, rates = array<i64: 1>} : <i8>
  %zo:2, %zk:2, %zv = view_queue %z take(%zt0, %zt1) ask(%za)
      {numSlots = 0 : i64, rates = array<i64: 1, 1>, peek = 1 : i64} : <i8>
  end %o#0, %o#1, %k#0, %k#1, %v, %so, %sk, %wo, %wk, %bo, %bk, %bv,
      %zo#0, %zo#1, %zk#0, %zk#1, %zv
    : <i8>, <i8>, <>, <>, <i10>, <i32>, <>, <i16>, <>, <i8>, <>, <i3>,
      <i8>, <i8>, <>, <>, <i9>
}
