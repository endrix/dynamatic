// REQUIRES: ghdl
// RUN: rm -rf %t && mkdir -p %t
// RUN: dynamatic-opt %s --lower-handshake-to-hw > %t/keywords.hw
// RUN: export-rtl %t/keywords.hw %t/vhdl %dynamatic_src_root/data/rtl-config-vhdl.json --dynamatic-path %dynamatic_src_root --hdl vhdl
// RUN: FileCheck %s --input-file=%t/vhdl/Buffer.vhd --check-prefix=TOP
// RUN: FileCheck %s --input-file=%t/vhdl/inner.vhd --check-prefix=INNER
// RUN: cd %t/vhdl && ghdl -i --std=08 *.vhd && ghdl -m --std=08 buffer_wrapper

// AN IR NAME THAT IS NO VHDL BASIC IDENTIFIER IS WRITTEN EXTENDED. The VHDL
// export writes the IR's names: a module's, its ports', its instances', and
// its signals', which join an instance's name and its module's port's. A
// name that is a reserved word in any case (a network named `Buffer`, a port
// named `In`, an instance named `begin`), or that a basic identifier cannot
// hold (`out.0`, two underscores in a row, one last) is written as an
// extended identifier (`\begin\`), and every other name as it is. GHDL
// refused it before.

// TOP-LABEL: entity \Buffer\ is
// TOP: \In\ : in std_logic_vector(7 downto 0);
// TOP: In_valid : in std_logic;
// TOP: \out.0\ : out std_logic_vector(7 downto 0);
// TOP: \out.0_valid\ : out std_logic;
// TOP: architecture behavioral of \Buffer\ is
// TOP: signal \loop__x\ : std_logic_vector(7 downto 0);
// TOP: \out.0\ <= \loop__x\;
// TOP: \loop\ : entity work.inner(behavioral)
// TOP-NEXT: port map(
// TOP-NEXT: \in\ => \In\,

// INNER-LABEL: entity inner is
// INNER: \begin\ : entity work.handshake_fork(arch) generic map(2, 8, 1)
// INNER: \end\ : entity work.addi(arch) generic map(8)
// INNER: rhs => \out_\,

module {
  handshake.func @Buffer(%In: !handshake.channel<i8>, %b: !handshake.channel<i8>, %start: !handshake.control<>, ...)
      -> (!handshake.channel<i8>, !handshake.channel<i8>, !handshake.control<>)
      attributes {argNames = ["In", "b", "start"], resNames = ["out.0", "out1", "end"]} {
    %x, %y = instance @inner(%In, %b) {handshake.name = "loop"} : (!handshake.channel<i8>, !handshake.channel<i8>) -> (!handshake.channel<i8>, !handshake.channel<i8>)
    end {handshake.bb = 0 : ui32} %x, %y, %start : <i8>, <i8>, <>
  }
  handshake.func @inner(%in: !handshake.channel<i8>, %out_: !handshake.channel<i8>)
      -> (!handshake.channel<i8>, !handshake.channel<i8>)
      attributes {argNames = ["in", "out_"], resNames = ["_x", "y"]} {
    %f:2 = fork [2] %in {handshake.name = "begin", handshake.bb = 0 : ui32} : <i8>
    %s = addi %f#0, %out_ {handshake.name = "end", handshake.bb = 0 : ui32} : <i8>
    end {handshake.bb = 0 : ui32} %s, %f#1 : <i8>, <i8>
  }
}
