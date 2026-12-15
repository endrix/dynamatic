from generators.support.signal_manager import (
    Inner, generate_default_signal_manager, generate_concat_signal_manager,
    get_concat_extra_signals_bitwidth)
from generators.support.utils import data


def _generate_ndwire_without_extra_signals(name, params):
    bitwidth = params["bitwidth"]
    extra_signals = params.get("extra_signals", None)

    return _generate_ndwire(name, bitwidth)


def _generate_ndwire(name, params):
    bitwidth = params["bitwidth"]

    ndwire = f"""
// Module of ndwire
module ndwire(
  input  clk,
  input  rst,
  // Input channel
  input  [{bitwidth} - 1 : 0] ins,
  input  ins_valid,
  output ins_ready,
  // Output channel
  output [{bitwidth} - 1 : 0] outs,
  output outs_valid,
  input  outs_ready
);

  ndwire_dataless #(
    .SIZE({bitwidth})
  ) control (
    .clk        (clk        ),
    .rst        (rst        ),
    .ins_valid  (ins_valid  ),
    .ins_ready  (ins_ready  ),
    .outs_valid (outs_valid ),
    .outs_ready (outs_ready )
  );
  
  assign outs = ins;

endmodule
"""

    return ndwire


def generate_ndwire(name, params):
    """With extra signals, the unit without them in the VHDL route's signal
    manager (default, tools/unit-generators/vhdl/generators/handshake/ndwire.py);
    else the unit itself."""
    extra_signals = params.get("extra_signals", None)
    if extra_signals:
        return _generate_ndwire_signal_manager(name, params, extra_signals)
    return _generate_ndwire_without_extra_signals(name, params)


def _generate_ndwire_signal_manager(name, params, extra_signals):
    bitwidth = params["bitwidth"]
    inner = (Inner("ndwire", {"DATA_TYPE": bitwidth}) if bitwidth
             else Inner("ndwire_dataless"))
    return generate_default_signal_manager(
        name,
        [{"name": "ins", "bitwidth": bitwidth, "extra_signals": extra_signals}],
        [{"name": "outs", "bitwidth": bitwidth, "extra_signals": extra_signals}],
        extra_signals, lambda _: inner)
