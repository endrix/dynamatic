def generate_ram(name, params):
    """handshake.ram, the flop model: the VHDL generator's _generate_ram
    (tools/unit-generators/vhdl/generators/handshake/ram.py) in Verilog. A
    registered read (loadData takes the word at loadAddr at the edge where
    loadEn is 1, and holds it otherwise) and a write at storeAddr where
    storeEn is 1. The declared content (`values`, two's complement at the
    data width, zeros past the given ones) is the memory's initial value,
    and with reset_content 1 the reset loads it too (a cell library has no
    bitstream to load it; see the VHDL generator's _gen_write_body).
    The SRAM synthesis views (sram/) are the VHDL route's only."""
    data_width = params["data_width"]
    addr_width = params["addr_width"]
    size = int(params["size"])
    values = list(params.get("values", []))
    reset_content = bool(params.get("reset_content", 0))
    words = [_twos(v, data_width, a) for a, v in enumerate(values)]
    if words and len(words) < size:
        words += [0] * (size - len(words))
    ports = f"""
// Module of ram
module {name}(
  input  clk,
  input  rst,
  input  loadEn,
  input  [{addr_width - 1}:0] loadAddr,
  input  storeEn,
  input  [{addr_width - 1}:0] storeAddr,
  input  [{data_width - 1}:0] storeData,
  output reg [{data_width - 1}:0] loadData
);
"""
    if reset_content and words:
        # With the reset, the circuit GHDL makes of the VHDL unit's
        # `ram <= ram_init` (a memory every word of which the reset writes
        # is no memory; as one, yosys gives it a write port a word and maps
        # those to logic past the words' own flip-flops): the words side by
        # side in one register, word a at bits [a*W, (a+1)*W); its next
        # value the declared content under the reset, else under a store
        # each word the stored data where the address is its own, else
        # itself; the read a part-select at the address, which yosys maps to
        # a binary mux on the address bits as GHDL's read of the signal at an
        # index is (a word past the memory's size undefined, as GHDL's read
        # past the signal's range is). Chosen by synthesized hardware against
        # a register a word with a binary mux read: on the 36 lanes with such
        # RAMs (report-timing.sh, ASAP7, 1 ns) 622 cells and 134 flip-flops
        # fewer in all, the sum of the paths 41 ps shorter.
        total = data_width * size
        init = 0
        for a, v in enumerate(words):
            init |= v << (a * data_width)
        s = ports + f"  reg [{total - 1}:0] ram = {total}'h{init:x};\n"
        s += f"  wire [{total - 1}:0] stored;\n"
        s += "".join(f"  wire [{data_width - 1}:0] word_{a} = ram[{(a + 1) * data_width - 1}:{a * data_width}];\n"
                     for a in range(size))
        s += "".join(f"  assign stored[{(a + 1) * data_width - 1}:{a * data_width}] = "
                     f"(storeAddr == {a}) ? storeData : word_{a};\n"
                     for a in range(size))
        s += f"""  always @(posedge clk) begin
    if (rst)
      ram <= {total}'h{init:x};
    else if (storeEn)
      ram <= stored;
  end
"""
        s += "  always @(posedge clk) begin\n    if (loadEn)\n"
        s += f"      loadData <= ram[loadAddr * {data_width} +: {data_width}];\n"
        s += "  end\nendmodule\n"
        return s
    s = ports + f"  reg [{data_width - 1}:0] ram [0:{size - 1}];\n"
    if words:
        s += "  initial begin\n"
        s += "".join(f"    ram[{a}] = {data_width}'h{v:x};\n"
                     for a, v in enumerate(words))
        s += "  end\n"
    s += """  always @(posedge clk) begin
    if (loadEn)
      loadData <= ram[loadAddr];
  end
  always @(posedge clk) begin
    if (storeEn)
      ram[storeAddr] <= storeData;
  end
endmodule
"""
    return s


def _twos(n, bitwidth, addr):
    n = int(n)
    if n < 0:
        n = (1 << bitwidth) + n
    if n >= (1 << bitwidth) or n < 0:
        raise ValueError(f"the value {n} at address {addr} does not fit in "
                         f"{bitwidth} bits")
    return n
