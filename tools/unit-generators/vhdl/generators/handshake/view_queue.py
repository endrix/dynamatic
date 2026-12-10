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
    """`handshake.view_queue` -- the queue in front of an elastic round.

    A FIFO of NUM_SLOTS slots of BITWIDTH bits whose every side is a channel.
    The producer side is plain: `ins`, accepted while there is room; a
    round's firings push elastically, each push waiting at `ins` under its
    handshake until there is a slot (nothing answers or reserves the room).
    The consumer side is a round's: one take port per reader (`take<i>`, a
    control) delivering that reader's rate of tokens, oldest first, on
    `outs<i>` (all of them in one transfer, or one a transfer when the reader
    takes serially), `took<i>` acknowledging each take once its tokens have
    left, and, where a decision needs one, an ask port `cask` answered on
    `cview` with the tokens no take has been promised and the first PEEK of
    them (the count in the low bits, then token 0, token 1, ...).

    Ported from the elastic round's prototype generator (vq_gen.py in
    streamblocks-mlir's test/EsaHardware/elastic-round, #539), whose text it
    writes for every form the op has: the same architecture, signal for
    signal, under the unit's own name. The prototype's forms the op does not
    have are not ported: a round on the producer side (reservations, their
    grants and the push acknowledgments: the round's pushes are elastic) and
    with it a plain consumer side (a queue plain on both sides is a plain
    FIFO); a room view (no round chooses by an output's room); the head
    offered as a plain channel beside a count view; and a count that
    subtracts this cycle's takes.

    With no slot (num_slots 0) it is the view of a channel fed from outside
    the network, which has no queue there: the token stays on `ins` until a
    take passes it on, in the cycle the take is granted, and the answer to an
    ask says whether a token is there in the ask's cycle (a count of 0 or 1,
    one bit, then the token itself when PEEK is 1), held in a register when
    it is not taken in that cycle. Its readers take one token a take, none
    serially, and it peeks at most at that token. That form is the round
    prototype's view_arch (units.py in elastic-hand-round), ported as the
    rest is.

    Parameters: num_slots, bitwidth, readers (parse_readers), peek, view
    (0/1, the ask port).
    """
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


def _view(name, w, readers, peek, view):
    """The prototype's view_arch: a view queue with no slot, for a port the
    network gives no queue (a port fed from outside). Every line of its
    architecture is the prototype's; the entity is the view queue's (the
    prototype took it from a placeholder of the same ports)."""
    vw = 1 + (w if peek else 0)
    ports = ["clk, rst : in std_logic",
             f"ins : in std_logic_vector({w - 1} downto 0)",
             "ins_valid : in std_logic", "ins_ready : out std_logic"]
    for i in range(readers):
        ports += [f"take{i}_valid : in std_logic", f"take{i}_ready : out std_logic",
                  f"took{i}_valid : out std_logic", f"took{i}_ready : in std_logic",
                  f"outs{i} : out std_logic_vector({w - 1} downto 0)",
                  f"outs{i}_valid : out std_logic", f"outs{i}_ready : in std_logic"]
    if view:
        ports += ["cask_valid : in std_logic", "cask_ready : out std_logic",
                  f"cview : out std_logic_vector({vw - 1} downto 0)",
                  "cview_valid : out std_logic", "cview_ready : in std_logic"]
    s = """library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
"""
    s += f"\nentity {name} is\n  port (\n    " + ";\n    ".join(ports) + "\n  );\nend entity;\n"
    s += f"\narchitecture arch of {name} is\n"
    for i in range(readers):
        s += f"  signal grant{i}, now{i}, pend{i} : std_logic;\n"
    if view:
        s += f"  signal cview_c, cview_reg : std_logic_vector({vw - 1} downto 0);\n"
        s += "  signal cview_full : std_logic;\n"
    s += "begin\n"
    for i in range(readers):
        hi = "".join(f" and take{j}_valid = '0'" for j in range(i))
        s += f"  grant{i} <= '1' when take{i}_valid = '1'{hi} else '0';\n"
        s += f"  now{i} <= grant{i} and ins_valid and outs{i}_ready and not pend{i};\n"
        s += f"  outs{i} <= ins;\n"
        s += f"  outs{i}_valid <= grant{i} and ins_valid and not pend{i};\n"
        s += f"  take{i}_ready <= now{i};\n"
        s += f"  took{i}_valid <= now{i} or pend{i};\n"
    s += "  ins_ready <= " + " or ".join(f"now{i}" for i in range(readers)) + ";\n"
    if view:
        # the count (0 or 1) in the low bit, the token above it
        s += "  cview_c <= ins & ins_valid;\n" if peek else "  cview_c(0) <= ins_valid;\n"
        s += "  cview_valid <= cask_valid or cview_full;\n"
        s += "  cview <= cview_reg when cview_full = '1' else cview_c;\n"
        s += "  cask_ready <= not cview_full;\n"
    s += "  process (clk) is\n  begin\n    if rising_edge(clk) then\n"
    s += "      if rst = '1' then\n"
    s += "".join(f"        pend{i} <= '0';\n" for i in range(readers))
    if view:
        s += "        cview_full <= '0';\n"
        s += "        cview_reg <= (others => '0');\n"
    s += "      else\n"
    s += "".join(f"        pend{i} <= (now{i} or pend{i}) and not took{i}_ready;\n"
                 for i in range(readers))
    if view:
        s += "        if cview_full = '1' then\n"
        s += "          if cview_ready = '1' then cview_full <= '0'; end if;\n"
        s += "        elsif cask_valid = '1' and cview_ready = '0' then\n"
        s += "          cview_full <= '1';\n"
        s += "          cview_reg <= cview_c;\n"
        s += "        end if;\n"
    s += "      end if;\n    end if;\n  end process;\nend architecture;\n"
    return s


def _tehb(ask, ans, comp, width):
    """The answer port of an ask: comp passes through when taken in the ask's
    cycle, else it is captured and held until taken."""
    return f"""
  {ans}_valid <= {ask}_valid or {ans}_full;
  {ans} <= {ans}_reg when {ans}_full = '1' else {comp};
  {ask}_ready <= not {ans}_full;
  process (clk) is
  begin
    if rising_edge(clk) then
      if rst = '1' then
        {ans}_full <= '0';
        {ans}_reg <= (others => '0');
      else
        if {ans}_full = '1' then
          if {ans}_ready = '1' then
            {ans}_full <= '0';
          end if;
        elsif {ask}_valid = '1' and {ans}_ready = '0' then
          {ans}_full <= '1';
          {ans}_reg <= {comp};
        end if;
      end if;
    end if;
  end process;
"""


def _vq(name, n, w, rates, peek, serial, view, whole):
    """The prototype's vq() for the op's form: a plain producer side and a
    round's consumer side. Every line it writes is the prototype's."""
    cw = _cw(n)
    maxr = max(rates)
    ports = ["clk, rst : in std_logic",
             f"ins : in std_logic_vector({w - 1} downto 0)",
             "ins_valid : in std_logic", "ins_ready : out std_logic"]
    for i, r in enumerate(rates):
        ow = w if serial[i] else r * w
        ports += [f"take{i}_valid : in std_logic", f"take{i}_ready : out std_logic",
                  f"took{i}_valid : out std_logic", f"took{i}_ready : in std_logic",
                  f"outs{i} : out std_logic_vector({ow - 1} downto 0)",
                  f"outs{i}_valid : out std_logic", f"outs{i}_ready : in std_logic"]
    vw = cw + peek * w
    if view:
        ports += ["cask_valid : in std_logic", "cask_ready : out std_logic",
                  f"cview : out std_logic_vector({vw - 1} downto 0)",
                  "cview_valid : out std_logic", "cview_ready : in std_logic"]
    s = """library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
"""
    s += f"\nentity {name} is\n  port (\n    " + ";\n    ".join(ports) + "\n  );\nend entity;\n"
    # head, tail and base index the memory; with one slot they are always 0
    # (mod 1), but GHDL's synthesis stops on an index of range 0 to 0, so
    # they get 0 to 1 then
    s += f"""
architecture arch of {name} is
  type mem_t is array (0 to {n - 1}) of std_logic_vector({w - 1} downto 0);
  signal mem : mem_t;
  signal head, tail : natural range 0 to {max(n - 1, 1)};
  signal count : natural range 0 to {n};
  signal ins_ready_i, push_now : std_logic;
  signal taken : natural range 0 to {maxr};
"""
    s += "".join(f"  signal grant{i}, can{i}, take{i}_now, took{i}_pend, took{i}_v, dlv{i}, owed{i}, last{i} : std_logic;\n" for i in range(len(rates)))
    s += "".join(f"  signal owe{i} : natural range 0 to {r};\n" for i, r in enumerate(rates) if serial[i])
    if view:
        s += f"  signal owed_all : natural range 0 to {max(rates) * len(rates)};\n"
        s += f"  signal avail_c : natural range 0 to {n};\n"
        s += f"  signal base : natural range 0 to {max(n - 1, 1)};\n"
        s += f"  signal cview_c, cview_reg : std_logic_vector({cw + peek * w - 1} downto 0);\n"
        s += "  signal cview_full : std_logic;\n"
    s += "begin\n"
    s += f"""  ins_ready_i <= '1' when count < {n} else '0';
  ins_ready <= ins_ready_i;
  push_now <= ins_valid and ins_ready_i;
"""
    k = len(rates)
    busy = " or ".join(f"owe{j} /= 0" for j in range(k) if serial[j]) or "false"
    for i, r in enumerate(rates):
        higher = " and ".join(f"take{j}_valid = '0'" for j in range(i))
        cond = f"take{i}_valid = '1'" + (f" and {higher}" if higher else "") + f" and not ({busy})"
        s += f"  grant{i} <= '1' when {cond} else '0';\n"
        if serial[i]:
            # first token: on the request; the rest: owed, from owe{i}
            s += f"  owed{i} <= '1' when owe{i} /= 0 else '0';\n"
            if whole[i]:
                # the request waits for the whole rate; the owed tokens are then there
                s += f"  can{i} <= '1' when count >= {r} or (owed{i} = '1' and count >= 1) else '0';\n"
            else:
                s += f"  can{i} <= '1' when count >= 1 else '0';\n"
            s += f"  outs{i}_valid <= (grant{i} or owed{i}) and can{i} and not took{i}_pend;\n"
            s += f"  dlv{i} <= (grant{i} or owed{i}) and can{i} and outs{i}_ready and not took{i}_pend;\n"
            s += f"  take{i}_ready <= grant{i} and can{i} and outs{i}_ready and not took{i}_pend;\n"
            s += f"  take{i}_now <= grant{i} and can{i} and outs{i}_ready and not took{i}_pend;\n"
            last = "'1'" if r == 1 else f"'1' when owe{i} = 1 else '0'"
            s += f"  last{i} <= {last};\n"
            s += f"  took{i}_v <= (dlv{i} and owed{i} and last{i}) or took{i}_pend;\n" if r > 1 else f"  took{i}_v <= take{i}_now or took{i}_pend;\n"
            s += f"  outs{i} <= mem(head);\n"
        else:
            s += f"  owed{i} <= '0';\n  last{i} <= '1';\n"
            s += f"  can{i} <= '1' when count >= {r} else '0';\n"
            s += f"  outs{i}_valid <= grant{i} and can{i} and not took{i}_pend;\n"
            s += f"  take{i}_ready <= grant{i} and can{i} and outs{i}_ready and not took{i}_pend;\n"
            s += f"  take{i}_now <= grant{i} and can{i} and outs{i}_ready and not took{i}_pend;\n"
            s += f"  dlv{i} <= take{i}_now;\n"
            s += f"  took{i}_v <= take{i}_now or took{i}_pend;\n"
            parts = [f"mem((head + {t}) mod {n})" for t in reversed(range(r))]
            s += f"  outs{i} <= " + " & ".join(parts) + ";\n"
        s += f"  took{i}_valid <= took{i}_v;\n"
    terms = " else\n           ".join(
        (f"1 when dlv{i} = '1'" if serial[i] else f"{r} when dlv{i} = '1'") for i, r in enumerate(rates))
    s += f"  taken <= {terms} else\n           0;\n"
    if view:
        owes = " + ".join(f"owe{i}" for i in range(k) if serial[i]) or "0"
        s += f"  owed_all <= {owes};\n"
        # (on the registers themselves, which change in one delta: through
        # owed_all the difference is negative for a delta after the last
        # owed token leaves, and a simulator's range check stops on it)
        s += f"  avail_c <= count - ({owes});\n"
        s += f"  base <= (head + owed_all) mod {n};\n"
        parts = [f"mem((base + {t}) mod {n})" for t in reversed(range(peek))]
        parts.append(f"std_logic_vector(to_unsigned(avail_c, {cw}))")
        s += "  cview_c <= " + " & ".join(parts) + ";\n"
        s += _tehb("cask", "cview", "cview_c", cw + peek * w)
    s += f"""
  process (clk) is
    variable c : natural range 0 to {n + 1};
  begin
    if rising_edge(clk) then
      if rst = '1' then
        head <= 0;
        tail <= 0;
        count <= 0;{{PENDRST}}
      else{{PENDUPD}}
        c := count;
        if push_now = '1' then
          mem(tail) <= ins;
          tail <= (tail + 1) mod {n};
          c := c + 1;
        end if;
        head <= (head + taken) mod {n};
        count <= c - taken;
      end if;
    end if;
  end process;
end architecture;
"""
    rst_lines = ""
    upd_lines = ""
    for i, r in enumerate(rates):
        if serial[i]:
            rst_lines += f"\n        owe{i} <= 0;"
            upd_lines += (f"\n        if take{i}_now = '1' then owe{i} <= {r - 1};"
                          f"\n        elsif (dlv{i} and owed{i}) = '1' then owe{i} <= owe{i} - 1;"
                          f"\n        end if;")
    for i in range(len(rates)):
        rst_lines += f"\n        took{i}_pend <= '0';"
        upd_lines += f"\n        took{i}_pend <= took{i}_v and not took{i}_ready;"
    s = s.replace("{PENDRST}", rst_lines).replace("{PENDUPD}", upd_lines)
    return s
