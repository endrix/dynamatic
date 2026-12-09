// REQUIRES: ghdl
// RUN: rm -rf %t && mkdir -p %t
// RUN: dynamatic-opt %s --lower-handshake-to-hw > %t/ss.hw
// RUN: export-rtl %t/ss.hw %t/vhdl %dynamatic_src_root/data/rtl-config-vhdl.json --dynamatic-path %dynamatic_src_root --hdl vhdl
// RUN: cd %t/vhdl && ghdl -a --std=08 handshake_state_store_0.vhd handshake_state_store_1.vhd forms.vhd forms_wrapper.vhd && ghdl -e --std=08 forms_wrapper
// RUN: cat %t/vhdl/handshake_state_store_0.vhd %t/vhdl/handshake_state_store_1.vhd | FileCheck %s --check-prefix=UNIT
// RUN: FileCheck %s --check-prefix=TOP --input-file=%t/vhdl/forms.vhd

// The state store through the exporter: the parameters reach the unit
// generator through the configuration's command (each a Python literal
// quoted through the shell), each unit is written under its module's name,
// the instances map the RTL's ports by name, and the design elaborates.

// The description's counter: the answers are wires from the registers; write
// port 0 takes when its set, next and go are all valid and its last
// acknowledgment has left; the fsm field is the OR of the two nexts, each
// gated by its port's take; the counter resets to 5.
// UNIT: -- handshake_state_store_0 : state_store({'field_widths': [32, 2], 'field_inits': [5, 0], 'fsm_field': 1, 'field_array': [], 'field_elem': [], 'read_fields': {{\[\[}}1], [0]], 'set_widths': [32], 'write_set': [0, -1], 'write_next': [0, 1], 'write_go': [0, -1], 'write_items': {{\[\[}}0, 32, 0, 0], []], 'write_floats': []})
// UNIT: entity handshake_state_store_0 is
// UNIT:   val0 <= q_f1;
// UNIT:   val0_valid <= ask0_valid;
// UNIT:   ask0_ready <= val0_ready;
// UNIT:   all_w0 <= set0_valid and next0_valid and go0_valid;
// UNIT:   take_w0 <= all_w0 and not pend_w0;
// UNIT:   ack0_valid <= take_w0 or pend_w0;
// UNIT:   d_f0 <= (set0(31 downto 0) and (31 downto 0 => tr_w0)) or ("00000000000000000000000000000101" and (31 downto 0 => rst));
// UNIT:   d_f1 <= (next0 and (1 downto 0 => tr_w0)) or (next1 and (1 downto 0 => tr_w1));
// UNIT:   pend_w0 <= (take_w0 or pend_w0) and not ack0_ready;

// A register array of two elements beside an 80-bit field and an i7: each
// element takes the array's value under its own enable and index (element 1
// resets to 9); the 80-bit field resets to 2^64 + 1, the i7 to all ones.
// UNIT: -- handshake_state_store_1 : state_store({'field_widths': [8, 8, 80, 7], 'field_inits': [0, 9, 18446744073709551617, 127], 'fsm_field': -1, 'field_array': [0, 0, -1, -1], 'field_elem': [0, 1, 0, 0]
// UNIT: entity handshake_state_store_1 is
// UNIT:   val0 : out std_logic_vector(102 downto 0);
// UNIT:   val0 <= q_f3 & q_f2 & q_f1 & q_f0;
// UNIT:   pe_a0 <= (tr_w0 and set0(0));
// UNIT:   pi_a0 <= (set0(1 downto 1) and (0 downto 0 => tr_w0));
// UNIT:   pv_a0 <= (set0(9 downto 2) and (7 downto 0 => tr_w0));
// UNIT:   e_f0 <= '1' when rst = '1' or (pe_a0 = '1' and unsigned(pi_a0) = 0) else '0';
// UNIT:   d_f0 <= pv_a0;
// UNIT:   e_f1 <= '1' when rst = '1' or (pe_a0 = '1' and unsigned(pi_a0) = 1) else '0';
// UNIT:   d_f1 <= pv_a0 or ("00001001" and (7 downto 0 => rst));
// UNIT:   d_f2 <= (set0(89 downto 10) and (79 downto 0 => tr_w0)) or ("00000000000000010000000000000000000000000000000000000000000000000000000000000001" and (79 downto 0 => rst));
// UNIT:   d_f3 <= (set0(96 downto 90) and (6 downto 0 => tr_w0)) or ("1111111" and (6 downto 0 => rst));

// TOP:      state_store0 : entity work.handshake_state_store_0(arch)
// TOP-NEXT:   port map(
// TOP-NEXT:     ask0_valid => aD_valid,
// TOP-NEXT:     ask0_ready => aD_ready,
// TOP-NEXT:     ask1_valid => a0_valid,
// TOP-NEXT:     ask1_ready => a0_ready,
// TOP-NEXT:     set0 => s0,
// TOP-NEXT:     set0_valid => s0_valid,
// TOP-NEXT:     set0_ready => s0_ready,
// TOP-NEXT:     next0 => n0,
// TOP-NEXT:     next0_valid => n0_valid,
// TOP-NEXT:     next0_ready => n0_ready,
// TOP-NEXT:     next1 => n1,
// TOP-NEXT:     next1_valid => n1_valid,
// TOP-NEXT:     next1_ready => n1_ready,
// TOP-NEXT:     go0_valid => g0_valid,
// TOP-NEXT:     go0_ready => g0_ready,
// TOP-NEXT:     clk => clk,
// TOP-NEXT:     rst => rst,
// TOP-NEXT:     val0 => state_store0_val0,
// TOP-NEXT:     val0_valid => state_store0_val0_valid,
// TOP-NEXT:     val0_ready => state_store0_val0_ready,
// TOP-NEXT:     val1 => state_store0_val1,
// TOP:          ack1_valid => state_store0_ack1_valid,
// TOP-NEXT:     ack1_ready => state_store0_ack1_ready
// TOP:      state_store1 : entity work.handshake_state_store_1(arch)
handshake.func @forms(%aD: !handshake.control<>, %a0: !handshake.control<>,
                      %s0: !handshake.channel<i32>, %n0: !handshake.channel<i2>,
                      %n1: !handshake.channel<i2>, %g0: !handshake.control<>,
                      %b0: !handshake.control<>, %r0: !handshake.channel<i101>,
                      %h0: !handshake.control<>, ...)
    -> (!handshake.channel<i2>, !handshake.channel<i32>, !handshake.control<>,
        !handshake.control<>, !handshake.channel<i103>, !handshake.control<>,
        !handshake.control<>)
    attributes {argNames = ["aD", "a0", "s0", "n0", "n1", "g0", "b0", "r0", "h0"],
                resNames = ["vD", "v0", "k0", "k1", "w0", "l0", "l1"]} {
  %v:2, %k:2 = state_store ask(%aD, %a0) set(%s0 : <i32>) next(%n0 : <i2>, %n1 : <i2>) go(%g0)
      {fieldWidths = array<i64: 32, 2>, fieldInits = [5 : i32, 0 : i2],
       fsmField = 1 : i64,
       readFields = [array<i64: 1>, array<i64: 0>],
       writeSet = array<i64: 0, -1>, writeNext = array<i64: 0, 1>,
       writeGo = array<i64: 0, -1>,
       writeItems = [array<i64: 0, 32, 0, 0>, array<i64>]}
  %w, %l:2 = state_store ask(%b0) set(%r0 : <i101>) go(%h0)
      {fieldWidths = array<i64: 8, 8, 80, 7>,
       fieldInits = [0 : i8, 9 : i8, 18446744073709551617 : i80, -1 : i7],
       fieldArray = array<i64: 0, 0, -1, -1>, fieldElem = array<i64: 0, 1, 0, 0>,
       readFields = [array<i64: 0, 1, 2, 3>],
       writeSet = array<i64: 0, -1>, writeNext = array<i64: -1, -1>, writeGo = array<i64: -1, 0>,
       writeItems = [array<i64: 0, 1, 1, 0, 1, 1, 2, 0, 2, 8, 3, 0, 10, 80, 0, 2, 90, 7, 0, 3>, array<i64>]}
  end %v#0, %v#1, %k#0, %k#1, %w, %l#0, %l#1 : <i2>, <i32>, <>, <>, <i103>, <>, <>
}
