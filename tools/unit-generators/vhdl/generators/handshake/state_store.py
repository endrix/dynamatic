def generate_state_store(name, params):
    """`handshake.state_store` -- an actor's state variables, in place.

    Each field (state variable) is one register bank that never moves. A
    firing reads the state by asking and writes it through an acknowledged
    write port; every port is a handshake channel.

    READ PORT i: `ask<i>` (a control) is answered on `val<i>` with the fields
    READ_FIELDS[i] side by side, the first in the low bits. The answer is a
    wire from the registers: `val<i>_valid` is `ask<i>_valid` and
    `ask<i>_ready` is `val<i>_ready`, in the cycle of the ask; nothing holds
    it. So no write may be taken while an answer is pending: the user of the
    op keeps that (an elastic round does by construction), since the check
    would be a logic loop here.

    WRITE PORT p: its channels are `set<WRITE_SET[p]>`, `next<WRITE_NEXT[p]>`
    and `go<WRITE_GO[p]>`, those that are not -1, and its float sets:
    WRITE_FLOATS[p] is a flat list of pairs (set, field), `set<set>` being
    the whole value of float field `field` (here its bits: the RTL knows no
    float). The port takes when all of
    them are valid and its previous acknowledgment has left; `ack<p>` is
    valid in the cycle of the take and held until taken. WRITE_ITEMS[p] is a
    flat list of quadruples (offset, width, kind, target) on the `set`
    channel: kind 0, field `target` takes bits [offset, offset+width); kinds
    1, 2, 3, the enable, index and value of register array `target`'s write
    (each element of the array takes the value when the enable is 1 and the
    index is its own). An item of kind 0 may name an element of an array: a
    direct write of that element, beside the array's port (a firing that
    writes several elements at once); a port does not write an array both
    ways. A `next` writes field FSM_FIELD.

    The writers are exclusive (an actor's firings never overlap), so a
    field's next value is the OR of each writer's slice, gated by its take;
    a take counts only out of reset, so the OR is zero under reset, and the
    bits of FIELD_INITS that are one are set there. A register array's
    elements all take the array's write value, each under its own enable.

    Ported from the elastic round's hand-built prototype (state_arch in
    elastic-hand-round/gen/units.py), signal for signal, under the op's
    names: its fields are numbered, its ports grouped as the op's operands
    are. Two departures, neither of which changes a unit the prototype
    builds: an array element may start from a value other than zero (the
    prototype stopped there; the op's fields all reset to their inits), and
    the array's index is compared at the width the writers give it, the
    widest of theirs (the prototype's index was always the fewest bits that
    number the elements, and so are the writers' in the units it builds).

    Parameters (Python literals, as StateStoreOp::getRTLParameters writes
    them): field_widths, field_inits (each the field's bits as an unsigned
    integer), fsm_field (-1: none), field_array and field_elem (one entry a
    field, or empty: every field a scalar), read_fields, set_widths (the
    width of each `set` channel), write_set, write_next, write_go,
    write_items, write_floats (empty: no port has a float set).
    """
    widths = list(params["field_widths"])
    inits = list(params["field_inits"])
    fsm = params.get("fsm_field", -1)
    arrays = list(params.get("field_array", [])) or [-1] * len(widths)
    elems = list(params.get("field_elem", [])) or [0] * len(widths)
    reads = [list(r) for r in params.get("read_fields", [])]
    set_widths = list(params.get("set_widths", []))
    wset = list(params.get("write_set", []))
    wnext = list(params.get("write_next", []))
    wgo = list(params.get("write_go", []))
    witems = [list(i) for i in params.get("write_items", [])]
    wfloats = [list(i) for i in params.get("write_floats", [])] or \
        [[] for _ in wset]
    _check(name, widths, inits, fsm, arrays, elems, reads, set_widths, wset,
           wnext, wgo, witems, wfloats)
    return _state(name, widths, inits, fsm, arrays, elems, reads, set_widths,
                  wset, wnext, wgo, witems, wfloats)


def _fail(name, text):
    raise ValueError(f"state store {name}: {text}")


def _check(name, widths, inits, fsm, arrays, elems, reads, set_widths, wset,
           wnext, wgo, witems, wfloats):
    """What the generator cannot write; the op's verifier refuses each of
    these, and more."""
    n = len(widths)
    if not n:
        _fail(name, "no field")
    if len(inits) != n or len(arrays) != n or len(elems) != n:
        _fail(name, f"{n} fields but {len(inits)} inits, {len(arrays)} "
              f"array ids and {len(elems)} element indices")
    for f, w in enumerate(widths):
        if w < 1:
            _fail(name, f"field {f} of {w} bits")
        if not 0 <= inits[f] < (1 << w):
            _fail(name, f"field {f}'s init {inits[f]} is not {w} bits")
    if not -1 <= fsm < n:
        _fail(name, f"fsm field {fsm} of {n} fields")
    for i, fields in enumerate(reads):
        if not fields or any(not 0 <= f < n for f in fields):
            _fail(name, f"read port {i} answers fields {fields} of {n}")
    k = len(wset)
    if not (len(wnext) == len(wgo) == len(witems) == len(wfloats) == k):
        _fail(name, "the write ports' attributes differ in length")
    for p in range(k):
        if wset[p] < 0 and wnext[p] < 0 and wgo[p] < 0 and not wfloats[p]:
            _fail(name, f"write port {p} has no channel")
        if len(wfloats[p]) % 2:
            _fail(name, f"write port {p}'s float sets are not pairs")
        for q in range(0, len(wfloats[p]), 2):
            j, f = wfloats[p][q:q + 2]
            if not 0 <= j < len(set_widths) or not 0 <= f < n:
                _fail(name, f"write port {p}: float set {j} of "
                      f"{len(set_widths)} for field {f} of {n}")
            if set_widths[j] != widths[f] or arrays[f] >= 0 or j == wset[p]:
                _fail(name, f"write port {p}: float set {j} of "
                      f"{set_widths[j]} bits for field {f}, a scalar of "
                      f"{widths[f]} bits, and not the port's integer set")
        if wset[p] >= len(set_widths):
            _fail(name, f"write port {p}'s set {wset[p]} of "
                  f"{len(set_widths)}")
        if wnext[p] >= 0 and fsm < 0:
            _fail(name, f"write port {p} has a next and there is no fsm field")
        items = witems[p]
        if len(items) % 4:
            _fail(name, f"write port {p}'s items are not quadruples")
        if items and wset[p] < 0:
            _fail(name, f"write port {p} has items and no set")
        for q in range(0, len(items), 4):
            o, w, kind, t = items[q:q + 4]
            if o < 0 or w < 1 or o + w > set_widths[wset[p]]:
                _fail(name, f"write port {p}: bits [{o}, {o + w}) of a set "
                      f"of {set_widths[wset[p]]}")
            if kind == 0 and not 0 <= t < n:
                _fail(name, f"write port {p} writes field {t} of {n}")
            if kind == 0 and arrays[t] >= 0 and any(
                    items[r + 2] in (1, 2, 3) and items[r + 3] == arrays[t]
                    for r in range(0, len(items), 4)):
                _fail(name, f"write port {p} writes element {elems[t]} of "
                      f"array {arrays[t]} directly and the array through "
                      "its port")
            if kind in (1, 2, 3) and t not in arrays:
                _fail(name, f"write port {p} writes array {t}, which has "
                      "no element")
            if kind not in (0, 1, 2, 3):
                _fail(name, f"write port {p}: an item of kind {kind}")


def _slv(w):
    return f"std_logic_vector({w - 1} downto 0)"


def _ones(w, cond):
    return f"({w - 1} downto 0 => {cond})"


def _lit(v, w):
    return '"' + format(v & ((1 << w) - 1), f"0{w}b") + '"'


def _orr(terms, w):
    return " or ".join(terms) if terms else _lit(0, w)


def _state(name, widths, inits, fsm, arrays, elems, reads, set_widths, wset,
           wnext, wgo, witems, wfloats):
    n = len(widths)
    k = len(wset)
    ports = ["clk : in std_logic", "rst : in std_logic"]
    for i, fields in enumerate(reads):
        ports += [f"ask{i}_valid : in std_logic", f"ask{i}_ready : out std_logic",
                  f"val{i} : out {_slv(sum(widths[f] for f in fields))}",
                  f"val{i}_valid : out std_logic", f"val{i}_ready : in std_logic"]
    for j, w in enumerate(set_widths):
        ports += [f"set{j} : in {_slv(w)}", f"set{j}_valid : in std_logic",
                  f"set{j}_ready : out std_logic"]
    for j in range(sum(1 for x in wnext if x >= 0)):
        ports += [f"next{j} : in {_slv(widths[fsm])}",
                  f"next{j}_valid : in std_logic",
                  f"next{j}_ready : out std_logic"]
    for j in range(sum(1 for x in wgo if x >= 0)):
        ports += [f"go{j}_valid : in std_logic", f"go{j}_ready : out std_logic"]
    for p in range(k):
        ports += [f"ack{p}_valid : out std_logic", f"ack{p}_ready : in std_logic"]

    # each write port's channels, in the prototype's order: set, next, go
    # (a float set after the integer one)
    chans = []
    for p in range(k):
        c = []
        if wset[p] >= 0:
            c.append(f"set{wset[p]}")
        for q in range(0, len(wfloats[p]), 2):
            c.append(f"set{wfloats[p][q]}")
        if wnext[p] >= 0:
            c.append(f"next{wnext[p]}")
        if wgo[p] >= 0:
            c.append(f"go{wgo[p]}")
        chans.append(c)

    s = ("library ieee;\nuse ieee.std_logic_1164.all;\n"
         "use ieee.numeric_std.all;\n")
    s += f"\nentity {name} is\n  port (\n    " + ";\n    ".join(ports) + \
        "\n  );\nend entity;\n"
    s += f"\narchitecture arch of {name} is\n"
    for f in range(n):
        s += f"  signal q_f{f}, d_f{f} : {_slv(widths[f])};\n"
        s += f"  signal e_f{f} : std_logic;\n"
    for p in range(k):
        s += f"  signal all_w{p}, take_w{p}, tr_w{p}, pend_w{p} : std_logic;\n"
    ids = sorted({a for a in arrays if a >= 0})
    aw = {}
    for a in ids:
        el = [f for f in range(n) if arrays[f] == a]
        # the index at the writers' width (the widest), the value at the
        # elements'; an array no port writes keeps the prototype's width
        iws = [witems[p][q + 1] for p in range(k)
               for q in range(0, len(witems[p]), 4)
               if witems[p][q + 2] == 2 and witems[p][q + 3] == a]
        iw = max(iws) if iws else max(1, (len(el) - 1).bit_length())
        aw[a] = (iw, widths[el[0]])
        s += f"  signal pe_a{a} : std_logic;\n"
        s += f"  signal pi_a{a} : {_slv(iw)};\n"
        s += f"  signal pv_a{a} : {_slv(widths[el[0]])};\n"
    s += "begin\n"
    # reads
    for i, fields in enumerate(reads):
        s += f"  val{i} <= " + " & ".join(f"q_f{f}" for f in reversed(fields)) + ";\n"
        s += f"  val{i}_valid <= ask{i}_valid;\n"
        s += f"  ask{i}_ready <= val{i}_ready;\n"
    # write handshakes
    for p in range(k):
        vs = [c + "_valid" for c in chans[p]]
        s += f"  all_w{p} <= " + " and ".join(vs) + ";\n"
        s += f"  take_w{p} <= all_w{p} and not pend_w{p};\n"
        for v in vs:
            others = [x for x in vs if x != v] + [f"not pend_w{p}"]
            s += f"  {v[:-len('_valid')]}_ready <= " + " and ".join(others) + ";\n"
        s += f"  ack{p}_valid <= take_w{p} or pend_w{p};\n"
    # The next value of a field: the writers are exclusive, so it is the OR
    # of each writer's value under its take. A take counts only out of reset
    # (tr), so the OR is zero under reset, and the bits whose first value is
    # one are set there; the enable is the reset or a take.
    for p in range(k):
        s += f"  tr_w{p} <= take_w{p} and not rst;\n"

    def items(p):
        it = witems[p]
        return [tuple(it[q:q + 4]) for q in range(0, len(it), 4)]

    def sl(p, o, w):
        return f"set{wset[p]}({o + w - 1} downto {o})"
    for a in ids:
        iw, vw = aw[a]
        en, ix, va = [], [], []
        for p in range(k):
            d = {kind: (o, w) for o, w, kind, t in items(p) if t == a and kind}
            if not d:
                continue
            o, w = d[2]
            index = sl(p, o, w) if w == iw else \
                f"std_logic_vector(resize(unsigned({sl(p, o, w)}), {iw}))"
            en.append(f"(tr_w{p} and set{wset[p]}({d[1][0]}))")
            ix.append(f"({index} and {_ones(iw, f'tr_w{p}')})")
            va.append(f"({sl(p, *d[3])} and {_ones(vw, f'tr_w{p}')})")
        s += f"  pe_a{a} <= " + (" or ".join(en) if en else "'0'") + ";\n"
        s += f"  pi_a{a} <= {_orr(ix, iw)};\n"
        s += f"  pv_a{a} <= {_orr(va, vw)};\n"
    for f in range(n):
        w = widths[f]
        en, da = [], []
        for p in range(k):
            for o, iw_, kind, t in items(p):
                if kind == 0 and t == f:
                    en.append(f"take_w{p}")
                    da.append(f"({sl(p, o, iw_)} and {_ones(w, f'tr_w{p}')})")
            if wnext[p] >= 0 and f == fsm:
                en.append(f"take_w{p}")
                da.append(f"(next{wnext[p]} and {_ones(w, f'tr_w{p}')})")
            for q in range(0, len(wfloats[p]), 2):
                if wfloats[p][q + 1] == f:
                    en.append(f"take_w{p}")
                    da.append(f"(set{wfloats[p][q]} and "
                              f"{_ones(w, f'tr_w{p}')})")
        init = inits[f] & ((1 << w) - 1)
        if arrays[f] >= 0 and en:
            # An element written directly (an item of kind 0 on it) beside
            # its array's port: its enable is the port's hit or a direct
            # writer's take, its value the port's value or the writer's
            # slice, each gated by its take (the writers are exclusive, and
            # no port writes an element directly and its array through the
            # port).
            a = arrays[f]
            hit = f"(pe_a{a} = '1' and unsigned(pi_a{a}) = {elems[f]})"
            s += f"  e_f{f} <= '1' when rst = '1' or {hit} or (" + \
                " or ".join(en) + ") = '1' else '0';\n"
            if init:
                da.append(f"({_lit(init, w)} and {_ones(w, 'rst')})")
            s += f"  d_f{f} <= " + " or ".join([f"pv_a{a}"] + da) + ";\n"
        elif arrays[f] >= 0:
            a = arrays[f]
            hit = f"(pe_a{a} = '1' and unsigned(pi_a{a}) = {elems[f]})"
            s += f"  e_f{f} <= '1' when rst = '1' or {hit} else '0';\n"
            if init:
                s += f"  d_f{f} <= pv_a{a} or ({_lit(init, w)} and {_ones(w, 'rst')});\n"
            else:
                s += f"  d_f{f} <= pv_a{a};\n"
        else:
            if init:
                da.append(f"({_lit(init, w)} and {_ones(w, 'rst')})")
            s += f"  e_f{f} <= " + " or ".join(["rst"] + en) + ";\n"
            s += f"  d_f{f} <= {_orr(da, w)};\n"
    s += "  process (clk) is\n  begin\n    if rising_edge(clk) then\n"
    for f in range(n):
        s += f"      if e_f{f} = '1' then q_f{f} <= d_f{f}; end if;\n"
    s += "      if rst = '1' then\n"
    s += "".join(f"        pend_w{p} <= '0';\n" for p in range(k)) or "        null;\n"
    s += "      else\n"
    s += "".join(f"        pend_w{p} <= (take_w{p} or pend_w{p}) and not ack{p}_ready;\n"
                 for p in range(k)) or "        null;\n"
    s += "      end if;\n    end if;\n  end process;\nend architecture;\n"
    return s
