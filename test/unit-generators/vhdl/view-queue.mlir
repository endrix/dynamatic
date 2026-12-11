// RUN: rm -rf %t && mkdir %t && cd %t
// RUN: python3 %dynamatic_src_root/tools/unit-generators/vhdl/vhdl-unit-generator.py -n r -o %t/r.vhd -t view_queue -p num_slots=2 bitwidth=8 readers="'1,1'" peek=1 view=1
// RUN: FileCheck %s --input-file %t/r.vhd --check-prefix=READERS
// RUN: python3 %dynamatic_src_root/tools/unit-generators/vhdl/vhdl-unit-generator.py -n s -o %t/s.vhd -t view_queue -p num_slots=128 bitwidth=32 readers="'64sw'" peek=0 view=0
// RUN: FileCheck %s --input-file %t/s.vhd --check-prefix=SERIAL
// RUN: python3 %dynamatic_src_root/tools/unit-generators/vhdl/vhdl-unit-generator.py -n z -o %t/z.vhd -t view_queue -p num_slots=0 bitwidth=8 readers="'1,1'" peek=1 view=1
// RUN: FileCheck %s --input-file %t/z.vhd --check-prefix=NOSLOT
// RUN: for p in "2 1x 0 0" "2 none 0 0" "2 3 0 0" "2 1 1 0" "2 2w 0 0" "2 none 0 1" "0 2 0 0" "0 1s 0 0" "0 1sw 0 0" "0 1 2 1" "0 1 1 0" "-1 1 0 0"; do set -- $p; \
// RUN:   ! python3 %dynamatic_src_root/tools/unit-generators/vhdl/vhdl-unit-generator.py -n bad -o %t/bad.vhd -t view_queue -p num_slots=$1 bitwidth=8 readers="'$2'" peek=$3 view=$4 2>&1 || exit 1; \
// RUN:   done | FileCheck %s --check-prefix=BAD

// The view queue's unit (handshake.view_queue), the text of the elastic
// round's prototype generator for each form.

// Two readers of one token: reader 1's take is granted only while reader 0
// asks nothing; a take waits in the queue until its tokens are there and is
// acknowledged in its own transfer's cycle or after; the ask is answered
// with the count no take is owed (2 bits) under the head token, from a
// register that takes, at each edge, the queue as the edge leaves it (the
// head after the cycle's takes, the token a push writes into the slot it
// shows) and keeps the answer while it is not taken. Its input holds the
// view after a take (both readers take one token) and the view after none,
// each from the registers (the push lands in the view when the queue holds
// as many tokens as the view skips); the take selects one.
// READERS:      entity r is
// READERS:      take0_valid : in std_logic;
// READERS:      took0_valid : out std_logic;
// READERS:      outs0 : out std_logic_vector(7 downto 0);
// READERS:      cview : out std_logic_vector(9 downto 0);
// READERS:      grant0 <= '1' when take0_valid = '1' and not (false) else '0';
// READERS:      can0 <= '1' when count >= 1 else '0';
// READERS:      grant1 <= '1' when take1_valid = '1' and take0_valid = '0' and not (false) else '0';
// READERS:      took1_v <= take1_now or took1_pend;
// READERS:      cview_valid <= cask_valid or cview_full;
// READERS:      cview <= cview_v;
// READERS:      cask_ready <= not cview_full;
// READERS:      if (cask_valid = '0' and cview_full = '0') or cview_ready = '1' then
// READERS:      if (take0_now or take1_now) = '1' then
// READERS-NEXT:   if push_now = '1' and count = 1 then tok0 := ins; else tok0 := mem((head + 1) mod 2); end if;
// READERS-NEXT:   c := count + p - 1;
// READERS-NEXT: else
// READERS-NEXT:   if push_now = '1' and count = 0 then tok0 := ins; else tok0 := mem((head + 0) mod 2); end if;
// READERS-NEXT:   c := count + p - 0;
// READERS-NEXT: end if;
// READERS-NEXT: cview_v <= tok0 & std_logic_vector(to_unsigned(c, 2));
// READERS-NOT:  cview_c

// A serial reader of 64 that waits for them all: the request with the first
// token, the other 63 owed one a cycle, the acknowledgment with the last.
// SERIAL:      outs0 : out std_logic_vector(31 downto 0);
// SERIAL:      can0 <= '1' when count >= 64 or (owed0 = '1' and count >= 1) else '0';
// SERIAL:      last0 <= '1' when owe0 = 1 else '0';
// SERIAL:      took0_v <= (dlv0 and owed0 and last0) or took0_pend;
// SERIAL:      if take0_now = '1' then owe0 <= 63;

// With no slot, the view of a channel fed from outside: the token stays on
// `ins` until a granted take passes it on in its own cycle (reader 1 only
// while reader 0 asks nothing), each reader's acknowledgment held until
// taken; the answer to an ask is the token under the bit that says it is
// there, held when not taken in the ask's cycle.
// NOSLOT:      entity z is
// NOSLOT:      cview : out std_logic_vector(8 downto 0);
// NOSLOT:      grant0 <= '1' when take0_valid = '1' else '0';
// NOSLOT:      now0 <= grant0 and ins_valid and outs0_ready and not pend0;
// NOSLOT:      outs0 <= ins;
// NOSLOT:      took0_valid <= now0 or pend0;
// NOSLOT:      grant1 <= '1' when take1_valid = '1' and take0_valid = '0' else '0';
// NOSLOT:      ins_ready <= now0 or now1;
// NOSLOT:      cview_c <= ins & ins_valid;
// NOSLOT:      cview <= cview_reg when cview_full = '1' else cview_c;
// NOSLOT:      cask_ready <= not cview_full;
// NOSLOT:      pend0 <= (now0 or pend0) and not took0_ready;

// What the unit cannot be is refused, each with its reason.
// BAD: view queue reader 0: '1x' is not a rate followed by nothing, 's' or 'sw'
// BAD: view queue bad: no reader that takes (a plain FIFO is a handshake.queue)
// BAD: view queue bad: reader 0 takes 3 tokens from 2 slots
// BAD: view queue bad: peek 1 with no view
// BAD: view queue reader 0: '2w' is not a rate followed by nothing, 's' or 'sw'
// BAD: view queue bad: no reader that takes (a plain FIFO is a handshake.queue)
// BAD: view queue bad: reader 0 takes 2, but a view with no slot passes one token a take
// BAD: view queue bad: reader 0 takes 1s, but a view with no slot passes one token a take
// BAD: view queue bad: reader 0 takes 1sw, but a view with no slot passes one token a take
// BAD: view queue bad: peek 2 with no slot (at most the token on ins)
// BAD: view queue bad: peek 1 with no view
// BAD: view queue bad: -1 slots
