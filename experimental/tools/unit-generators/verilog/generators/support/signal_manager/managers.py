"""The Verilog signal managers: the VHDL route's
(tools/unit-generators/vhdl/generators/support/signal_manager), each the
same wrapper around the unit without extra signals.

  default   the extra signals bypass the inner unit, each output's the
            forwarding of the inputs' (`spec`: their OR);
  concat    every extra signal rides above the data through the inner unit
            (a wider one);
  buffered  as default, through a FIFO of `latency` slots (fifo_break_dv)
            that follows the inner unit's transfers, for a unit of latency;
  spec_units  concat for every extra signal but `spec`, which the inner
            (speculation) unit reads and writes itself.

`generate_inner(name)` gives the inner unit: its code, or an `Inner` (a
static module the configuration brings as a dependency)."""
from .utils import (Inner, instantiate, inner_code, ConcatLayout,
                    generate_entity, create_internal_channel_decl,
                    create_internal_vector_decl,
                    create_internal_extra_signals_decl,
                    generate_concat, generate_slice,
                    generate_concat_and_handshake,
                    generate_slice_and_handshake, generate_mapping,
                    generate_default_mappings, enumerate_channel_names,
                    generate_signal_wise_forwarding)


def _module(entity, decls, assigns, instances):
    parts = [entity]
    if decls:
        parts.append("  " + "\n  ".join(decls))
    if assigns:
        parts.append("  " + "\n  ".join(assigns))
    parts.extend(instances)
    parts.append("endmodule\n")
    return "\n".join(parts)


def generate_default_signal_manager(name, in_channels, out_channels,
                                    extra_signals, generate_inner):
    inner_name = f"{name}_inner"
    inner = generate_inner(inner_name)
    entity = generate_entity(name, in_channels, out_channels)
    ins = enumerate_channel_names(in_channels)
    outs = enumerate_channel_names(out_channels)
    assigns = []
    for s in extra_signals:
        assigns.extend(generate_signal_wise_forwarding(ins, outs, s))
    inst = instantiate(inner, inner_name, "inner",
                       generate_default_mappings(in_channels + out_channels))
    return inner_code(inner) + _module(entity, [], assigns, [inst])


def _concat_channels(in_channels, out_channels, layout, keep=None):
    """The concatenated channels: `<name>_concat`, the data and the extra
    signals (but `keep`, which the inner unit takes as they are)."""
    decls, assigns, chans = [], [], {}
    for ch, is_in in [(c, True) for c in in_channels] + [(c, False) for c in out_channels]:
        n, bw, size = ch["name"], ch["bitwidth"], ch.get("size", 0)
        internal = {"name": f"{n}_concat", "bitwidth": bw + layout.total_bitwidth,
                    "size": size, "extra_signals": dict(keep or {})}
        decls.extend(create_internal_channel_decl(internal))
        chans[n] = internal
        if is_in:
            assigns.extend(generate_concat_and_handshake(n, bw, internal["name"], layout, size))
            for s in (keep or {}):
                assigns.append(f"assign {internal['name']}_{s} = {n}_{s};")
        else:
            assigns.extend(generate_slice_and_handshake(internal["name"], n, bw, layout, size))
            for s in (keep or {}):
                assigns.append(f"assign {n}_{s} = {internal['name']}_{s};")
    return decls, assigns, chans


def generate_concat_signal_manager(name, in_channels, out_channels,
                                   extra_signals, generate_inner):
    entity = generate_entity(name, in_channels, out_channels)
    layout = ConcatLayout(extra_signals)
    inner_name = f"{name}_inner"
    inner = generate_inner(inner_name)
    decls, assigns, chans = _concat_channels(in_channels, out_channels, layout)
    mappings = []
    for orig, ch in chans.items():
        mappings.extend(generate_mapping(orig, ch))
    inst = instantiate(inner, inner_name, "inner", mappings)
    return inner_code(inner) + _module(entity, decls, assigns, [inst])


def generate_spec_units_signal_manager(name, in_channels, out_channels,
                                       extra_signals_without_spec, ctrl_names,
                                       generate_inner):
    entity = generate_entity(name, in_channels, out_channels)
    in_wo_ctrl = [c for c in in_channels if c["name"] not in ctrl_names]
    ctrl = [c for c in in_channels if c["name"] in ctrl_names]
    layout = ConcatLayout(extra_signals_without_spec)
    inner_name = f"{name}_inner"
    inner = generate_inner(inner_name)
    decls, assigns, chans = _concat_channels(in_wo_ctrl, out_channels, layout,
                                             keep={"spec": 1})
    mappings = []
    for orig, ch in chans.items():
        mappings.extend(generate_mapping(orig, ch))
    for c in ctrl:
        mappings.extend(generate_mapping(c["name"], c))
    inst = instantiate(inner, inner_name, "inner", mappings)
    return inner_code(inner) + _module(entity, decls, assigns, [inst])


def _fifo_break_dv(name, num_slots, bitwidth):
    from generators.handshake.buffers.fifo_break_dv import generate_fifo_break_dv
    return generate_fifo_break_dv(name, {"num_slots": num_slots,
                                         "bitwidth": bitwidth})


def generate_buffered_signal_manager(name, in_channels, out_channels,
                                     extra_signals, generate_inner, latency,
                                     generate_fifo=None):
    """`generate_fifo(name, num_slots, bitwidth)`: the FIFO of the extra
    signals, its code or an `Inner`; the VHDL route's, fifo_break_dv of
    `latency` slots, by default."""
    generate_fifo = generate_fifo or _fifo_break_dv
    inner_name = f"{name}_inner"
    inner = generate_inner(inner_name)
    entity = generate_entity(name, in_channels, out_channels)
    layout = ConcatLayout(extra_signals)
    ew = layout.total_bitwidth
    buff_name = f"{name}_buff"
    buff = generate_fifo(buff_name, latency, ew)
    first_in, first_out = in_channels[0]["name"], out_channels[0]["name"]
    ins = enumerate_channel_names(in_channels)
    outs = enumerate_channel_names(out_channels)

    decls = create_internal_extra_signals_decl("forwarded", extra_signals)
    decls.append(create_internal_vector_decl("signals_pre_buffer", ew))
    decls.append(create_internal_vector_decl("signals_post_buffer", ew))
    decls.extend(create_internal_extra_signals_decl("sliced", layout.extra_signals))
    decls.append("wire transfer_in, transfer_out;")
    assigns = [f"assign transfer_in = {first_in}_valid & {first_in}_ready;",
               f"assign transfer_out = {first_out}_valid & {first_out}_ready;"]
    for s in extra_signals:
        assigns.extend(generate_signal_wise_forwarding(ins, ["forwarded"], s))
    assigns.extend(generate_concat("forwarded", 0, "signals_pre_buffer", layout))
    assigns.extend(generate_slice("signals_post_buffer", "sliced", 0, layout))
    for o in outs:
        for s in extra_signals:
            assigns.append(f"assign {o}_{s} = sliced_{s};")
    inst = instantiate(inner, inner_name, "inner",
                       generate_default_mappings(in_channels + out_channels))
    binst = instantiate(buff, buff_name, "buff", [
        ".ins(signals_pre_buffer)", ".ins_valid(transfer_in)", ".ins_ready()",
        ".outs(signals_post_buffer)", ".outs_valid()", ".outs_ready(transfer_out)"])
    return inner_code(inner) + inner_code(buff) + _module(entity, decls, assigns, [inst, binst])


def generate_unary_signal_manager(name, extra_signals, generate_inner, latency=0,
                                  bitwidth=None, input_bitwidth=None,
                                  output_bitwidth=None, generate_fifo=None):
    if bitwidth is not None:
        input_bitwidth = output_bitwidth = bitwidth
    ins = [{"name": "ins", "bitwidth": input_bitwidth, "extra_signals": extra_signals}]
    outs = [{"name": "outs", "bitwidth": output_bitwidth, "extra_signals": extra_signals}]
    if latency == 0:
        return generate_default_signal_manager(name, ins, outs, extra_signals, generate_inner)
    return generate_buffered_signal_manager(name, ins, outs, extra_signals,
                                            generate_inner, latency, generate_fifo)


def generate_arith_binary_signal_manager(name, extra_signals, generate_inner,
                                         latency, bitwidth=None,
                                         input_bitwidth=None,
                                         output_bitwidth=None,
                                         generate_fifo=None):
    if bitwidth is not None:
        input_bitwidth = output_bitwidth = bitwidth
    ins = [{"name": "lhs", "bitwidth": input_bitwidth, "extra_signals": extra_signals},
           {"name": "rhs", "bitwidth": input_bitwidth, "extra_signals": extra_signals}]
    outs = [{"name": "result", "bitwidth": output_bitwidth, "extra_signals": extra_signals}]
    if latency == 0:
        return generate_default_signal_manager(name, ins, outs, extra_signals, generate_inner)
    return generate_buffered_signal_manager(name, ins, outs, extra_signals,
                                            generate_inner, latency, generate_fifo)
