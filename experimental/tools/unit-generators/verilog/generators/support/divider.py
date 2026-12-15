from generators.support.signal_manager import (
    Inner, generate_arith_binary_signal_manager)


def generate_divider(name, op, params):
    """handshake.divsi, divui, remsi and remui with extra signals, as the
    VHDL generators (divsi.py, ...) build them: the pipelined (Vitis) divider
    in the buffered signal manager, whose FIFO keeps the extra signals for
    the divider's latency, BITWIDTH + 3 (the VHDL generator's formula, the
    latency of data/verilog/arith/<op>.v: its valid goes through BITWIDTH + 2
    delay registers and a one-slot buffer). The sequential divider carries
    no extra signals (the VHDL generator refuses them), and without extra
    signals each divider is the configuration's static module."""
    impl = params.get("impl", "pipelined")
    extra_signals = params.get("extra_signals", None)
    if impl == "sequential":
        if extra_signals:
            raise ValueError(f"{op}: the sequential unit carries no extra signals")
        raise ValueError(f"{op}: the sequential unit is the configuration's static module")
    if impl != "pipelined":
        raise ValueError(f"{op}: unknown impl {impl!r} (pipelined or sequential)")
    if not extra_signals:
        raise ValueError(f"{op}: the pipelined unit is the configuration's static module")
    bitwidth = params["bitwidth"]
    return generate_arith_binary_signal_manager(
        name=name,
        bitwidth=bitwidth,
        extra_signals=extra_signals,
        generate_inner=lambda _: Inner(op, {"DATA_TYPE": bitwidth}),
        latency=bitwidth + 3)
