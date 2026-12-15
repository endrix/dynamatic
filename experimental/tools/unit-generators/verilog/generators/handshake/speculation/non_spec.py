from generators.support.signal_manager import ConcatLayout
from generators.support.signal_manager.utils import (
    generate_entity, generate_concat, generate_slice)


def generate_non_spec(name, params):
    """handshake.non_spec: a token enters speculation, marked
    non-speculative (`spec` 0). The VHDL generator's non_spec.py: the unit
    alone when `spec` is the only extra signal (always one of them), else
    the other extra signals concatenated above the data through a wider
    unit, `spec` from the unit itself."""
    bitwidth = params["bitwidth"]
    extra_signals = params["extra_signals"]
    if len(extra_signals) > 1:
        return _generate_non_spec_signal_manager(name, bitwidth, extra_signals)
    return _generate_non_spec(name, bitwidth)


def _generate_non_spec(name, bitwidth):
    data_in = f"\n  input  [{bitwidth - 1}:0] dataIn," if bitwidth else ""
    data_out = f"\n  output [{bitwidth - 1}:0] dataOut," if bitwidth else ""
    data_assign = "\n  assign dataOut = dataIn;" if bitwidth else ""
    return f"""
// Module of non_spec
module {name}(
  input  clk,
  input  rst,{data_in}
  input  dataIn_valid,
  output dataIn_ready,{data_out}
  output dataOut_valid,
  input  dataOut_ready,
  output [0:0] dataOut_spec
);{data_assign}
  assign dataOut_valid = dataIn_valid;
  assign dataIn_ready = dataOut_ready;
  assign dataOut_spec = 1'b0;
endmodule
"""


def _generate_non_spec_signal_manager(name, bitwidth, extra_signals):
    # the extra signals but spec ride above the data
    extra_signals_without_spec = dict(extra_signals)
    extra_signals_without_spec.pop("spec")
    layout = ConcatLayout(extra_signals_without_spec)
    width = bitwidth + layout.total_bitwidth

    inner_name = f"{name}_inner"
    inner = _generate_non_spec(inner_name, width)
    entity = generate_entity(name, [{
        "name": "dataIn", "bitwidth": bitwidth,
        "extra_signals": extra_signals_without_spec}], [{
            "name": "dataOut", "bitwidth": bitwidth,
            "extra_signals": extra_signals}])
    assigns = generate_concat("dataIn", bitwidth, "dataIn_concat", layout) + \
        generate_slice("dataOut_concat", "dataOut", bitwidth, layout)
    body = "\n  ".join(assigns)
    return inner + entity + f"""
  wire [{width - 1}:0] dataIn_concat, dataOut_concat;
  {body}
  {inner_name} inner (
    .clk(clk),
    .rst(rst),
    .dataIn(dataIn_concat),
    .dataIn_valid(dataIn_valid),
    .dataIn_ready(dataIn_ready),
    .dataOut(dataOut_concat),
    .dataOut_valid(dataOut_valid),
    .dataOut_ready(dataOut_ready),
    // the spec signal, the unit's own
    .dataOut_spec(dataOut_spec)
  );
endmodule
"""
