// REQUIRES: ghdl
// RUN: rm -rf %t && mkdir %t
// RUN: cd %t && g="python3 %dynamatic_src_root/tools/unit-generators/vhdl/vhdl-unit-generator.py" && b="python3 %S/Inputs/view-queue-bench.py" && \
// RUN:   for c in "4 8 1,1,1,1 1" "2 8 1,1,1 1" "2 8 1,1 0" "1 8 1 1" "5 6 2,1,3 3" "6 5 3sw,2,1sw 2" "8 4 4sw 2"; do set -- $c; \
// RUN:   mkdir "q$1-$3-$4" && (cd "q$1-$3-$4" && $g -n dut -o dut.vhd -t view_queue -p num_slots=$1 bitwidth=$2 readers="'$3'" peek=$4 view=1 && \
// RUN:   $b $1 $2 $3 $4 20000 1 > tb.vhd && ghdl -a --std=08 dut.vhd tb.vhd && ghdl --elab-run --std=08 tb) || exit 1; done 2>&1 | FileCheck %s
// RUN: cd %t && mkdir lesion && cd lesion && python3 %dynamatic_src_root/tools/unit-generators/vhdl/vhdl-unit-generator.py -n dut -o dut.vhd -t view_queue -p num_slots=4 bitwidth=8 readers="'1,1,1,1'" peek=1 view=1 && \
// RUN:   sed -i -e "s/if push_now = '1' and count = 1 then tok0 := ins; else tok0 := mem((head + 1) mod 4); end if;/if push_now = '1' and count = 0 then tok0 := ins; else tok0 := mem((head + 0) mod 4); end if;/" dut.vhd && \
// RUN:   grep -c -e "if push_now = '1' and count = 0 then tok0 := ins; else tok0 := mem((head + 0) mod 4); end if;" dut.vhd | FileCheck %s --check-prefix=LESIONED && \
// RUN:   python3 %S/Inputs/view-queue-bench.py 4 8 1,1,1,1 1 20000 1 > tb.vhd && ghdl -a --std=08 dut.vhd tb.vhd && \
// RUN:   not ghdl --elab-run --std=08 tb 2>&1 | FileCheck %s --check-prefix=LESION

// The answer of a view queue (handshake.view_queue's cview) against a model
// of the queue that the bench keeps from the transfers it sees: every answer
// is the queue as the last clock edge left it, or, held, the answer it
// offered in the cycle before. A token pushed into the queue is in the
// answer from the cycle after its push transfers, the cycle the token lands:
// the answer comes from a register, and the register takes, at each edge,
// the head after that cycle's takes and the token a push writes into the
// slot the answer shows. Random inputs under the channel protocol, at the
// forms an elastic round has: rate-one readers (the PicoRV32 Cpu's decoded
// instruction queue's form, 4 slots and 4 readers), several rates with a
// peek of 3, a count alone, one slot, serial readers that wait for their
// whole rate, owing tokens the answer leaves out.

// CHECK: BENCH n=4 readers=1,1,1,1 peek=1: 20000 cycles, {{[0-9]+}} fresh answers the queue's, {{[1-9][0-9]*}} with a token that had just landed
// CHECK: BENCH n=2 readers=1,1,1 peek=1: 20000 cycles
// CHECK: BENCH n=2 readers=1,1 peek=0: 20000 cycles
// CHECK: BENCH n=1 readers=1 peek=1: 20000 cycles
// CHECK: BENCH n=5 readers=2,1,3 peek=3: 20000 cycles
// CHECK: BENCH n=6 readers=3sw,2,1sw peek=2: 20000 cycles
// CHECK: BENCH n=8 readers=4sw peek=2: 20000 cycles
// CHECK-NOT: not the queue's
// CHECK-NOT: failure

// The bench's own control: the same unit whose take selects the token of
// the wrong view (on a take, the head token of the view after none: the
// token taken) fails it.
// LESIONED: 2
// LESION: answer token 0 is not the queue's
// LESION: BENCH n=4 readers=1,1,1,1 peek=1: {{[0-9]+}} answers not the queue's
