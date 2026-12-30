// RUN: dynamatic-opt %s --lower-handshake-to-hw | FileCheck %s

// A select whose hw.parameters say ANTITOKENS = 0 takes its three inputs
// together (a join with a multiplexer on the data, no antitoken). The
// parameter reaches the RTL config in the unsigned encoding; a select without
// it carries none.
// CHECK-DAG: hw.module.extern @handshake_select_0({{.*}}hw.name = "handshake.select", hw.parameters = {ANTITOKEN_DEPTH = 1 : ui32, DATA_TYPE = !handshake.channel<i12>}}
// CHECK-DAG: hw.module.extern @handshake_select_1({{.*}}hw.name = "handshake.select", hw.parameters = {ANTITOKENS = 0 : ui32, ANTITOKEN_DEPTH = 1 : ui32, DATA_TYPE = !handshake.channel<i12>}}

handshake.func @seljoin(%c: !handshake.channel<i1>, %a: !handshake.channel<i12>, %b: !handshake.channel<i12>, %d: !handshake.channel<i1>, %e: !handshake.channel<i12>, %f: !handshake.channel<i12>) -> (!handshake.channel<i12>, !handshake.channel<i12>)
    attributes {argNames = ["c", "a", "b", "d", "e", "f"], resNames = ["early", "together"]} {
  %early = select %c[%a, %b] : <i1>, <i12>
  %together = select %d[%e, %f] {hw.parameters = {ANTITOKENS = 0 : ui32}} : <i1>, <i12>
  end %early, %together : <i12>, <i12>
}
