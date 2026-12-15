def generate_queue(name, params):
    """handshake.queue: an elastic FIFO that publishes how full it is, the
    VHDL generator's unit (tools/unit-generators/vhdl/.../queue.py and the
    generic data/vhdl/handshake/generic/handshake_queue.vhd), register for
    register. `outs_size` (SIZE_WIDTH bits, none when 0) says how many tokens
    are queued, `ins_space` (SPACE_WIDTH bits, none when 0) how many more it
    can take, both off a count register. ins_ready is `not full` and
    outs_valid `not empty`, both registered. initial_tokens: what the queue
    holds at reset, first out first, each token's bits joined by commas
    ("none", or nothing, for none): the reset writes them into the first
    slots and starts the count at their number and the tail past them."""
    n = params["num_slots"]
    bitwidth = params["bitwidth"]
    size_width = params.get("size_width", 0)
    space_width = params.get("space_width", 0)
    initial = _initial_tokens(name, params.get("initial_tokens", ""), n,
                              bitwidth)
    if n < 1:
        raise ValueError(f"queue {name}: {n} slots")
    pw = max(1, (n - 1).bit_length())   # head and tail: 0 .. n-1
    cw = max(1, n.bit_length())         # count: 0 .. n

    ports = ["input  clk", "input  rst"]
    if bitwidth > 0:
        ports.append(f"input  [{bitwidth - 1}:0] ins")
    ports += ["input  ins_valid", "output ins_ready"]
    if space_width > 0:
        ports.append(f"output [{space_width - 1}:0] ins_space")
    if bitwidth > 0:
        ports.append(f"output [{bitwidth - 1}:0] outs")
    ports += ["output outs_valid", "input  outs_ready"]
    if size_width > 0:
        ports.append(f"output [{size_width - 1}:0] outs_size")
    port_list = ",\n  ".join(ports)

    def nxt(r):
        return f"({r} == {pw}'d{n - 1}) ? {pw}'d0 : {r} + {pw}'d1" if n > 1 \
            else f"{pw}'d0"

    s = f"""
// Module of queue, an elastic FIFO publishing its occupancy
module {name}(
  {port_list}
);
  reg  [{pw - 1}:0] Tail, Head;
  // counts 0 to {n} inclusive, so empty and full are distinguishable
  reg  [{cw - 1}:0] Count;
  wire Empty, Full, ReadEn, WriteEn;
  assign Empty = (Count == {cw}'d0);
  assign Full  = (Count == {cw}'d{n});
  // accept a token whenever there is room (registered: the ready ends here)
  assign ins_ready  = ~Full;
  assign outs_valid = ~Empty;
  assign ReadEn  = outs_ready & ~Empty;
  assign WriteEn = ins_valid & ~Full;

  // one register, up on a write and down on a read; both leave it alone
  always @(posedge clk) begin
    if (rst)
      Count <= {cw}'d{len(initial)};
    else if (WriteEn & ~ReadEn)
      Count <= Count + {cw}'d1;
    else if (ReadEn & ~WriteEn)
      Count <= Count - {cw}'d1;
  end
  always @(posedge clk) begin
    if (rst)
      Tail <= {pw}'d{len(initial) % n};
    else if (WriteEn)
      Tail <= {nxt("Tail")};
  end
  always @(posedge clk) begin
    if (rst)
      Head <= {pw}'d0;
    else if (ReadEn)
      Head <= {nxt("Head")};
  end
"""
    if bitwidth > 0 and initial:
        # The tokens held at reset: a register a slot, the reset writing the
        # first ones, a push the slot at the tail -- the circuit GHDL makes of the VHDL unit (a memory some words
        # of which the reset writes is no memory; as one, yosys gives it a
        # write port a word and maps those to logic past the slots' own
        # flip-flops).
        s += "".join(f"  reg [{bitwidth - 1}:0] slot_{i};\n" for i in range(n))
        s += "  always @(posedge clk) begin\n    if (rst) begin\n"
        s += "".join(f"      slot_{i} <= {bitwidth}'b{bits};\n"
                     for i, bits in enumerate(initial))
        s += "    end else if (WriteEn) begin\n"
        s += "".join(f"      if (Tail == {pw}'d{i}) slot_{i} <= ins;\n"
                     for i in range(n))
        s += "    end\n  end\n"
        # the head's read a binary mux on its bits, the high bit first, as
        # GHDL reads the VHDL signal at an index
        s += f"  assign outs = {_read_tree(n, pw - 1, 0, bitwidth)};\n"
    elif bitwidth > 0:
        s += f"""
  reg [{bitwidth - 1}:0] Memory [0:{n - 1}];
  // write to the tail slot
  always @(posedge clk) begin
    if (WriteEn)
      Memory[Tail] <= ins;
  end
  assign outs = Memory[Head];
"""
    if size_width > 0:
        s += "  assign outs_size = Count;\n"
    if space_width > 0:
        s += f"  assign ins_space = {n} - Count;\n"
    s += "endmodule\n"
    return s


def _read_tree(n, bit, base, width):
    """slot_<Head> among slot_<base> ... over Head's bits [bit:0], Head[bit]
    choosing between the halves; a slot past the last is undefined, as
    GHDL's read of the VHDL signal past its range is (Head never points
    there)."""
    if base >= n:
        return f"{{{width}{{1'bx}}}}"
    if bit < 0:
        return f"slot_{base}"
    half = 1 << bit
    lo = _read_tree(n, bit - 1, base, width)
    hi = _read_tree(n, bit - 1, base + half, width)
    return f"(Head[{bit}] ? {hi} : {lo})"


def _initial_tokens(name, text, num_slots, bitwidth):
    """The tokens a queue holds at reset, as bit strings of `bitwidth` bits,
    from the comma-separated bit strings HandshakeToHW hands over. Refuses
    what the RTL could not hold: more tokens than slots, a token on a
    dataless channel, a token of another width or not in binary."""
    text = str(text).strip()
    if not text or text == "none":
        return []
    tokens = [t.strip() for t in text.split(",")]
    if len(tokens) > num_slots:
        raise ValueError(
            f"queue {name}: {len(tokens)} initial tokens but {num_slots} slots")
    if bitwidth == 0:
        raise ValueError(
            f"queue {name}: initial tokens on a dataless channel")
    for t in tokens:
        if len(t) != bitwidth or any(ch not in "01" for ch in t):
            raise ValueError(
                f"queue {name}: initial token '{t}' is not {bitwidth} bits")
    return tokens
