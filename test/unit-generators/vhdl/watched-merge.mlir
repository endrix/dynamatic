// RUN: rm -rf %t && mkdir %t && cd %t
// RUN: python3 %dynamatic_src_root/tools/unit-generators/vhdl/vhdl-unit-generator.py -n m -o %t/m.vhd -t watched_merge -p size=3 bitwidth=8 left_slots=0
// RUN: FileCheck %s --input-file %t/m.vhd --check-prefix=PLAIN
// RUN: python3 %dynamatic_src_root/tools/unit-generators/vhdl/vhdl-unit-generator.py -n s -o %t/s.vhd -t watched_merge -p size=2 bitwidth=0 left_slots=1
// RUN: FileCheck %s --input-file %t/s.vhd --check-prefix=SLOTS
// RUN: G=%dynamatic_src_root/tools/unit-generators/vhdl/vhdl-unit-generator.py; for p in \
// RUN:   "size=0 bitwidth=8" \
// RUN:   "size=2 bitwidth=-1" \
// RUN:   "size=2 bitwidth=8 left_slots=2"; do \
// RUN:   ! python3 $G -n bad -o %t/bad.vhd -t watched_merge -p $p 2>&1 || exit 1; \
// RUN:   done | FileCheck %s --check-prefix=BAD

// The watched merge's unit (handshake.watched_merge) from the generator
// alone.

// Three writers of 8 bits, no slot. An input offers when it is valid and
// its `left` can be taken; the lowest offer is the first (the merge's
// parallel prefix OR, over the offers); the output is valid on any offer,
// with the first's data; and the first's ready and its `left` are the take:
// the first, when the output is ready. With no slot a `left` can be taken
// when its ready says so.
// PLAIN:      entity m is
// PLAIN:        ins       : in  data_array(3 - 1 downto 0)(8 - 1 downto 0);
// PLAIN-NEXT:   ins_valid : in  std_logic_vector(3 - 1 downto 0);
// PLAIN-NEXT:   ins_ready : out std_logic_vector(3 - 1 downto 0);
// PLAIN:        outs       : out std_logic_vector(8 - 1 downto 0);
// PLAIN-NEXT:   outs_valid : out std_logic;
// PLAIN-NEXT:   outs_ready : in  std_logic;
// PLAIN:        left0_valid : out std_logic;
// PLAIN-NEXT:   left0_ready : in  std_logic;
// PLAIN:        left2_valid : out std_logic;
// PLAIN-NEXT:   left2_ready : in  std_logic
// PLAIN-NEXT: );
// PLAIN:      architecture arch of m is
// PLAIN:        constant STAGES : natural := 2;
// PLAIN:        offer <= ins_valid and room;
// PLAIN:            before(0)(i) <= offer(i - 1);
// PLAIN:        first      <= offer and not before(STAGES);
// PLAIN:          masked(i) <= ins(i) when first(i) = '1' else (others => '0');
// PLAIN:        outs_valid <= '1' when unsigned(offer) /= 0 else '0';
// PLAIN-NEXT:   take       <= first when outs_ready = '1' else (others => '0');
// PLAIN-NEXT:   ins_ready  <= take;
// PLAIN:        left0_valid <= take(0);
// PLAIN-NEXT:   room(0) <= left0_ready;
// PLAIN:        left2_valid <= take(2);
// PLAIN-NEXT:   room(2) <= left2_ready;
// PLAIN-NOT:  one_slot_break_r

// Two writers of no data, each `left` behind its slot (a
// one_slot_break_r): the take enters the slot, the slot's output is the
// `left`, and a `left` can be taken when its slot is empty. No data port
// and no multiplexer.
// SLOTS:      entity s_left_slot is
// SLOTS:        ins_ready  <= not fullReg;
// SLOTS:      entity s is
// SLOTS-NOT:  data_array
// SLOTS-NOT:  masked
// SLOTS:        offer <= ins_valid and room;
// SLOTS:        left_slot0 : entity work.s_left_slot(arch)
// SLOTS-NEXT:     port map(
// SLOTS-NEXT:       clk        => clk,
// SLOTS-NEXT:       rst        => rst,
// SLOTS-NEXT:       ins_valid  => take(0),
// SLOTS-NEXT:       ins_ready  => room(0),
// SLOTS-NEXT:       outs_valid => left0_valid,
// SLOTS-NEXT:       outs_ready => left0_ready
// SLOTS:        left_slot1 : entity work.s_left_slot(arch)

// What the generator refuses.
// BAD: a watched merge of 0 inputs
// BAD: tokens of -1 bits
// BAD: left_slots is 0 or 1, not 2
