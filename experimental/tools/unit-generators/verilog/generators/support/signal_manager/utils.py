"""The Verilog signal manager's pieces: the VHDL route's
(tools/unit-generators/vhdl/generators/support/signal_manager/utils), the
same names and the same layouts in Verilog.

A channel is a dict: name, bitwidth, extra_signals ({name: width}) and size
(0 for one channel, n for an array of n). As the exporter declares them, an
array's data is one vector (element i at [i * bitwidth +: bitwidth]), its
valids and readies one bit an element, and each element's extra signals
ports of their own, `<name>_<i>_<signal>`.

An inner unit is either the code of a module (a string, defining the module
whose name the manager gave) or an `Inner`: a module the configuration
brings in as a dependency (a static file of data/verilog), its parameters,
and code to write before the manager (none for a static module)."""


class Inner:
    """A module the configuration brings (a static file of data/verilog, a
    dependency of the unit's entry), its parameters; `clocked` False for a
    module without clk and rst (join_type)."""

    def __init__(self, module, params=None, code="", clocked=True):
        self.module = module
        self.params = params or {}
        self.code = code
        self.clocked = clocked


def instantiate(inner, inner_name, instance, mappings):
    """The inner unit's instance: `inner_name` when the inner unit is code,
    the static module with its parameters when it is an `Inner`."""
    if isinstance(inner, Inner):
        module = inner.module
        params = ""
        if inner.params:
            params = " #(" + ", ".join(f".{k}({v})" for k, v in inner.params.items()) + ")"
    else:
        module, params = inner_name, ""
    clock = [".clk(clk)", ".rst(rst)"]
    if isinstance(inner, Inner) and not inner.clocked:
        clock = []
    body = ",\n    ".join(clock + mappings)
    return f"""  {module}{params} {instance} (
    {body}
  );"""


def inner_code(inner):
    return inner.code if isinstance(inner, Inner) else inner


class ConcatLayout:
    """The layout of the extra signals packed above the data, in the order
    given: [(name, (msb, lsb))], and their total width."""

    def __init__(self, extra_signals):
        self.mapping = []
        self.total_bitwidth = 0
        for name, bitwidth in extra_signals.items():
            self.add(name, bitwidth)

    def add(self, name, bitwidth):
        self.mapping.append(
            (name, (self.total_bitwidth + bitwidth - 1, self.total_bitwidth)))
        self.total_bitwidth += bitwidth

    @property
    def extra_signals(self):
        return {name: msb - lsb + 1 for name, (msb, lsb) in self.mapping}


def get_concat_extra_signals_bitwidth(extra_signals):
    return sum(extra_signals.values())


def _vec(width):
    return f"[{width - 1}:0] "


def generate_entity(name, in_channels, out_channels):
    """The manager's module header: the channels' ports as the exporter
    connects them, every extra signal a vector."""
    decls = ["input  clk", "input  rst"]
    for channels, d in ((in_channels, "in"), (out_channels, "out")):
        fwd = "input " if d == "in" else "output"
        bwd = "output" if d == "in" else "input "
        for ch in channels:
            n, bw = ch["name"], ch["bitwidth"]
            extra = ch.get("extra_signals", {})
            size = ch.get("size", 0)
            if size == 0:
                if bw > 0:
                    decls.append(f"{fwd} {_vec(bw)}{n}")
                decls.append(f"{fwd} {n}_valid")
                decls.append(f"{bwd} {n}_ready")
                for s, w in extra.items():
                    decls.append(f"{fwd} {_vec(w)}{n}_{s}")
            else:
                if bw > 0:
                    decls.append(f"{fwd} {_vec(size * bw)}{n}")
                decls.append(f"{fwd} {_vec(size)}{n}_valid")
                decls.append(f"{bwd} {_vec(size)}{n}_ready")
                for i in range(size):
                    for s, w in extra.items():
                        decls.append(f"{fwd} {_vec(w)}{n}_{i}_{s}")
    body = ",\n  ".join(decls)
    return f"""
// Module of signal manager
module {name}(
  {body}
);"""


def create_internal_vector_decl(name, bitwidth):
    return f"wire {_vec(bitwidth)}{name};"


def create_internal_signal_decl(name):
    return f"wire {name};"


def create_internal_extra_signals_decl(channel_name, extra_signals):
    return [create_internal_vector_decl(f"{channel_name}_{s}", w)
            for s, w in extra_signals.items()]


def create_internal_channel_decl(channel):
    """A channel's wires: its data (an array's as one vector), its valid and
    ready (an array's one bit an element), its extra signals (one each,
    as the VHDL route declares an internal channel's, array or not)."""
    decls = []
    size = channel.get("size", 0)
    n, bw = channel["name"], channel["bitwidth"]
    if size == 0:
        if bw > 0:
            decls.append(create_internal_vector_decl(n, bw))
        decls.append(create_internal_signal_decl(f"{n}_valid"))
        decls.append(create_internal_signal_decl(f"{n}_ready"))
    else:
        if bw > 0:
            decls.append(create_internal_vector_decl(n, size * bw))
        decls.append(create_internal_vector_decl(f"{n}_valid", size))
        decls.append(create_internal_vector_decl(f"{n}_ready", size))
    decls.extend(create_internal_extra_signals_decl(
        n, channel.get("extra_signals", {})))
    return decls


def generate_concat(in_name, in_bw, out_name, layout, array_size=0):
    """`out` (the concatenated channel) from `in`'s data and extra signals:
    the data below, each extra signal at its place above it."""
    a = []
    w = in_bw + layout.total_bitwidth
    if array_size == 0:
        if in_bw > 0:
            a.append(f"assign {out_name}[{in_bw - 1}:0] = {in_name};")
        for s, (msb, lsb) in layout.mapping:
            a.append(f"assign {out_name}[{msb + in_bw}:{lsb + in_bw}] = {in_name}_{s};")
    else:
        for i in range(array_size):
            base = i * w
            if in_bw > 0:
                a.append(f"assign {out_name}[{base + in_bw - 1}:{base}] = "
                         f"{in_name}[{(i + 1) * in_bw - 1}:{i * in_bw}];")
            for s, (msb, lsb) in layout.mapping:
                a.append(f"assign {out_name}[{base + msb + in_bw}:{base + lsb + in_bw}] = "
                         f"{in_name}_{i}_{s};")
    return a


def generate_slice(in_name, out_name, out_bw, layout, array_size=0):
    """`out`'s data and extra signals from the concatenated `in`."""
    a = []
    w = out_bw + layout.total_bitwidth
    if array_size == 0:
        if out_bw > 0:
            a.append(f"assign {out_name} = {in_name}[{out_bw - 1}:0];")
        for s, (msb, lsb) in layout.mapping:
            a.append(f"assign {out_name}_{s} = {in_name}[{msb + out_bw}:{lsb + out_bw}];")
    else:
        for i in range(array_size):
            base = i * w
            if out_bw > 0:
                a.append(f"assign {out_name}[{(i + 1) * out_bw - 1}:{i * out_bw}] = "
                         f"{in_name}[{base + out_bw - 1}:{base}];")
            for s, (msb, lsb) in layout.mapping:
                a.append(f"assign {out_name}_{i}_{s} = "
                         f"{in_name}[{base + msb + out_bw}:{base + lsb + out_bw}];")
    return a


def generate_concat_and_handshake(in_name, in_bw, out_name, layout, array_size=0):
    a = generate_concat(in_name, in_bw, out_name, layout, array_size)
    a.append(f"assign {out_name}_valid = {in_name}_valid;")
    a.append(f"assign {in_name}_ready = {out_name}_ready;")
    return a


def generate_slice_and_handshake(in_name, out_name, out_bw, layout, array_size=0):
    a = generate_slice(in_name, out_name, out_bw, layout, array_size)
    a.append(f"assign {out_name}_valid = {in_name}_valid;")
    a.append(f"assign {in_name}_ready = {out_name}_ready;")
    return a


def generate_mapping(original_name, channel):
    """The inner unit's ports of a channel, connected to `channel`'s wires
    (named otherwise, `ins_concat` for `ins`)."""
    m = []
    n = channel["name"]
    if channel["bitwidth"] > 0:
        m.append(f".{original_name}({n})")
    m.append(f".{original_name}_valid({n}_valid)")
    m.append(f".{original_name}_ready({n}_ready)")
    for s in channel.get("extra_signals", {}):
        m.append(f".{original_name}_{s}({n}_{s})")
    return m


def generate_default_mappings(channels):
    """Each channel to the inner unit's port of its name, its extra signals
    left out."""
    m = []
    for ch in channels:
        m.extend(generate_mapping(ch["name"], {**ch, "extra_signals": {}}))
    return m


def enumerate_channel_names(channels):
    names = []
    for ch in channels:
        size = ch.get("size", 0)
        if size == 0:
            names.append(ch["name"])
        else:
            names.extend(f"{ch['name']}_{i}" for i in range(size))
    return names


def generate_forwarding_expression_for_signal(signal_name, in_names):
    """How an extra signal goes from the inputs to an output: `spec` is the
    OR of the inputs' (a token is speculative when any input is), zero when
    there is no input. The VHDL route forwards no other signal."""
    if not in_names:
        return "1'b0"
    if signal_name == "spec":
        return " | ".join(in_names)
    raise ValueError(
        f"Unsupported forwarding method for extra signal: {signal_name}")


def generate_signal_wise_forwarding(in_channel_names, out_channel_names, signal_name):
    expr = generate_forwarding_expression_for_signal(
        signal_name, [f"{n}_{signal_name}" for n in in_channel_names])
    return [f"assign {n}_{signal_name} = {expr};" for n in out_channel_names]
