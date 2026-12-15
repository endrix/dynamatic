"""Pieces the speculation units share, as the VHDL route builds them
(tools/unit-generators/vhdl/generators/handshake/speculation): each a
module of code, never a static module of data/verilog (the speculation
units' configuration entries bring no dependency, as the VHDL ones bring
none of these)."""
from generators.handshake.buffers.one_slot_break_r import generate_one_slot_break_r
from generators.handshake.fork import _generate_fork_without_extra_signals
from generators.support.signal_manager import (
    generate_concat_signal_manager, generate_default_signal_manager)
from generators.handshake.cond_br import _generate_cond_br_without_extra_signals


class SpecDefect(ValueError):
    """A unit the VHDL route cannot build either: its VHDL does not
    elaborate (GHDL), so there is no behaviour to write in Verilog."""


def merge_notehb(name, size, bitwidth):
    """The VHDL route's merge_notehb (merge_notehb.py): the first valid input
    wins, found by a parallel prefix OR of log2(size) stages; the data an
    AND-OR of the one-hot `first` with the inputs (zero when no input is
    valid)."""
    stages = max(1, (size - 1).bit_length())
    prefix = ["  assign before0 = {ins_valid[%d:0], 1'b0};" % (size - 2)
              if size > 1 else "  assign before0 = 1'b0;"]
    for s in range(1, stages + 1):
        step = 2 ** (s - 1)
        if step < size:
            prefix.append(f"  assign before{s} = before{s - 1} | "
                          f"{{before{s - 1}[{size - 1 - step}:0], {step}'b0}};")
        else:
            prefix.append(f"  assign before{s} = before{s - 1};")
    befores = "\n".join(f"  wire [{size - 1}:0] before{s};" for s in range(stages + 1))
    data_in = f"\n  input  [{size * bitwidth - 1}:0] ins," if bitwidth else ""
    data_out = f"\n  output [{bitwidth - 1}:0] outs," if bitwidth else ""
    data_logic = ""
    if bitwidth:
        terms = " |\n    ".join(
            f"({{{bitwidth}{{first[{i}]}}}} & ins[{i * bitwidth + bitwidth - 1}:{i * bitwidth}])"
            for i in range(size))
        data_logic = f"\n  assign outs =\n    {terms};"
    newline = "\n"
    return f"""
// Module of merge_notehb
module {name}(
  input  clk,
  input  rst,{data_in}
  input  [{size - 1}:0] ins_valid,
  output [{size - 1}:0] ins_ready,{data_out}
  output outs_valid,
  input  outs_ready
);
  wire [{size - 1}:0] first;
{befores}
{newline.join(prefix)}
  assign first = ins_valid & ~before{stages};{data_logic}
  assign outs_valid = |ins_valid;
  assign ins_ready = outs_ready ? first : {size}'b0;
endmodule
"""


def merge(name, size, bitwidth):
    """The VHDL route's merge with its slot (merge.py, tehb = 1, the
    default): merge_notehb, then a one_slot_break_r."""
    inner_name = f"{name}_inner"
    slot_name = f"{name}_one_slot_break_r"
    deps = merge_notehb(inner_name, size, bitwidth) + \
        generate_one_slot_break_r(slot_name, {"bitwidth": bitwidth})
    data_in = f"\n  input  [{size * bitwidth - 1}:0] ins," if bitwidth else ""
    data_out = f"\n  output [{bitwidth - 1}:0] outs," if bitwidth else ""
    data_wire = f"\n  wire [{bitwidth - 1}:0] one_slot_break_r_data_in;" if bitwidth else ""
    inner_data = "\n    .ins(ins),\n    .outs(one_slot_break_r_data_in)," if bitwidth else ""
    slot_data = "\n    .ins(one_slot_break_r_data_in),\n    .outs(outs)," if bitwidth else ""
    return deps + f"""
// Module of merge
module {name}(
  input  clk,
  input  rst,{data_in}
  input  [{size - 1}:0] ins_valid,
  output [{size - 1}:0] ins_ready,{data_out}
  output outs_valid,
  input  outs_ready
);{data_wire}
  wire one_slot_break_r_pvalid;
  wire one_slot_break_r_ready;

  {inner_name} merge_ins (
    .clk(clk),
    .rst(rst),{inner_data}
    .ins_valid(ins_valid),
    .outs_ready(one_slot_break_r_ready),
    .ins_ready(ins_ready),
    .outs_valid(one_slot_break_r_pvalid)
  );

  {slot_name} one_slot_break_r (
    .clk(clk),
    .rst(rst),{slot_data}
    .ins_valid(one_slot_break_r_pvalid),
    .outs_ready(outs_ready),
    .outs_valid(outs_valid),
    .ins_ready(one_slot_break_r_ready)
  );
endmodule
"""


def fork_with_extra_signals(name, size, bitwidth, extra_signals):
    """The VHDL route's fork with extra signals (fork.py): the concat signal
    manager around a fork of the data and the extra signals."""
    width = bitwidth + sum(extra_signals.values())
    return generate_concat_signal_manager(
        name,
        [{"name": "ins", "bitwidth": bitwidth, "extra_signals": extra_signals}],
        [{"name": "outs", "bitwidth": bitwidth, "extra_signals": extra_signals,
          "size": size}],
        extra_signals,
        lambda inner_name: _generate_fork_without_extra_signals(
            inner_name, {"size": size, "bitwidth": width}))


def cond_br(name, bitwidth):
    """The VHDL route's cond_br without extra signals (cond_br.py)."""
    return _generate_cond_br_without_extra_signals(name, {"bitwidth": bitwidth})


def cond_br_with_extra_signals(name, bitwidth, extra_signals):
    """The VHDL route's cond_br with extra signals (cond_br.py): the default
    signal manager (`spec` of the outputs the OR of the inputs') around the
    cond_br without them."""
    return generate_default_signal_manager(
        name,
        [{"name": "data", "bitwidth": bitwidth, "extra_signals": extra_signals},
         {"name": "condition", "bitwidth": 1, "extra_signals": extra_signals}],
        [{"name": "trueOut", "bitwidth": bitwidth, "extra_signals": extra_signals},
         {"name": "falseOut", "bitwidth": bitwidth, "extra_signals": extra_signals}],
        extra_signals,
        lambda inner_name: cond_br(inner_name, bitwidth))
