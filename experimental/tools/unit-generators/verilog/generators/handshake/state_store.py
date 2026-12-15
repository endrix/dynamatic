import importlib.util
import os


def _vhdl_checks():
    """The VHDL generator's _check, which refuses what neither generator can
    write; loaded from its file so that the two refuse the same."""
    here = os.path.dirname(os.path.abspath(__file__))
    root = os.path.normpath(os.path.join(here, "..", "..", "..", "..", "..",
                                         ".."))
    path = os.path.join(root, "tools", "unit-generators", "vhdl",
                        "generators", "handshake", "state_store.py")
    spec = importlib.util.spec_from_file_location("vhdl_state_store", path)
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod._check


def generate_state_store(name, params):
    """handshake.state_store -- an actor's state variables, in place: the
    VHDL generator's unit (tools/unit-generators/vhdl/generators/handshake/
    state_store.py, whose text says what the ports are and why) in Verilog,
    signal for signal. Each field is one register bank that never moves; a
    read port `ask<i>` is answered on `val<i>` with fields READ_FIELDS[i] side
    by side (the first in the low bits), a wire from the registers; a write
    port takes its `set`, `next` and `go` channels (and its float sets)
    together when its previous acknowledgment has left, `ack<p>` valid from
    the take until taken. A field's next value is the OR of each writer's
    slice gated by its take out of reset, the bits of its init set under
    reset; a register array's elements take the array's write value, each
    under its own enable."""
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
    _vhdl_checks()(name, widths, inits, fsm, arrays, elems, reads,
                   set_widths, wset, wnext, wgo, witems, wfloats)
    return _state(name, widths, inits, fsm, arrays, elems, reads, set_widths,
                  wset, wnext, wgo, witems, wfloats)


def _lit(v, w):
    return f"{w}'h{v & ((1 << w) - 1):x}"


def _rep(w, cond):
    return f"{{{w}{{{cond}}}}}"


def _orr(terms, w):
    return " | ".join(terms) if terms else _lit(0, w)


def _state(name, widths, inits, fsm, arrays, elems, reads, set_widths, wset,
           wnext, wgo, witems, wfloats):
    n = len(widths)
    k = len(wset)
    ports = ["input  clk", "input  rst"]
    for i, fields in enumerate(reads):
        ports += [f"input  ask{i}_valid", f"output ask{i}_ready",
                  f"output [{sum(widths[f] for f in fields) - 1}:0] val{i}",
                  f"output val{i}_valid", f"input  val{i}_ready"]
    for j, w in enumerate(set_widths):
        ports += [f"input  [{w - 1}:0] set{j}", f"input  set{j}_valid",
                  f"output set{j}_ready"]
    for j in range(sum(1 for x in wnext if x >= 0)):
        ports += [f"input  [{widths[fsm] - 1}:0] next{j}",
                  f"input  next{j}_valid", f"output next{j}_ready"]
    for j in range(sum(1 for x in wgo if x >= 0)):
        ports += [f"input  go{j}_valid", f"output go{j}_ready"]
    for p in range(k):
        ports += [f"output ack{p}_valid", f"input  ack{p}_ready"]

    # each write port's channels: set, its float sets, next, go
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

    port_list = ",\n  ".join(ports)
    s = f"\n// Module of state_store\nmodule {name}(\n  {port_list}\n);\n"
    for f in range(n):
        s += f"  reg  [{widths[f] - 1}:0] q_f{f};\n"
        s += f"  wire [{widths[f] - 1}:0] d_f{f};\n"
        s += f"  wire e_f{f};\n"
    for p in range(k):
        s += f"  wire all_w{p}, take_w{p}, tr_w{p};\n  reg pend_w{p};\n"
    ids = sorted({a for a in arrays if a >= 0})
    aw = {}
    for a in ids:
        el = [f for f in range(n) if arrays[f] == a]
        iws = [witems[p][q + 1] for p in range(k)
               for q in range(0, len(witems[p]), 4)
               if witems[p][q + 2] == 2 and witems[p][q + 3] == a]
        iw = max(iws) if iws else max(1, (len(el) - 1).bit_length())
        aw[a] = (iw, widths[el[0]])
        s += f"  wire pe_a{a};\n"
        s += f"  wire [{iw - 1}:0] pi_a{a};\n"
        s += f"  wire [{widths[el[0]] - 1}:0] pv_a{a};\n"
    # reads
    for i, fields in enumerate(reads):
        s += f"  assign val{i} = {{" + ", ".join(f"q_f{f}" for f in reversed(fields)) + "};\n"
        s += f"  assign val{i}_valid = ask{i}_valid;\n"
        s += f"  assign ask{i}_ready = val{i}_ready;\n"
    # write handshakes
    for p in range(k):
        vs = [c + "_valid" for c in chans[p]]
        s += f"  assign all_w{p} = " + " & ".join(vs) + ";\n"
        s += f"  assign take_w{p} = all_w{p} & ~pend_w{p};\n"
        for v in vs:
            others = [x for x in vs if x != v] + [f"~pend_w{p}"]
            s += f"  assign {v[:-len('_valid')]}_ready = " + " & ".join(others) + ";\n"
        s += f"  assign ack{p}_valid = take_w{p} | pend_w{p};\n"
    for p in range(k):
        s += f"  assign tr_w{p} = take_w{p} & ~rst;\n"

    def items(p):
        it = witems[p]
        return [tuple(it[q:q + 4]) for q in range(0, len(it), 4)]

    def sl(p, o, w):
        return f"set{wset[p]}[{o + w - 1}:{o}]"
    for a in ids:
        iw, vw = aw[a]
        en, ix, va = [], [], []
        for p in range(k):
            d = {kind: (o, w) for o, w, kind, t in items(p) if t == a and kind}
            if not d:
                continue
            o, w = d[2]
            # the index at the writers' width (zero-extended when narrower)
            index = sl(p, o, w) if w == iw else \
                f"{{{iw - w}'d0, {sl(p, o, w)}}}" if w < iw else \
                f"{sl(p, o, iw)}"
            en.append(f"(tr_w{p} & set{wset[p]}[{d[1][0]}])")
            ix.append(f"({index} & {_rep(iw, f'tr_w{p}')})")
            va.append(f"({sl(p, *d[3])} & {_rep(vw, f'tr_w{p}')})")
        s += f"  assign pe_a{a} = " + (" | ".join(en) if en else "1'b0") + ";\n"
        s += f"  assign pi_a{a} = {_orr(ix, iw)};\n"
        s += f"  assign pv_a{a} = {_orr(va, vw)};\n"
    for f in range(n):
        w = widths[f]
        en, da = [], []
        for p in range(k):
            for o, iw_, kind, t in items(p):
                if kind == 0 and t == f:
                    en.append(f"take_w{p}")
                    da.append(f"({sl(p, o, iw_)} & {_rep(w, f'tr_w{p}')})")
            if wnext[p] >= 0 and f == fsm:
                en.append(f"take_w{p}")
                da.append(f"(next{wnext[p]} & {_rep(w, f'tr_w{p}')})")
            for q in range(0, len(wfloats[p]), 2):
                if wfloats[p][q + 1] == f:
                    en.append(f"take_w{p}")
                    da.append(f"(set{wfloats[p][q]} & {_rep(w, f'tr_w{p}')})")
        init = inits[f] & ((1 << w) - 1)
        if arrays[f] >= 0:
            a = arrays[f]
            hit = f"(pe_a{a} & (pi_a{a} == {elems[f]}))"
            s += f"  assign e_f{f} = " + " | ".join(["rst", hit] + en) + ";\n"
            terms = [f"pv_a{a}"] + da
            if init:
                terms.append(f"({_lit(init, w)} & {_rep(w, 'rst')})")
            s += f"  assign d_f{f} = " + " | ".join(terms) + ";\n"
        else:
            if init:
                da.append(f"({_lit(init, w)} & {_rep(w, 'rst')})")
            s += f"  assign e_f{f} = " + " | ".join(["rst"] + en) + ";\n"
            s += f"  assign d_f{f} = {_orr(da, w)};\n"
    s += "  always @(posedge clk) begin\n"
    for f in range(n):
        s += f"    if (e_f{f}) q_f{f} <= d_f{f};\n"
    if k:
        s += "    if (rst) begin\n"
        s += "".join(f"      pend_w{p} <= 1'b0;\n" for p in range(k))
        s += "    end else begin\n"
        s += "".join(f"      pend_w{p} <= (take_w{p} | pend_w{p}) & ~ack{p}_ready;\n"
                     for p in range(k))
        s += "    end\n"
    s += "  end\nendmodule\n"
    return s
