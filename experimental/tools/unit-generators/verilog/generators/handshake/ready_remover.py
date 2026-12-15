from generators.support.signal_manager import (
    Inner, generate_default_signal_manager, generate_concat_signal_manager,
    get_concat_extra_signals_bitwidth)
from generators.support.utils import data


def _generate_ready_remover_without_extra_signals(name, params):
    bitwidth = params["bitwidth"]
    extra_signals = params["extra_signals"]

    def generate_inner(name): return _generate_ready_remover(name, bitwidth)
    def generate(): return generate_inner(name)

    if extra_signals:
        assert False, "Extra signal is not currently supported in ready_remover!"
    else:
        return generate()


def _generate_ready_remover(name, bitwidth):
    potential_input = f"input [{bitwidth} - 1 : 0] ins,"
    potential_output = f"output [{bitwidth} - 1 : 0] outs,"
    potential_assignment = "assign outs = ins;"

    return f"""
module {name} (
    input clk,
    input rst,
    {data(potential_input, bitwidth)}
    input ins_valid,
    input outs_ready,
    {data(potential_output, bitwidth)}
    output outs_valid,
    output ins_ready
);
  {data(potential_assignment, bitwidth)}
  assign outs_valid = ins_valid;
  assign ins_ready = 1'b1;
endmodule
"""


def generate_ready_remover(name, params):
    """With extra signals, the unit without them in the VHDL route's signal
    manager (default, tools/unit-generators/vhdl/generators/handshake/ready_remover.py);
    else the unit itself."""
    extra_signals = params.get("extra_signals", None)
    if extra_signals:
        return _generate_ready_remover_signal_manager(name, params, extra_signals)
    return _generate_ready_remover_without_extra_signals(name, params)


def _generate_ready_remover_signal_manager(name, params, extra_signals):
    bitwidth = params["bitwidth"]
    return generate_default_signal_manager(
        name,
        [{"name": "ins", "bitwidth": bitwidth, "extra_signals": extra_signals}],
        [{"name": "outs", "bitwidth": bitwidth, "extra_signals": extra_signals}],
        extra_signals,
        lambda inner_name: _generate_ready_remover(inner_name, bitwidth))
