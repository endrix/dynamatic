from generators.support.signal_manager import (
    Inner, generate_default_signal_manager, generate_concat_signal_manager,
    get_concat_extra_signals_bitwidth)


def _generate_constant_without_extra_signals(name, params):
    bitwidth = params["bitwidth"]
    value = params["value"]

    return _generate_constant(name, value, bitwidth)


def _generate_constant(name, value, bitwidth):

    constant = f"""
// Module of constant

module {name}(
  input                       clk,
  input                       rst,
  // Input Channel
  input                       ctrl_valid,
  output                      ctrl_ready,
  // Output Channel
  output [{bitwidth} - 1 : 0] outs,
  output                      outs_valid,
  input                       outs_ready
);
  assign outs       = {bitwidth}'b{value};
  assign outs_valid = ctrl_valid;
  assign ctrl_ready = outs_ready;

endmodule
"""
    return constant


def generate_constant(name, params):
    """With extra signals, the unit without them in the VHDL route's signal
    manager (default, tools/unit-generators/vhdl/generators/handshake/constant.py);
    else the unit itself."""
    extra_signals = params.get("extra_signals", None)
    if extra_signals:
        return _generate_constant_signal_manager(name, params, extra_signals)
    return _generate_constant_without_extra_signals(name, params)


def _generate_constant_signal_manager(name, params, extra_signals):
    bitwidth = params["bitwidth"]
    value = params["value"]
    inner = Inner("handshake_constant",
                  {"VALUE": f'"{value}"', "DATA_WIDTH": bitwidth})
    return generate_default_signal_manager(
        name,
        [{"name": "ctrl", "bitwidth": 0, "extra_signals": extra_signals}],
        [{"name": "outs", "bitwidth": bitwidth, "extra_signals": extra_signals}],
        extra_signals, lambda _: inner)
