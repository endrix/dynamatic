// REQUIRES: ghdl
// RUN: rm -rf %t && mkdir -p %t
// RUN: dynamatic-opt %s --lower-handshake-to-hw > %t/wm.hw
// RUN: export-rtl %t/wm.hw %t/vhdl %dynamatic_src_root/data/rtl-config-vhdl.json --dynamatic-path %dynamatic_src_root --hdl vhdl
// RUN: cd %t/vhdl && ghdl -a --std=08 types.vhd handshake_watched_merge_0.vhd handshake_watched_merge_1.vhd forms.vhd forms_wrapper.vhd && ghdl -e --std=08 forms_wrapper
// RUN: cat %t/vhdl/handshake_watched_merge_0.vhd %t/vhdl/handshake_watched_merge_1.vhd | FileCheck %s --check-prefix=UNIT
// RUN: FileCheck %s --check-prefix=TOP --input-file=%t/vhdl/forms.vhd

// The watched merge through the exporter: the parameters reach the unit
// generator through the configuration's command (the width from the first
// input), each unit is written under its module's name, the instances map
// the RTL's ports by name (the inputs an array's elements, each `left` its
// own port), and the design elaborates.

// Two writers of 32 bits, no slot: a `left` is the take itself, and what
// says it can be taken is its ready.
// UNIT: -- handshake_watched_merge_0 : watched_merge({'size': 2, 'bitwidth': 32, 'left_slots': 0})
// UNIT: entity handshake_watched_merge_0 is
// UNIT:   ins       : in  data_array(2 - 1 downto 0)(32 - 1 downto 0);
// UNIT:   left1_ready : in  std_logic
// UNIT:   offer <= ins_valid and room;
// UNIT:   first      <= offer and not before(STAGES);
// UNIT:   outs_valid <= '1' when unsigned(offer) /= 0 else '0';
// UNIT:   take       <= first when outs_ready = '1' else (others => '0');
// UNIT:   ins_ready  <= take;
// UNIT:   left0_valid <= take(0);
// UNIT:   room(0) <= left0_ready;
// UNIT:   left1_valid <= take(1);
// UNIT:   room(1) <= left1_ready;

// Three writers of no data, each `left` behind its slot: the take goes
// into the slot, and what says it can be taken is the slot's register.
// UNIT: -- handshake_watched_merge_1 : watched_merge({'size': 3, 'bitwidth': 0, 'left_slots': 1})
// UNIT: entity handshake_watched_merge_1_left_slot is
// UNIT:   ins_ready  <= not fullReg;
// UNIT: entity handshake_watched_merge_1 is
// UNIT-NOT: data_array
// UNIT:   left_slot2 : entity work.handshake_watched_merge_1_left_slot(arch)
// UNIT:       ins_valid  => take(2),
// UNIT-NEXT:  ins_ready  => room(2),
// UNIT-NEXT:  outs_valid => left2_valid,
// UNIT-NEXT:  outs_ready => left2_ready

// TOP:      out0 : entity work.handshake_watched_merge_0(arch)
// TOP-NEXT:   port map(
// TOP-NEXT:     ins(0) => a,
// TOP-NEXT:     ins(1) => b,
// TOP-NEXT:     ins_valid(0) => a_valid,
// TOP-NEXT:     ins_valid(1) => b_valid,
// TOP-NEXT:     ins_ready(0) => a_ready,
// TOP-NEXT:     ins_ready(1) => b_ready,
// TOP-NEXT:     clk => clk,
// TOP-NEXT:     rst => rst,
// TOP-NEXT:     outs => out0_outs,
// TOP-NEXT:     outs_valid => out0_outs_valid,
// TOP-NEXT:     outs_ready => out0_outs_ready,
// TOP-NEXT:     left0_valid => out0_left0_valid,
// TOP-NEXT:     left0_ready => out0_left0_ready,
// TOP-NEXT:     left1_valid => out0_left1_valid,
// TOP-NEXT:     left1_ready => out0_left1_ready
// TOP:      sync : entity work.handshake_watched_merge_1(arch)
// TOP-NEXT:   port map(
// TOP-NEXT:     ins_valid(0) => c_valid,
// TOP:          left2_valid => sync_left2_valid,
// TOP-NEXT:     left2_ready => sync_left2_ready
handshake.func @forms(%a: !handshake.channel<i32>, %b: !handshake.channel<i32>,
                      %c: !handshake.control<>, %d: !handshake.control<>,
                      %e: !handshake.control<>, ...)
    -> (!handshake.channel<i32>, !handshake.control<>, !handshake.control<>,
        !handshake.control<>, !handshake.control<>, !handshake.control<>,
        !handshake.control<>)
    attributes {argNames = ["a", "b", "c", "d", "e"],
                resNames = ["o", "la", "lb", "p", "lc", "ld", "le"]} {
  %o, %l:2 = watched_merge %a, %b {handshake.name = "out0"} : <i32>
  %p, %m:3 = watched_merge %c, %d, %e {handshake.name = "sync", leftSlots} : <>
  end %o, %l#0, %l#1, %p, %m#0, %m#1, %m#2 : <i32>, <>, <>, <>, <>, <>, <>
}
