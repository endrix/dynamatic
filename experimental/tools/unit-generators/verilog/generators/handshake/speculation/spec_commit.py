from generators.handshake.speculation.common import SpecDefect, cond_br, merge


def generate_spec_commit(name, params):
    """handshake.spec_commit: the VHDL generator's spec_commit.py. A
    non-speculative token passes; a speculative one waits for `ctrl`, which
    passes it (0) or discards it (1). Two cond_brs and a merge: `branch_in`
    splits the input on its `spec` bit, `branch_disc` sends a speculative
    token to a sink or on by `ctrl`, the merge (with its slot) joins the two
    ways."""
    bitwidth = params["bitwidth"]
    extra_signals = params["extra_signals"]
    # always holds spec
    if len(extra_signals) > 1:
        # The VHDL route's signal manager (_generate_spec_commit_signal_manager)
        # leaves the inner unit's `ctrl`, `ctrl_valid` and `ctrl_ready`
        # unconnected: GHDL refuses it ("port "ctrl" of mode IN must be
        # connected"). No behaviour to write.
        raise SpecDefect(
            f"{name}: handshake.spec_commit with extra signals other than spec "
            f"({extra_signals}): the VHDL route's signal manager does not "
            "connect ctrl to the inner unit and does not elaborate; the "
            "Verilog route follows it and builds no such unit")
    return _generate_spec_commit(name, bitwidth)


def _generate_spec_commit(name, bitwidth):
    cond_br_name = f"{name}_cond_br"
    merge_name = f"{name}_merge"
    deps = cond_br(cond_br_name, bitwidth) + merge(merge_name, 2, bitwidth)

    d = bitwidth > 0
    data_in = f"\n  input  [{bitwidth - 1}:0] ins," if d else ""
    data_out = f"\n  output [{bitwidth - 1}:0] outs," if d else ""
    wires = f"""
  wire [{bitwidth - 1}:0] branch_in_trueOut;
  wire [{bitwidth - 1}:0] branch_in_falseOut;
  wire [{bitwidth - 1}:0] branch_disc_falseOut;
  wire [{2 * bitwidth - 1}:0] merge_ins;""" if d else ""
    return deps + f"""
// Module of spec_commit
module {name}(
  input  clk,
  input  rst,{data_in}
  input  ins_valid,
  output ins_ready,
  input  [0:0] ins_spec,
  input  [0:0] ctrl,
  input  ctrl_valid,
  output ctrl_ready,{data_out}
  output outs_valid,
  input  outs_ready
);
  wire [0:0] branch_in_condition;{wires}
  wire branch_in_trueOut_valid;
  wire branch_in_trueOut_ready;
  wire branch_in_falseOut_valid;
  wire branch_in_falseOut_ready;
  wire branch_disc_falseOut_valid;
  wire branch_disc_falseOut_ready;
  wire [1:0] merge_ins_valid;
  wire [1:0] merge_ins_ready;

  assign branch_in_condition = ins_spec;

  {cond_br_name} branch_in (
    .clk(clk),
    .rst(rst),{f'''
    .data(ins),''' if d else ''}
    .data_valid(ins_valid),
    .data_ready(ins_ready),
    .condition(branch_in_condition),
    // its handshake is the data's: valid high, ready ignored
    .condition_valid(1'b1),
    .condition_ready(),{f'''
    .trueOut(branch_in_trueOut),''' if d else ''}
    .trueOut_valid(branch_in_trueOut_valid),
    .trueOut_ready(branch_in_trueOut_ready),{f'''
    .falseOut(branch_in_falseOut),''' if d else ''}
    .falseOut_valid(branch_in_falseOut_valid),
    .falseOut_ready(branch_in_falseOut_ready)
  );

  {cond_br_name} branch_disc (
    .clk(clk),
    .rst(rst),{f'''
    .data(branch_in_trueOut),''' if d else ''}
    .data_valid(branch_in_trueOut_valid),
    .data_ready(branch_in_trueOut_ready),
    .condition(ctrl),
    .condition_valid(ctrl_valid),
    .condition_ready(ctrl_ready),
    // trueOut sinks{f'''
    .trueOut(),''' if d else ''}
    .trueOut_valid(),
    .trueOut_ready(1'b1),{f'''
    .falseOut(branch_disc_falseOut),''' if d else ''}
    .falseOut_valid(branch_disc_falseOut_valid),
    .falseOut_ready(branch_disc_falseOut_ready)
  );
{f'''
  assign merge_ins = {{branch_disc_falseOut, branch_in_falseOut}};''' if d else ''}
  assign merge_ins_valid = {{branch_disc_falseOut_valid, branch_in_falseOut_valid}};
  assign branch_disc_falseOut_ready = merge_ins_ready[1];
  assign branch_in_falseOut_ready = merge_ins_ready[0];

  {merge_name} merge_out (
    .clk(clk),
    .rst(rst),{f'''
    .ins(merge_ins),''' if d else ''}
    .ins_valid(merge_ins_valid),
    .ins_ready(merge_ins_ready),{f'''
    .outs(outs),''' if d else ''}
    .outs_valid(outs_valid),
    .outs_ready(outs_ready)
  );
endmodule
"""
