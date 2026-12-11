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

    The answer to an ask comes from a register, so that a guard reading it
    starts at a flip-flop: at each clock edge, unless an ask stays
    unanswered, the register takes the view of the queue as the edge leaves
    it (the head after that cycle's takes, the tokens still owed after them,
    the token a push writes into a slot the view shows, the count), and an
    answer not taken in its ask's cycle is that register, kept until taken.
    The answers are the prototype's, cycle for cycle: the prototype read the
    slots through a mux on the head in the ask's cycle and held an answer
    not taken in a second register. Neither a mux over the slots nor that
    hold's select is between the register and the round any more; the mux
    is on the register's input. There the take, which settles last (it is
    the round's decision of that cycle), selects among views read from the
    registers alone, one for each advance of the head it can make
    (_view_register), so it crosses one select, not an add, a mux over the
    slots and a compare with the tail.

    Ported from the elastic round's prototype generator (vq_gen.py in
    streamblocks-mlir's test/EsaHardware/elastic-round, #539), whose text it
    writes for every form the op has but for the answer's register: the same
    architecture, signal for signal, under the unit's own name. The
    prototype's forms the op does not have are not ported: a round on the
    producer side (reservations, their grants and the push acknowledgments:
    the round's pushes are elastic) and with it a plain consumer side (a queue
    plain on both sides is a plain FIFO); a room view (no round chooses by an
    output's room); the head offered as a plain channel beside a count view;
    and a count that subtracts this cycle's takes.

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


def _vq(name, n, w, rates, peek, serial, view, whole):
    """The prototype's vq() for the op's form: a plain producer side and a
    round's consumer side. Every line it writes is the prototype's but the
    answer's (_view_register)."""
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
        s += f"  signal cview_v : std_logic_vector({cw + peek * w - 1} downto 0);\n"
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
        s += _view_register(n, w, rates, peek, serial, cw)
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


def _view_register(n, w, rates, peek, serial, cw):
    """The ask's answer from a register, cview_v. At a clock edge where no
    ask stays unanswered (no ask, or the answer taken), it takes the view
    of the state the edge leaves: the head after this cycle's takes and the
    tokens owed after them, the first PEEK tokens after those, each the
    token this cycle's push writes when it lands in that slot and the slot's
    otherwise, and the count less the owed tokens. An answer not taken in
    its ask's cycle is the register itself, kept until taken (cview_full
    says so, as the prototype's hold did). That is the prototype's answer in
    every cycle: its live answer read the same view from the registers after
    the edge, and its hold kept the answer of the ask's cycle.

    The view depends on the cycle only through the advance: how far the
    edge moves the head, plus the tokens it leaves owed (the view starts
    after them). A take by a reader of rate r advances it by r: the reader
    takes all r, or, serially, its first token and owes the r - 1 others; a
    take is granted only while no serial reader owes, and only one a cycle.
    With no take the advance is the tokens owed now: an owed transfer moves
    the head by one and owes one fewer. So the register's input holds one
    view for each rate and one for no take, each read from the registers
    alone at fixed offsets from the head, and the take (take<i>_now, which
    settles last: it comes from the round's decision of the cycle) selects
    one. In a view of advance a, token t is the pushed one exactly when the
    queue holds a + t tokens (the tail is the head plus the count, modulo
    the slots, and a push means count < NUM_SLOTS), so the push's compare
    reads the count, not the tail. Computed in the clocked process from settled signals, so a
    simulator sees no transient value; the count is a natural, and a
    simulator stops on it below zero, as on the prototype's avail_c."""
    owes = " + ".join(f"owe{i}" for i in range(len(rates)) if serial[i])
    by_rate = {}
    for i, r in enumerate(rates):
        by_rate.setdefault(r, []).append(i)

    def view_at(adv):
        # the view of advance adv: an int (a take's rate, or 0 with no
        # serial reader) or the owed tokens' sum
        s = ""
        for t in range(peek):
            j = str(adv + t) if isinstance(adv, int) else f"{adv} + {t}" if t else adv
            s += (f"            if push_now = '1' and count = {j} then tok{t} := ins; "
                  f"else tok{t} := mem((head + {j}) mod {n}); end if;\n")
        return s + (f"            c := count + p - {adv};\n" if isinstance(adv, int)
                    else f"            c := count + p - ({adv});\n")

    arms = ""
    for k, (r, readers) in enumerate(sorted(by_rate.items())):
        cond = " or ".join(f"take{i}_now" for i in readers)
        arms += f"          {'if' if k == 0 else 'elsif'} ({cond}) = '1' then\n" + view_at(r)
    arms += "          else\n" + view_at(owes or 0) + "          end if;\n"
    decl = (f"    variable p : natural range 0 to 1;\n"
            f"    variable c : natural range 0 to {n};\n")
    decl += "".join(f"    variable tok{t} : std_logic_vector({w - 1} downto 0);\n" for t in range(peek))
    view = " & ".join([f"tok{t}" for t in reversed(range(peek))] + [f"std_logic_vector(to_unsigned(c, {cw}))"])
    reset = " & ".join([f"mem({t % n})" for t in reversed(range(peek))] + [f"std_logic_vector(to_unsigned(0, {cw}))"])
    return f"""
  cview_valid <= cask_valid or cview_full;
  cview <= cview_v;
  cask_ready <= not cview_full;
  process (clk) is
{decl}  begin
    if rising_edge(clk) then
      if rst = '1' then
        cview_full <= '0';
        cview_v <= {reset};
      else
        if cview_full = '1' then
          if cview_ready = '1' then
            cview_full <= '0';
          end if;
        elsif cask_valid = '1' and cview_ready = '0' then
          cview_full <= '1';
        end if;
        if (cask_valid = '0' and cview_full = '0') or cview_ready = '1' then
          if push_now = '1' then p := 1; else p := 0; end if;
          -- a view for each advance the edge can make; the take selects
{arms}          cview_v <= {view};
        end if;
      end if;
    end if;
  end process;
"""
