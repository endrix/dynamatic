import math


def parse_readers(text):
    """The readers of a view queue from its READERS parameter
    (ViewQueueOp::getReadersEncoding): "none", or one reader after the other,
    separated by ',', each its rate followed by `s` when it takes serially and
    `w` when that serial take waits for the whole rate ("1,1", "64sw").
    Returns a list of (rate, serial, whole)."""
    text = str(text).strip()
    if text in ("", "none"):
        return []
    readers = []
    for k, entry in enumerate(text.split(",")):
        digits = entry.rstrip("sw")
        flags = entry[len(digits):]
        if not digits.isdigit() or int(digits) < 1 or flags not in ("", "s", "sw"):
            raise ValueError(f"view queue reader {k}: '{entry}' is not a rate "
                             "followed by nothing, 's' or 'sw'")
        readers.append((int(digits), "s" in flags, "w" in flags))
    return readers


def generate_view_queue(name, params):
    """handshake.view_queue -- the queue in front of an elastic round, the
    VHDL generator's unit (tools/unit-generators/vhdl/generators/handshake/
    view_queue.py, whose text says what it does and why) written in Verilog
    signal for signal and register for register: a FIFO of num_slots slots
    whose producer side is plain (`ins`) and whose consumer side is a
    round's (per reader a take port `take<i>`, its tokens on `outs<i>`, the
    acknowledgment `took<i>`, and the ask port `cask` answered on `cview`
    from a register), or with no slot the view of a channel fed from outside
    the network. Parameters: num_slots, bitwidth, readers, peek, view."""
    n = params["num_slots"]
    w = params["bitwidth"]
    readers = parse_readers(params.get("readers", "none"))
    peek = params.get("peek", 0)
    view = bool(params.get("view", 0))

    if n < 0:
        raise ValueError(f"view queue {name}: {n} slots")
    if w < 1:
        raise ValueError(f"view queue {name}: a token of {w} bits")
    if not readers:
        raise ValueError(f"view queue {name}: no reader that takes (a plain "
                         "FIFO is a handshake.queue)")
    if n == 0:
        for k, (rate, serial, whole) in enumerate(readers):
            if rate != 1 or serial or whole:
                raise ValueError(f"view queue {name}: reader {k} takes "
                                 f"{rate}{'s' if serial else ''}"
                                 f"{'w' if whole else ''}, but a view with "
                                 "no slot passes one token a take")
        if peek and not view:
            raise ValueError(f"view queue {name}: peek {peek} with no view")
        if peek > 1:
            raise ValueError(f"view queue {name}: peek {peek} with no slot "
                             "(at most the token on ins)")
        return _view(name, w, len(readers), peek, view)
    for k, (rate, serial, whole) in enumerate(readers):
        if rate > n:
            raise ValueError(f"view queue {name}: reader {k} takes {rate} "
                             f"tokens from {n} slots")
        if whole and not serial:
            raise ValueError(f"view queue {name}: reader {k} waits for the "
                             "whole rate but does not take serially")
    if peek and not view:
        raise ValueError(f"view queue {name}: peek {peek} with no view")
    if peek > n:
        raise ValueError(f"view queue {name}: peek {peek} past {n} slots")
    rates = tuple(r for (r, _, _) in readers)
    serial = tuple(s for (_, s, _) in readers)
    whole = tuple(x for (_, _, x) in readers)
    return _vq(name, n, w, rates, peek, serial, view, whole)


def _cw(n):
    return max(1, math.ceil(math.log2(n + 1)))


def _bits(n):
    """The bits of a natural range 0 to n."""
    return max(1, n.bit_length())


def _view(name, w, readers, peek, view):
    """A view queue with no slot (the VHDL generator's _view)."""
    vw = 1 + (w if peek else 0)
    ports = ["input  clk", "input  rst", f"input  [{w - 1}:0] ins",
             "input  ins_valid", "output ins_ready"]
    for i in range(readers):
        ports += [f"input  take{i}_valid", f"output take{i}_ready",
                  f"output took{i}_valid", f"input  took{i}_ready",
                  f"output [{w - 1}:0] outs{i}", f"output outs{i}_valid",
                  f"input  outs{i}_ready"]
    if view:
        ports += ["input  cask_valid", "output cask_ready",
                  f"output [{vw - 1}:0] cview", "output cview_valid",
                  "input  cview_ready"]
    port_list = ",\n  ".join(ports)
    s = f"\n// Module of view_queue (no slot)\nmodule {name}(\n  {port_list}\n);\n"
    for i in range(readers):
        s += f"  wire grant{i}, now{i};\n  reg pend{i};\n"
    if view:
        s += f"  wire [{vw - 1}:0] cview_c;\n  reg [{vw - 1}:0] cview_reg;\n"
        s += "  reg cview_full;\n"
    for i in range(readers):
        hi = "".join(f" & ~take{j}_valid" for j in range(i))
        s += f"  assign grant{i} = take{i}_valid{hi};\n"
        s += f"  assign now{i} = grant{i} & ins_valid & outs{i}_ready & ~pend{i};\n"
        s += f"  assign outs{i} = ins;\n"
        s += f"  assign outs{i}_valid = grant{i} & ins_valid & ~pend{i};\n"
        s += f"  assign take{i}_ready = now{i};\n"
        s += f"  assign took{i}_valid = now{i} | pend{i};\n"
    s += "  assign ins_ready = " + " | ".join(f"now{i}" for i in range(readers)) + ";\n"
    if view:
        # the count (0 or 1) in the low bit, the token above it
        s += "  assign cview_c = {ins, ins_valid};\n" if peek else \
            "  assign cview_c = ins_valid;\n"
        s += "  assign cview_valid = cask_valid | cview_full;\n"
        s += "  assign cview = cview_full ? cview_reg : cview_c;\n"
        s += "  assign cask_ready = ~cview_full;\n"
    s += "  always @(posedge clk) begin\n    if (rst) begin\n"
    s += "".join(f"      pend{i} <= 1'b0;\n" for i in range(readers))
    if view:
        s += "      cview_full <= 1'b0;\n"
        s += f"      cview_reg <= {vw}'d0;\n"
    s += "    end else begin\n"
    s += "".join(f"      pend{i} <= (now{i} | pend{i}) & ~took{i}_ready;\n"
                 for i in range(readers))
    if view:
        s += "      if (cview_full) begin\n"
        s += "        if (cview_ready) cview_full <= 1'b0;\n"
        s += "      end else if (cask_valid & ~cview_ready) begin\n"
        s += "        cview_full <= 1'b1;\n"
        s += "        cview_reg <= cview_c;\n"
        s += "      end\n"
    s += "    end\n  end\nendmodule\n"
    return s


def _vq(name, n, w, rates, peek, serial, view, whole):
    """The VHDL generator's _vq: a plain producer side and a round's
    consumer side; its answer register is _view_register's."""
    cw = _cw(n)
    k = len(rates)
    maxr = max(rates)
    hw = _bits(max(n - 1, 1))      # head, tail: natural range 0 to max(n-1, 1)
    nw = _bits(n)                  # count: natural range 0 to n
    tw = _bits(maxr)               # taken: natural range 0 to maxr
    ports = ["input  clk", "input  rst", f"input  [{w - 1}:0] ins",
             "input  ins_valid", "output ins_ready"]
    for i, r in enumerate(rates):
        ow = w if serial[i] else r * w
        ports += [f"input  take{i}_valid", f"output take{i}_ready",
                  f"output took{i}_valid", f"input  took{i}_ready",
                  f"output [{ow - 1}:0] outs{i}", f"output outs{i}_valid",
                  f"input  outs{i}_ready"]
    vw = cw + peek * w
    if view:
        ports += ["input  cask_valid", "output cask_ready",
                  f"output [{vw - 1}:0] cview", "output cview_valid",
                  "input  cview_ready"]
    port_list = ",\n  ".join(ports)
    s = f"\n// Module of view_queue\nmodule {name}(\n  {port_list}\n);\n"
    s += f"  reg [{w - 1}:0] mem [0:{n - 1}];\n"
    s += f"  reg [{hw - 1}:0] head, tail;\n"
    s += f"  reg [{nw - 1}:0] count;\n"
    s += "  wire ins_ready_i, push_now;\n"
    s += f"  wire [{tw - 1}:0] taken;\n"
    for i, r in enumerate(rates):
        s += (f"  wire grant{i}, can{i}, take{i}_now, took{i}_v, dlv{i}, "
              f"owed{i}, last{i};\n  reg took{i}_pend;\n")
        if serial[i]:
            s += f"  reg [{_bits(r) - 1}:0] owe{i};\n"
    if view:
        s += f"  reg [{vw - 1}:0] cview_v;\n  reg cview_full;\n"
    s += f"  assign ins_ready_i = (count < {n});\n"
    s += "  assign ins_ready = ins_ready_i;\n"
    s += "  assign push_now = ins_valid & ins_ready_i;\n"
    busy = " | ".join(f"(owe{j} != 0)" for j in range(k) if serial[j]) or "1'b0"
    for i, r in enumerate(rates):
        higher = "".join(f" & ~take{j}_valid" for j in range(i))
        s += f"  assign grant{i} = take{i}_valid{higher} & ~({busy});\n"
        if serial[i]:
            s += f"  assign owed{i} = (owe{i} != 0);\n"
            if whole[i]:
                s += f"  assign can{i} = (count >= {r}) | (owed{i} & (count >= 1));\n"
            else:
                s += f"  assign can{i} = (count >= 1);\n"
            s += f"  assign outs{i}_valid = (grant{i} | owed{i}) & can{i} & ~took{i}_pend;\n"
            s += f"  assign dlv{i} = (grant{i} | owed{i}) & can{i} & outs{i}_ready & ~took{i}_pend;\n"
            s += f"  assign take{i}_ready = grant{i} & can{i} & outs{i}_ready & ~took{i}_pend;\n"
            s += f"  assign take{i}_now = grant{i} & can{i} & outs{i}_ready & ~took{i}_pend;\n"
            s += f"  assign last{i} = " + ("1'b1" if r == 1 else f"(owe{i} == 1)") + ";\n"
            s += (f"  assign took{i}_v = (dlv{i} & owed{i} & last{i}) | took{i}_pend;\n"
                  if r > 1 else f"  assign took{i}_v = take{i}_now | took{i}_pend;\n")
            s += f"  assign outs{i} = mem[head];\n"
        else:
            s += f"  assign owed{i} = 1'b0;\n  assign last{i} = 1'b1;\n"
            s += f"  assign can{i} = (count >= {r});\n"
            s += f"  assign outs{i}_valid = grant{i} & can{i} & ~took{i}_pend;\n"
            s += f"  assign take{i}_ready = grant{i} & can{i} & outs{i}_ready & ~took{i}_pend;\n"
            s += f"  assign take{i}_now = grant{i} & can{i} & outs{i}_ready & ~took{i}_pend;\n"
            s += f"  assign dlv{i} = take{i}_now;\n"
            s += f"  assign took{i}_v = take{i}_now | took{i}_pend;\n"
            parts = [f"mem[(head + {t}) % {n}]" for t in reversed(range(r))]
            s += f"  assign outs{i} = {{" + ", ".join(parts) + "};\n"
        s += f"  assign took{i}_valid = took{i}_v;\n"
    terms = "".join(f"dlv{i} ? {tw}'d{1 if serial[i] else r} : "
                    for i, r in enumerate(rates))
    s += f"  assign taken = {terms}{tw}'d0;\n"
    if view:
        s += _view_register(n, w, rates, peek, serial, cw)
    s += "  always @(posedge clk) begin\n    if (rst) begin\n"
    s += f"      head <= {hw}'d0;\n      tail <= {hw}'d0;\n      count <= {nw}'d0;\n"
    for i, r in enumerate(rates):
        if serial[i]:
            s += f"      owe{i} <= 0;\n"
    for i in range(k):
        s += f"      took{i}_pend <= 1'b0;\n"
    s += "    end else begin\n"
    for i, r in enumerate(rates):
        if serial[i]:
            s += (f"      if (take{i}_now) owe{i} <= {r - 1};\n"
                  f"      else if (dlv{i} & owed{i}) owe{i} <= owe{i} - 1'b1;\n")
    for i in range(k):
        s += f"      took{i}_pend <= took{i}_v & ~took{i}_ready;\n"
    s += "      if (push_now) begin\n"
    s += "        mem[tail] <= ins;\n"
    s += f"        tail <= (tail + 1) % {n};\n"
    s += "      end\n"
    s += f"      head <= (head + taken) % {n};\n"
    s += "      count <= count + push_now - taken;\n"
    s += "    end\n  end\nendmodule\n"
    return s


def _view_register(n, w, rates, peek, serial, cw):
    """The ask's answer from a register, cview_v (the VHDL generator's
    _view_register): at an edge where no ask stays unanswered it takes the
    view of the state the edge leaves, one view for each advance the edge
    can make, the take selecting; an answer not taken in its ask's cycle is
    the register itself, kept until taken."""
    owes = " + ".join(f"owe{i}" for i in range(len(rates)) if serial[i])
    by_rate = {}
    for i, r in enumerate(rates):
        by_rate.setdefault(r, []).append(i)

    def view_at(adv):
        s = ""
        for t in range(peek):
            j = str(adv + t) if isinstance(adv, int) else \
                (f"({adv} + {t})" if t else f"({adv})")
            s += (f"        if (push_now && count == {j}) tok{t} = ins; "
                  f"else tok{t} = mem[(head + {j}) % {n}];\n")
        return s + (f"        c = count + p - {adv};\n" if isinstance(adv, int)
                    else f"        c = count + p - ({adv});\n")

    arms = ""
    for q, (r, readers) in enumerate(sorted(by_rate.items())):
        cond = " | ".join(f"take{i}_now" for i in readers)
        arms += f"        {'if' if q == 0 else 'end else if'} ({cond}) begin\n" + \
            view_at(r).replace("\n        ", "\n          ").replace("        ", "          ", 1)
    arms += "        end else begin\n" + \
        view_at(owes or 0).replace("\n        ", "\n          ").replace("        ", "          ", 1) + \
        "        end\n"
    decl = "  reg p;\n  integer c;\n"
    decl += "".join(f"  reg [{w - 1}:0] tok{t};\n" for t in range(peek))
    view = ", ".join([f"tok{t}" for t in reversed(range(peek))] + [f"c[{cw - 1}:0]"])
    reset = ", ".join([f"mem[{t % n}]" for t in reversed(range(peek))] + [f"{cw}'d0"])
    return f"""
  assign cview_valid = cask_valid | cview_full;
  assign cview = cview_v;
  assign cask_ready = ~cview_full;
{decl}  always @(posedge clk) begin
    if (rst) begin
      cview_full <= 1'b0;
      cview_v <= {{{reset}}};
    end else begin
      if (cview_full) begin
        if (cview_ready)
          cview_full <= 1'b0;
      end else if (cask_valid & ~cview_ready) begin
        cview_full <= 1'b1;
      end
      if ((~cask_valid & ~cview_full) | cview_ready) begin
        p = push_now;
        // a view for each advance the edge can make; the take selects
{arms}        cview_v <= {{{view}}};
      end
    end
  end
"""
