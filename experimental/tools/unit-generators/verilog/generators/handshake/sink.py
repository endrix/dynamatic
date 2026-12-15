from generators.support.signal_manager import (
    Inner, generate_default_signal_manager, generate_concat_signal_manager,
    get_concat_extra_signals_bitwidth)
from generators.support.utils import data


def _generate_sink_without_extra_signals(name, params):
    bitwidth = params["bitwidth"]

    return _generate_sink(name, bitwidth)


def _generate_sink(name, bitwidth):

    empty_sink = f"""
// Module of sink
module {name} (
    input  clk,    
    input  rst,     
    input  ins_valid,  
    output ins_ready 
);
  assign ins_ready = 1'b1;

endmodule
"""
    non_empty_sink = f"""
// Module of sink
module {name}(
  input  clk,      
  input  rst,       
  input  [{bitwidth}-1:0] ins, 
  input  ins_valid, 
  output ins_ready 
);
  assign ins_ready = 1'b1;

endmodule

"""

    if bitwidth:
        return non_empty_sink
    else:
        return empty_sink


def generate_sink(name, params):
    """With extra signals, the unit without them in the VHDL route's signal
    manager (default, tools/unit-generators/vhdl/generators/handshake/sink.py);
    else the unit itself."""
    extra_signals = params.get("extra_signals", None)
    if extra_signals:
        return _generate_sink_signal_manager(name, params, extra_signals)
    return _generate_sink_without_extra_signals(name, params)


def _generate_sink_signal_manager(name, params, extra_signals):
    bitwidth = params["bitwidth"]
    inner = (Inner("sink", {"DATA_TYPE": bitwidth}) if bitwidth
             else Inner("sink_dataless"))
    return generate_default_signal_manager(
        name,
        [{"name": "ins", "bitwidth": bitwidth, "extra_signals": extra_signals}],
        [], extra_signals, lambda _: inner)
