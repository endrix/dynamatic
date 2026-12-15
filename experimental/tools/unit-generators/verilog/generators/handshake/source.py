from generators.support.signal_manager import (
    Inner, generate_default_signal_manager, generate_concat_signal_manager,
    get_concat_extra_signals_bitwidth)


def _generate_source_without_extra_signals(name, params):
    extra_signals = params.get("extra_signals", None)

    return _generate_source(name)


def _generate_source(name):
    return f"""
// Module of source
module {name} (
  input  clk,        
  input  rst,        
  input  outs_ready, 
  output outs_valid 
);
  assign outs_valid = 1;

endmodule

"""


def generate_source(name, params):
    """With extra signals, the unit without them in the VHDL route's signal
    manager (default, tools/unit-generators/vhdl/generators/handshake/source.py);
    else the unit itself."""
    extra_signals = params.get("extra_signals", None)
    if extra_signals:
        return _generate_source_signal_manager(name, params, extra_signals)
    return _generate_source_without_extra_signals(name, params)


def _generate_source_signal_manager(name, params, extra_signals):
    return generate_default_signal_manager(
        name, [],
        [{"name": "outs", "bitwidth": 0, "extra_signals": extra_signals}],
        extra_signals, lambda _: Inner("source"))
