import sys


def generate_ram(name, params):
    """handshake.ram, the flop model: the VHDL generator's _generate_ram
    (tools/unit-generators/vhdl/generators/handshake/ram.py) in Verilog. A
    registered read (loadData takes the word at loadAddr at the edge where
    loadEn is 1, and holds it otherwise) and a write at storeAddr where
    storeEn is 1. The declared content (`values`, two's complement at the
    data width, zeros past the given ones) is the memory's initial value,
    and with reset_content 1 the reset loads it too (a cell library has no
    bitstream to load it; see the VHDL generator's _gen_write_body).
    A memory of at least `sram_threshold` words with no initial content
    also gets a synthesis view under sram/, the same module wrapping an SRAM
    macro, as in the VHDL route (its generator's generate_ram says which
    macro, how many ports, and when the view keeps the written bits)."""
    data_width = params["data_width"]
    addr_width = params["addr_width"]
    size = int(params["size"])
    values = list(params.get("values", []))
    reset_content = bool(params.get("reset_content", 0))
    code = _generate_ram(name, data_width, addr_width, size, values,
                         reset_content)
    sram_threshold = params.get("sram_threshold", 0)
    sram_interface = params.get("sram_interface", "fakeram")
    sram_ports = int(params.get("sram_ports") or 2)
    if sram_ports not in (1, 2):
        raise ValueError(f"sram_ports {sram_ports} is not 1 or 2")
    sram_name = params.get("sram_name") or (
        "fakeram7_{size}x{width}" if sram_ports == 1 else "fakeram7_dp_{size}x{width}")
    sram_macros = params.get("sram_macros", [])
    stored_before_load = params.get("stored_before_load", 0)
    if stored_before_load not in (0, 1):
        raise ValueError(f"stored_before_load {stored_before_load!r} is not 0 or 1")
    if not _is_sram(size, values, sram_threshold):
        return code
    if sram_interface not in ("fakeram", "openram"):
        raise ValueError(f"sram_interface {sram_interface!r} is not fakeram or openram")
    if sram_interface == "fakeram":
        macro = (sram_name.format(size=size, width=data_width, addr=addr_width), size, data_width)
        gen = _generate_ram_sram if sram_ports == 1 else _generate_ram_sram_dp
        view = gen(name, data_width, addr_width, size, macro)
    elif (macro := _pick_macro(sram_macros, size, data_width)) is not None:
        view = _generate_ram_openram(name, data_width, addr_width, size, macro)
    else:
        tiling = _pick_tiling(sram_macros, size, data_width)
        if tiling is None:
            sys.stderr.write(f"{name}: no macro in sram_macros holds {size} x {data_width} "
                             "and none tiles it; the memory stays flops\n")
            return code
        view = _generate_ram_openram_tiled(name, data_width, addr_width, size, *tiling)
    if not stored_before_load:
        view = _with_written_bits(view, size, data_width)
    return code, {f"sram/{name}.v": view}


def _generate_ram(name, data_width, addr_width, size, values, reset_content):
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


# The SRAM synthesis views: the VHDL generator's (tools/unit-generators/vhdl/
# generators/handshake/ram.py), each the same module as the flop model, its
# body the macro; see the VHDL functions of the same names for why each is
# what it is.

def _is_sram(size, values, threshold):
    """At least `threshold` words (0: never) and no initial content."""
    return int(threshold) > 0 and int(size) >= int(threshold) \
        and all(float(v) == 0 for v in values)


def _pick_macro(macros, size, width):
    fits = [tuple(m) for m in macros if int(m[1]) >= int(size) and int(m[2]) >= int(width)]
    if not fits:
        return None
    return min(fits, key=lambda m: (int(m[1]), int(m[2])))


def _pick_tiling(macros, size, width):
    best = None
    for m in macros:
        words, mwidth = int(m[1]), int(m[2])
        if words < 1 or mwidth < 1 or words & (words - 1):
            continue
        rows, cols = -(-int(size) // words), -(-int(width) // mwidth)
        area = float(m[3]) if len(m) > 3 else words * mwidth
        key = (rows * cols * area, rows * cols, words, mwidth)
        if best is None or key < best[0]:
            best = (key, (tuple(m[:3]), rows, cols))
    return None if best is None else best[1]


def _view_ports(name, data_width, addr_width):
    return f"""module {name}(
  input  clk,
  input  rst,
  // from circuit (mem_controller / LSQ)
  input  loadEn,
  input  [{addr_width - 1}:0] loadAddr,
  input  storeEn,
  input  [{addr_width - 1}:0] storeAddr,
  input  [{data_width - 1}:0] storeData,
  // to circuit (mem_controller / LSQ)
  output [{data_width - 1}:0] loadData
);
"""


def _generate_ram_sram(name, data_width, addr_width, size, macro):
    """The view on a 1RW macro (FakeRAM2.0's ports): one port, the store's
    address when it stores, the load's otherwise; a load and a store in one
    cycle cannot both be served."""
    macro = macro[0]
    return f"""
// Synthesis view of {name}: the same module as ../{name}.v, its body the
// 1RW SRAM macro {macro} ({size} x {data_width}). A load and a store in
// one cycle cannot both be served: the store takes the port.
{_view_ports(name, data_width, addr_width)}  wire [{addr_width - 1}:0] addr;
  wire ce;
  // one port: the store's address when it stores, the load's otherwise
  assign addr = storeEn ? storeAddr : loadAddr;
  assign ce   = loadEn | storeEn;

  {macro} macro (
    .rd_out  (loadData),
    .addr_in (addr),
    .we_in   (storeEn),
    .wd_in   (storeData),
    .clk     (clk),
    .ce_in   (ce)
  );
endmodule
"""


def _generate_ram_sram_dp(name, data_width, addr_width, size, macro):
    """The view on a FakeRAM2.0 dual-port RAM: the store on port a, the load
    on port b, both clocked by the design's clock."""
    macro = macro[0]
    return f"""
// Synthesis view of {name}: the same module as ../{name}.v, its body the
// dual-port SRAM macro {macro} ({size} x {data_width}): the store on port
// a, the load on port b.
{_view_ports(name, data_width, addr_width)}
  {macro} macro (
    .we_a   (storeEn),
    .addr_a (storeAddr),
    .din_a  (storeData),
    .dout_a (),
    .clk_a  (clk),
    .we_b   (1'b0),
    .addr_b (loadAddr),
    .din_b  ({{{data_width}{{1'b0}}}}),
    .dout_b (loadData),
    .clk_b  (clk)
  );
endmodule
"""


def _generate_ram_openram(name, data_width, addr_width, size, macro):
    """The view on an OpenRAM 1rw1r macro: the store on port 0 (read-write),
    the load on port 1 (read-only); chip select and write enable active
    low, every byte lane written; a deeper or wider macro padded."""
    mname, words, mwidth = macro[0], int(macro[1]), int(macro[2])
    maddr = max(1, (words - 1).bit_length())
    masks = -(-mwidth // 8)
    return f"""
// Synthesis view of {name}: the same module as ../{name}.v, its body the
// OpenRAM 1rw1r macro {mname} ({words} x {mwidth}, holding {size} x
// {data_width}): the store on port 0, the load on port 1.
{_view_ports(name, data_width, addr_width)}  wire csb0, web0, csb1;
  wire [{masks - 1}:0] wmask0;
  wire [{maddr - 1}:0] addr0, addr1;
  wire [{mwidth - 1}:0] din0, dout0;
  wire [{mwidth - 1}:0] dout1;
  // chip select and write enable are active low; every byte lane is written
  assign csb0   = ~storeEn;
  assign web0   = ~storeEn;
  assign wmask0 = {{{masks}{{1'b1}}}};
  assign csb1   = ~loadEn;
  // a macro deeper or wider than the memory: zeros above the memory's bits
  assign addr0  = {_resize("storeAddr", addr_width, maddr)};
  assign din0   = {_resize("storeData", data_width, mwidth)};
  assign addr1  = {_resize("loadAddr", addr_width, maddr)};
  assign loadData = dout1[{data_width - 1}:0];

  {mname} macro (
    .clk0   (clk),
    .csb0   (csb0),
    .web0   (web0),
    .wmask0 (wmask0),
    .addr0  (addr0),
    .din0   (din0),
    .dout0  (dout0),
    .clk1   (clk),
    .csb1   (csb1),
    .addr1  (addr1),
    .dout1  (dout1)
  );
endmodule
"""


def _resize(sig, width, to):
    """numeric_std's resize of an unsigned: zeros above, or the low bits."""
    if to == width:
        return sig
    if to < width:
        return f"{sig}[{to - 1}:0]"
    return f"{{{{{to - width}{{1'b0}}}}, {sig}}}"


def _generate_ram_openram_tiled(name, data_width, addr_width, size, macro, rows, cols):
    """`rows` x `cols` OpenRAM 1rw1r macros: the address's low k bits the
    macro's address, its top bits the row; the store and the load each
    select one row's chip select; the read data the AND-OR of each row's
    dout1 with the one-hot row the load selected, held until the next
    load."""
    mname, words, mwidth = macro[0], int(macro[1]), int(macro[2])
    k = (words - 1).bit_length()
    maddr = max(1, k)
    masks = -(-mwidth // 8)
    rowbits = addr_width - k
    total = cols * mwidth
    lines = []
    if rows == 1:
        sel = (f"  assign csb0[0] = ~storeEn;\n"
               f"  assign csb1[0] = ~loadEn;\n")
        addr = (f"  assign addr0 = {_resize('storeAddr', addr_width, maddr)};\n"
                f"  assign addr1 = {_resize('loadAddr', addr_width, maddr)};\n")
        select = f"  assign loadData = dout1_0[{data_width - 1}:0];\n"
        rd_decl = ""
    else:
        sel = (f"  assign st_row = storeAddr[{addr_width - 1}:{k}];\n"
               f"  assign ld_row = loadAddr[{addr_width - 1}:{k}];\n")
        sel += "".join(
            f"  assign csb0[{r}] = (storeEn && st_row == {r}) ? 1'b0 : 1'b1;\n"
            f"  assign csb1[{r}] = (loadEn && ld_row == {r}) ? 1'b0 : 1'b1;\n"
            for r in range(rows))
        addr = (f"  assign addr0 = storeAddr[{k - 1}:0];\n"
                f"  assign addr1 = loadAddr[{k - 1}:0];\n")
        terms = " | ".join(f"({{{total}{{rd_row[{r}]}}}} & dout1_{r})" for r in range(rows))
        select = f"""  // the row the load selected, one-hot, held until the next load
  always @(posedge clk) begin
    if (loadEn)
      rd_row <= ~csb1;
  end
  // loadData: the AND-OR of each row's read data with its select bit
  wire [{total - 1}:0] rd_acc = {terms};
  assign loadData = rd_acc[{data_width - 1}:0];
"""
        rd_decl = (f"  wire [{rowbits - 1}:0] st_row, ld_row;\n"
                   f"  reg  [{rows - 1}:0] rd_row;\n")
    macros = []
    for r in range(rows):
        for c in range(cols):
            lo, hi = c * mwidth, (c + 1) * mwidth - 1
            macros.append(f"""  {mname} macro_{r}_{c} (
    .clk0   (clk),
    .csb0   (csb0[{r}]),
    .web0   (web0),
    .wmask0 (wmask0),
    .addr0  (addr0),
    .din0   (din0[{hi}:{lo}]),
    .dout0  (dout0_{r}[{hi}:{lo}]),
    .clk1   (clk),
    .csb1   (csb1[{r}]),
    .addr1  (addr1),
    .dout1  (dout1_{r}[{hi}:{lo}])
  );
""")
    rowdata = "".join(f"  wire [{total - 1}:0] dout0_{r}, dout1_{r};\n" for r in range(rows))
    return f"""
// Synthesis view of {name}: the same module as ../{name}.v, its body
// {rows} x {cols} OpenRAM 1rw1r macros {mname} ({words} x {mwidth} each,
// {rows * words} x {total} in all, holding {size} x {data_width}): {rows} row(s) in
// depth, {cols} column(s) in width. Every macro takes the store on port 0
// and the load on port 1; a row's chip selects are its address's.
{_view_ports(name, data_width, addr_width)}  wire [{rows - 1}:0] csb0, csb1;
  wire web0;
  wire [{masks - 1}:0] wmask0;
  wire [{maddr - 1}:0] addr0, addr1;
  wire [{total - 1}:0] din0;
{rowdata}{rd_decl}  // chip select and write enable are active low; every byte lane is
  // written; only the row the address names is selected
  assign web0   = ~storeEn;
  assign wmask0 = {{{masks}{{1'b1}}}};
{sel}  // the address within a tile; the data padded with zeros to the columns
{addr}  assign din0 = {_resize('storeData', data_width, total)};
{select}
{"".join(macros)}endmodule
"""


def _with_written_bits(view, size, data_width):
    """A view that reads a word never stored since reset as zero: one bit a
    word beside the macro, cleared by the reset, set by a store to the
    word; a load registers its word's bit at the edge that samples its
    address, and loadData is the macro's word when the bit was set, zero
    when not."""
    head, sep, body = view.partition("\n);\n")
    # the view's own drives of loadData go to `raw`, masked below
    body = body.replace("loadData", "raw")
    decl = (f"  wire [{data_width - 1}:0] raw;\n"
            f"  reg  [{size - 1}:0] written;\n"
            "  reg  word_written;\n")
    logic = f"""  // a word never stored since reset reads as zero, its declared content
  always @(posedge clk) begin
    if (rst) begin
      written      <= {{{size}{{1'b0}}}};
      word_written <= 1'b0;
    end else begin
      if (loadEn)
        word_written <= written[loadAddr];
      if (storeEn)
        written[storeAddr] <= 1'b1;
    end
  end
  assign loadData = word_written ? raw : {{{data_width}{{1'b0}}}};
"""
    end = body.rindex("endmodule")
    return head + sep + decl + body[:end] + logic + body[end:]
