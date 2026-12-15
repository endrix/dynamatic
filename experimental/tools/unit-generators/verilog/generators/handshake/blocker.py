from generators.handshake.join import generate_join
from generators.support.signal_manager import generate_default_signal_manager


def generate_blocker(name, params):
    """The first input's data, passed when every input is valid: a join of
    the SIZE inputs whose output carries input 0 (the VHDL generator's
    blocker.py; with extra signals, its default signal manager)."""
    size = params["size"]
    bitwidth = params["bitwidth"]
    extra_signals = params.get("extra_signals", None)
    if extra_signals:
        return generate_default_signal_manager(
            name,
            [{"name": "ins", "bitwidth": bitwidth, "extra_signals": extra_signals,
              "size": size}],
            [{"name": "outs", "bitwidth": bitwidth, "extra_signals": extra_signals}],
            extra_signals,
            lambda inner_name: _generate_blocker(inner_name, size, bitwidth))
    return _generate_blocker(name, size, bitwidth)


def _generate_blocker(name, size, bitwidth):
    join_name = f"{name}_join"
    return generate_join(join_name, {"size": size}) + f"""
// Module of blocker
module {name}(
  input  clk,
  input  rst,
  // input channels
  input  [{size * bitwidth - 1}:0] ins,
  input  [{size - 1}:0] ins_valid,
  output [{size - 1}:0] ins_ready,
  // output channel
  output [{bitwidth - 1}:0] outs,
  output outs_valid,
  input  outs_ready
);
  {join_name} join_inputs (
    .ins_valid  (ins_valid),
    .outs_ready (outs_ready),
    .ins_ready  (ins_ready),
    .outs_valid (outs_valid)
  );
  assign outs = ins[{bitwidth - 1}:0];
endmodule
"""
