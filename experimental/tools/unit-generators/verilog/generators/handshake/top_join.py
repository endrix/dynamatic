from generators.handshake.join import generate_join
from generators.support.signal_manager import generate_default_signal_manager


def generate_top_join(name, params):
    """handshake.join with extra signals (the VHDL generator's top_join.py):
    the join of SIZE controls, their extra signals forwarded by the default
    signal manager; without extra signals the join itself, with clk and
    rst."""
    size = params["size"]
    extra_signals = params.get("extra_signals", None)
    if extra_signals:
        return generate_default_signal_manager(
            name,
            [{"name": "ins", "bitwidth": 0, "extra_signals": extra_signals,
              "size": size}],
            [{"name": "outs", "bitwidth": 0, "extra_signals": extra_signals}],
            extra_signals,
            lambda inner_name: _generate_top_join(inner_name, size))
    return _generate_top_join(name, size)


def _generate_top_join(name, size):
    join_name = f"{name}_join"
    return generate_join(join_name, {"size": size}) + f"""
// Module of top_join
module {name}(
  input  clk,
  input  rst,
  input  [{size - 1}:0] ins_valid,
  output [{size - 1}:0] ins_ready,
  output outs_valid,
  input  outs_ready
);
  {join_name} join_inputs (
    .ins_valid  (ins_valid),
    .outs_ready (outs_ready),
    .ins_ready  (ins_ready),
    .outs_valid (outs_valid)
  );
endmodule
"""
