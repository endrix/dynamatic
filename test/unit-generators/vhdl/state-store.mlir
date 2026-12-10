// RUN: rm -rf %t && mkdir %t && cd %t && set -f
// RUN: python3 %dynamatic_src_root/tools/unit-generators/vhdl/vhdl-unit-generator.py -n c -o %t/c.vhd -t state_store -p field_widths=[8,2] field_inits=[3,0] fsm_field=1 field_array=[] field_elem=[] read_fields=[[0,1]] set_widths=[8] write_set=[0] write_next=[0] write_go=[-1] write_items=[[0,8,0,0]]
// RUN: FileCheck %s --input-file %t/c.vhd --check-prefix=STORE
// RUN: python3 %dynamatic_src_root/tools/unit-generators/vhdl/vhdl-unit-generator.py -n d -o %t/d.vhd -t state_store -p field_widths=[2,2,3] field_inits=[0,1,0] field_array=[0,0,-1] field_elem=[0,1,0] read_fields=[[0,1,2]] set_widths=[5,4] write_set=[0,1] write_next=[-1,-1] write_go=[-1,-1] write_items=[[0,2,0,1,2,3,0,2],[0,1,1,0,1,1,2,0,2,2,3,0]]
// RUN: FileCheck %s --input-file %t/d.vhd --check-prefix=DIRECT
// RUN: python3 %dynamatic_src_root/tools/unit-generators/vhdl/vhdl-unit-generator.py -n f -o %t/f.vhd -t state_store -p field_widths=[32,32,8] field_inits=[1056964608,0,0] read_fields=[[0],[1],[2]] set_widths=[8,32] write_set=[0] write_next=[-1] write_go=[0] write_items=[[0,8,0,2]] write_floats=[[1,0]]
// RUN: FileCheck %s --input-file %t/f.vhd --check-prefix=FLOAT
// RUN: set -f; G=%dynamatic_src_root/tools/unit-generators/vhdl/vhdl-unit-generator.py; for p in \
// RUN:   "field_widths=[] field_inits=[] read_fields=[] write_set=[] write_next=[] write_go=[] write_items=[]" \
// RUN:   "field_widths=[8] field_inits=[0,0] read_fields=[[0]] write_set=[] write_next=[] write_go=[] write_items=[]" \
// RUN:   "field_widths=[0] field_inits=[0] read_fields=[[0]] write_set=[] write_next=[] write_go=[] write_items=[]" \
// RUN:   "field_widths=[2] field_inits=[4] read_fields=[[0]] write_set=[] write_next=[] write_go=[] write_items=[]" \
// RUN:   "field_widths=[2] field_inits=[0] fsm_field=1 read_fields=[[0]] write_set=[] write_next=[] write_go=[] write_items=[]" \
// RUN:   "field_widths=[2] field_inits=[0] read_fields=[[1]] write_set=[] write_next=[] write_go=[] write_items=[]" \
// RUN:   "field_widths=[2] field_inits=[0] read_fields=[[0]] write_set=[-1] write_next=[] write_go=[] write_items=[]" \
// RUN:   "field_widths=[2] field_inits=[0] read_fields=[[0]] write_set=[-1] write_next=[-1] write_go=[-1] write_items=[[]]" \
// RUN:   "field_widths=[2] field_inits=[0] read_fields=[[0]] set_widths=[2] write_set=[1] write_next=[-1] write_go=[-1] write_items=[[]]" \
// RUN:   "field_widths=[2] field_inits=[0] read_fields=[[0]] write_set=[-1] write_next=[0] write_go=[-1] write_items=[[]]" \
// RUN:   "field_widths=[2] field_inits=[0] read_fields=[[0]] set_widths=[2] write_set=[0] write_next=[-1] write_go=[-1] write_items=[[0,2,0]]" \
// RUN:   "field_widths=[2] field_inits=[0] read_fields=[[0]] write_set=[-1] write_next=[-1] write_go=[0] write_items=[[0,2,0,0]]" \
// RUN:   "field_widths=[2] field_inits=[0] read_fields=[[0]] set_widths=[2] write_set=[0] write_next=[-1] write_go=[-1] write_items=[[1,2,0,0]]" \
// RUN:   "field_widths=[2,2] field_inits=[0,0] field_array=[0,0] field_elem=[0,1] read_fields=[[0]] set_widths=[6] write_set=[0] write_next=[-1] write_go=[-1] write_items=[[0,2,0,0,2,1,1,0,3,1,2,0,4,2,3,0]]" \
// RUN:   "field_widths=[2] field_inits=[0] read_fields=[[0]] set_widths=[2] write_set=[0] write_next=[-1] write_go=[-1] write_items=[[0,1,1,0]]" \
// RUN:   "field_widths=[2] field_inits=[0] read_fields=[[0]] set_widths=[2] write_set=[0] write_next=[-1] write_go=[-1] write_items=[[0,2,5,0]]" \
// RUN:   "field_widths=[32] field_inits=[0] read_fields=[[0]] set_widths=[16] write_set=[-1] write_next=[-1] write_go=[-1] write_items=[[]] write_floats=[[0,0]]"; do \
// RUN:   ! python3 $G -n bad -o %t/bad.vhd -t state_store -p $p 2>&1 || exit 1; \
// RUN:   done | FileCheck %s --check-prefix=BAD

// The state store's unit (handshake.state_store) from the generator alone:
// a field of 8 bits that resets to 3 and the fsm field of 2 bits, one read
// port answering both (the first in the low bits), one write port whose set
// writes the field and whose next writes the fsm field.

// The answer is a wire from the registers, valid in the ask's cycle; the
// port takes when its set and next are both valid and its last
// acknowledgment has left, and the acknowledgment is held until taken.
// Each field's next value is its writers' slices, gated by their takes out
// of reset, ORed with its init's ones under reset.
// STORE:      entity c is
// STORE:      val0 : out std_logic_vector(9 downto 0);
// STORE:      ack0_valid : out std_logic;
// STORE:      architecture arch of c is
// STORE:        val0 <= q_f1 & q_f0;
// STORE-NEXT:   val0_valid <= ask0_valid;
// STORE-NEXT:   ask0_ready <= val0_ready;
// STORE-NEXT:   all_w0 <= set0_valid and next0_valid;
// STORE-NEXT:   take_w0 <= all_w0 and not pend_w0;
// STORE-NEXT:   set0_ready <= next0_valid and not pend_w0;
// STORE-NEXT:   next0_ready <= set0_valid and not pend_w0;
// STORE-NEXT:   ack0_valid <= take_w0 or pend_w0;
// STORE-NEXT:   tr_w0 <= take_w0 and not rst;
// STORE-NEXT:   e_f0 <= rst or take_w0;
// STORE-NEXT:   d_f0 <= (set0(7 downto 0) and (7 downto 0 => tr_w0)) or ("00000011" and (7 downto 0 => rst));
// STORE-NEXT:   e_f1 <= rst or take_w0;
// STORE-NEXT:   d_f1 <= (next0 and (1 downto 0 => tr_w0));
// STORE:        if e_f0 = '1' then q_f0 <= d_f0; end if;
// STORE:        pend_w0 <= (take_w0 or pend_w0) and not ack0_ready;

// A direct write of an array's element (an item of kind 0 naming the
// element's field), beside the array's port: element 1 of a two-element
// array (fields 0 and 1, the second reset to 1) is written by port 0
// directly, with a scalar (field 2), and the array by port 1 through its
// port (enable, index, value). The element takes the port's value on a hit
// of its index, or port 0's slice on port 0's take (the writers are
// exclusive, so the OR is the one that took); element 0 only the port's.
// DIRECT:      architecture arch of d is
// DIRECT:        pe_a0 <= (tr_w1 and set1(0));
// DIRECT-NEXT:   pi_a0 <= (set1(1 downto 1) and (0 downto 0 => tr_w1));
// DIRECT-NEXT:   pv_a0 <= (set1(3 downto 2) and (1 downto 0 => tr_w1));
// DIRECT-NEXT:   e_f0 <= '1' when rst = '1' or (pe_a0 = '1' and unsigned(pi_a0) = 0) else '0';
// DIRECT-NEXT:   d_f0 <= pv_a0;
// DIRECT-NEXT:   e_f1 <= '1' when rst = '1' or (pe_a0 = '1' and unsigned(pi_a0) = 1) or (take_w0) = '1' else '0';
// DIRECT-NEXT:   d_f1 <= pv_a0 or (set0(1 downto 0) and (1 downto 0 => tr_w0)) or ("01" and (1 downto 0 => rst));
// DIRECT-NEXT:   e_f2 <= rst or take_w0;
// DIRECT-NEXT:   d_f2 <= (set0(4 downto 2) and (2 downto 0 => tr_w0));

// Float fields (here their bits: the RTL knows no float). Fields 0 and 1
// are floats of 32 bits, field 0 reset to 0.5 (its bits, 0x3f000000), each
// answered alone on a read port of its own; field 2 is a counter of 8 bits.
// Write port 0 takes the counter in its integer set and field 0 whole in a
// float set (`write_floats`, pairs of a set and a field), with its go: one
// take for both, when all three are valid.
// FLOAT:      entity f is
// FLOAT:      val0 : out std_logic_vector(31 downto 0);
// FLOAT:      set1 : in std_logic_vector(31 downto 0);
// FLOAT:      architecture arch of f is
// FLOAT:        val0 <= q_f0;
// FLOAT:        val1 <= q_f1;
// FLOAT:        val2 <= q_f2;
// FLOAT:        all_w0 <= set0_valid and set1_valid and go0_valid;
// FLOAT-NEXT:   take_w0 <= all_w0 and not pend_w0;
// FLOAT-NEXT:   set0_ready <= set1_valid and go0_valid and not pend_w0;
// FLOAT-NEXT:   set1_ready <= set0_valid and go0_valid and not pend_w0;
// FLOAT-NEXT:   go0_ready <= set0_valid and set1_valid and not pend_w0;
// FLOAT-NEXT:   ack0_valid <= take_w0 or pend_w0;
// FLOAT-NEXT:   tr_w0 <= take_w0 and not rst;
// FLOAT-NEXT:   e_f0 <= rst or take_w0;
// FLOAT-NEXT:   d_f0 <= (set1 and (31 downto 0 => tr_w0)) or ("00111111000000000000000000000000" and (31 downto 0 => rst));
// FLOAT-NEXT:   e_f1 <= rst;
// FLOAT-NEXT:   d_f1 <= "00000000000000000000000000000000";
// FLOAT-NEXT:   e_f2 <= rst or take_w0;
// FLOAT-NEXT:   d_f2 <= (set0(7 downto 0) and (7 downto 0 => tr_w0));

// What the generator cannot write is refused, each with its reason (the
// op's verifier refuses each of these first, and more).
// BAD: state store bad: no field
// BAD: state store bad: 1 fields but 2 inits, 1 array ids and 1 element indices
// BAD: state store bad: field 0 of 0 bits
// BAD: state store bad: field 0's init 4 is not 2 bits
// BAD: state store bad: fsm field 1 of 1 fields
// BAD: state store bad: read port 0 answers fields [1] of 1
// BAD: state store bad: the write ports' attributes differ in length
// BAD: state store bad: write port 0 has no channel
// BAD: state store bad: write port 0's set 1 of 1
// BAD: state store bad: write port 0 has a next and there is no fsm field
// BAD: state store bad: write port 0's items are not quadruples
// BAD: state store bad: write port 0 has items and no set
// BAD: state store bad: write port 0: bits [1, 3) of a set of 2
// BAD: state store bad: write port 0 writes element 0 of array 0 directly and the array through its port
// BAD: state store bad: write port 0 writes array 0, which has no element
// BAD: state store bad: write port 0: an item of kind 5
// BAD: state store bad: write port 0: float set 0 of 16 bits for field 0, a scalar of 32 bits, and not the port's integer set
