// Cbc stopped by its time limit writes values even when it has found no
// integer solution: those of the relaxation, which are no placement. The
// `cbc` here is a stand-in that says so, and notes the file it is given.
//
// REQUIRES: cbc
// RUN: rm -rf %t && mkdir -p %t/bin
// RUN: echo '#!/bin/sh' > %t/bin/cbc
// RUN: echo 'echo $1 >> models; for last; do :; done; echo "Stopped on time (no integer solution - continuous used) - objective value -0.5" > $last' >> %t/bin/cbc
// RUN: chmod +x %t/bin/cbc
// RUN: echo 'srcBlock,dstBlock,numTransitions,is_backedge' > %t/archs.csv
// RUN: echo '{}' > %t/empty.json
// RUN: cd %t
// RUN: not env PATH=%t/bin dynamatic-opt %s --handshake-place-buffers="algorithm=fpga20 solver=cbc frequencies=archs.csv timing-models=empty.json spec-timing-models=empty.json" 2>&1 | FileCheck %s
//
// Two processes in one directory do not share their files.
// RUN: not env PATH=%t/bin dynamatic-opt %s --handshake-place-buffers="algorithm=fpga20 solver=cbc frequencies=archs.csv timing-models=empty.json spec-timing-models=empty.json" 2>&1
// RUN: sort -u models | count 2

// CHECK: The model has an unknown state!
handshake.func @f(%a: !handshake.channel<i32>, %start: !handshake.control<>) -> (!handshake.channel<i32>, !handshake.control<>) attributes {argNames = ["a", "start"], resNames = ["out", "end"]} {
  %b = br %a {handshake.bb = 0 : ui32} : <i32>
  end {handshake.bb = 0 : ui32} %b, %start : <i32>, <>
}
