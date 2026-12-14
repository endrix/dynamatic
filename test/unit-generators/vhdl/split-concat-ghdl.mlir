// REQUIRES: ghdl
// RUN: rm -rf %t && mkdir -p %t
// RUN: python3 %dynamatic_src_root/tools/unit-generators/vhdl/vhdl-unit-generator.py -n sp -o %t/sp.vhd -t split -p input_width=8 "offsets=[0,3,5,2]" "widths=[3,2,3,4]"
// RUN: python3 %dynamatic_src_root/tools/unit-generators/vhdl/vhdl-unit-generator.py -n cc -o %t/cc.vhd -t concat -p "widths=[3,2,3]"
// RUN: cd %t && ghdl -a --std=08 sp.vhd cc.vhd %S/Inputs/split-concat-tb.vhd && ghdl --elab-run --std=08 tb 2>&1 | FileCheck %s
// RUN: G=%dynamatic_src_root/tools/unit-generators/vhdl/vhdl-unit-generator.py; for p in \
// RUN:   "-t split -p input_width=8 offsets=[6] widths=[3]" \
// RUN:   "-t split -p input_width=8 offsets=[0,1] widths=[3]" \
// RUN:   "-t split -p input_width=8 offsets=[] widths=[]" \
// RUN:   "-t concat -p widths=[]" \
// RUN:   "-t concat -p widths=[3,0]"; do \
// RUN:   ! python3 $G -n bad -o %t/bad.vhd $p 2>&1 || exit 1; \
// RUN:   done | FileCheck %s --check-prefix=BAD

// handshake.split and handshake.concat simulated in VHDL under a random
// environment (Inputs/split-concat-tb.vhd): a split of an 8-bit token into
// four windows, one overlapping two others, and a concat of three channels,
// 4,000 cycles of producers that raise valid at random and hold it and
// consumers with random readies. Every output keeps its valid and its data
// until its transfer and carries its token's window (the split) or its
// inputs' bits side by side (the concat); the split takes a token only once
// its every output has.

// CHECK: split: {{[0-9]+}} tokens, concat: {{[0-9]+}} tokens, 4000 cycles as expected
// CHECK-NOT: failure

// BAD: output 0 is bits [6, 9) of a token of 8 bits
// BAD: 2 offsets and 1 widths
// BAD: 0 offsets and 0 widths
// BAD: concat bad: no input
// BAD: input 1 of 0 bits
