from generators.handshake.speculation.common import SpecDefect, cond_br_with_extra_signals


def generate_speculating_branch(name, params):
    """handshake.speculating_branch: the VHDL generator's
    speculating_branch.py. A cond_br of `data` whose condition is the `spec`
    bit of `spec_tag_data` (its data unused), the cond_br with `spec`
    (default signal manager); the outputs carry no extra signal."""
    data_bitwidth = params["data_bitwidth"]
    spec_tag_bitwidth = params["spec_tag_bitwidth"]
    extra_signals = params["extra_signals"]
    # always holds spec
    if len(extra_signals) > 1:
        # The VHDL route's signal manager maps the inner unit's outputs to
        # signals it never declares (trueOut_inner, trueOut_inner_valid, ...):
        # GHDL refuses it ("no declaration for "trueout_inner"").
        raise SpecDefect(
            f"{name}: handshake.speculating_branch with extra signals other "
            f"than spec ({extra_signals}): the VHDL route's signal manager "
            "connects undeclared signals and does not elaborate; the Verilog "
            "route follows it and builds no such unit")
    return _generate_speculating_branch(name, data_bitwidth, spec_tag_bitwidth)


def _generate_speculating_branch(name, data_bitwidth, spec_tag_bitwidth):
    inner_name = f"{name}_inner"
    deps = cond_br_with_extra_signals(inner_name, data_bitwidth, {"spec": 1})
    d = data_bitwidth > 0
    data_in = f"\n  input  [{data_bitwidth - 1}:0] data," if d else ""
    tag_in = f"\n  input  [{spec_tag_bitwidth - 1}:0] spec_tag_data," if spec_tag_bitwidth else ""
    true_out = f"\n  output [{data_bitwidth - 1}:0] trueOut," if d else ""
    false_out = f"\n  output [{data_bitwidth - 1}:0] falseOut," if d else ""
    return deps + f"""
// Module of speculating_branch
module {name}(
  input  clk,
  input  rst,
  // data input channel{data_in}
  input  data_valid,
  input  [0:0] data_spec,
  output data_ready,
  // spec_tag_data, its spec bit the condition{tag_in}
  input  spec_tag_data_valid,
  input  [0:0] spec_tag_data_spec,
  output spec_tag_data_ready,
  // true output channel{true_out}
  output trueOut_valid,
  input  trueOut_ready,
  // false output channel{false_out}
  output falseOut_valid,
  input  falseOut_ready
);
  wire [0:0] cond_br_condition;

  assign cond_br_condition = spec_tag_data_spec;
  {inner_name} cond_br (
    .clk(clk),
    .rst(rst),{f'''
    .data(data),''' if d else ''}
    .data_valid(data_valid),
    .data_spec(data_spec),
    .data_ready(data_ready),
    .condition(cond_br_condition),
    .condition_valid(spec_tag_data_valid),
    .condition_spec(data_spec),
    .condition_ready(spec_tag_data_ready),{f'''
    .trueOut(trueOut),''' if d else ''}
    .trueOut_valid(trueOut_valid),
    .trueOut_spec(),
    .trueOut_ready(trueOut_ready),{f'''
    .falseOut(falseOut),''' if d else ''}
    .falseOut_valid(falseOut_valid),
    .falseOut_spec(),
    .falseOut_ready(falseOut_ready)
  );
endmodule
"""
