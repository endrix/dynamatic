from generators.support.signal_manager.utils import (
    ConcatLayout, generate_entity, create_internal_channel_decl,
    create_internal_vector_decl, generate_concat, generate_slice,
    generate_concat_and_handshake, generate_slice_and_handshake,
    generate_signal_wise_forwarding, instantiate, inner_code)
from generators.support.signal_manager import (
    Inner, generate_default_signal_manager, generate_concat_signal_manager,
    get_concat_extra_signals_bitwidth)
from generators.handshake.fork import generate_fork
from generators.handshake.buffers.one_slot_break_r import generate_one_slot_break_r
from generators.handshake.merge import generate_merge


def _generate_control_merge_without_extra_signals(name, params):
    # Number of data input ports
    size = params["size"]

    data_bitwidth = params["data_bitwidth"]
    index_bitwidth = params["index_bitwidth"]

    # e.g., {"tag0": 8, "spec": 1}
    extra_signals = params["extra_signals"]

    if data_bitwidth == 0:
        return _generate_control_merge_dataless(name, size, index_bitwidth)
    else:
        return _generate_control_merge(name, size, index_bitwidth, data_bitwidth)


def _generate_control_merge(name, size, data_bitwidth, index_bitwidth):
    control_merge_dataless_name = name + "_control_merge_dataless"
    control_merge_dataless = _generate_control_merge_dataless(
        control_merge_dataless_name, size, index_bitwidth)

    control_merge_body = f"""
// Module of control_merge
  module {name}(
    input  clk,
    input  rst,
    // Input Channels
    input  [{size} * ({data_bitwidth}) - 1 : 0] ins,
    input  [{size} - 1 : 0] ins_valid,
    output [{size} - 1 : 0] ins_ready,
    // Data Output Channel
    output [{data_bitwidth} - 1 : 0] outs,
    output outs_valid,
    input  outs_ready,
    // Index Output Channel
    output [{index_bitwidth} - 1 : 0] index,
    output index_valid,
    input  index_ready
  );
    wire [{index_bitwidth} - 1 : 0] index_internal;

    {control_merge_dataless_name} control (
      .clk          (clk            ),
      .rst          (rst            ),
      .ins_valid    (ins_valid      ),
      .ins_ready    (ins_ready      ),
      .outs_valid   (outs_valid     ),
      .outs_ready   (outs_ready     ),
      .index        (index_internal ),
      .index_valid  (index_valid    ),
      .index_ready  (index_ready    )
    );

    assign index = index_internal;

    assign outs = ins[index_internal * {data_bitwidth} +: {data_bitwidth}];
  endmodule

"""

    return control_merge_dataless + control_merge_body


def _generate_control_merge_dataless(name, size, index_bitwidth):

    merge_dataless_name = name + "_merge_dataless"
    merge_dataless = generate_merge(
        merge_dataless_name, {"size": size, "bitwidth": 0})

    one_slot_break_r_name = name + "_one_slot_break_r"
    one_slot_break_r = generate_one_slot_break_r(
        one_slot_break_r_name, {"bitwidth": index_bitwidth})

    fork_dataless_name = name + "_fork_dataless"
    fork_dataless = generate_fork(
        fork_dataless_name, {"size": 2, "bitwidth": 0})

    controll_merge_dataless_body = f"""
// Module of control_merge_dataless
module {name}(
  input  clk,
  input  rst,
  // Input Channels, default 2 inputs
  input  [{size} - 1 : 0] ins_valid,
  output [{size} - 1 : 0] ins_ready,  
  // Data Output Channel
  output outs_valid,
  input  outs_ready,            
  // Index output Channel
  output [{index_bitwidth} - 1 : 0] index,
  output index_valid,
  input  index_ready
);
  wire dataAvailable;
  wire readyToFork;
  wire one_slot_break_rOut_valid;
  wire one_slot_break_rOut_ready;

  reg [{index_bitwidth} - 1 : 0] index_one_slot_break_r;
  integer i;
  reg found;
  always @(ins_valid) begin
    index_one_slot_break_r = {{{index_bitwidth}{{1'b0}}}};
    found = 1'b0;

    for (i = 0; i < {size}; i = i + 1) begin
      if (!found && ins_valid[i]) begin
        index_one_slot_break_r = i[{index_bitwidth} - 1 : 0];
        found = 1'b1; // Set flag to indicate the value has been found
      end
    end
  end

  // Instantiate Merge_dataless
  {merge_dataless_name} merge_ins (
    .clk        (clk          ),
    .rst        (rst          ),
    .ins_valid  (ins_valid    ),
    .ins_ready  (ins_ready    ),
    .outs_valid (dataAvailable),
    .outs_ready (one_slot_break_rOut_ready)
  );

  // Instantiate one_slot_break_r
  {one_slot_break_r_name} one_slot_break_r (
    .clk        (clk          ),
    .rst        (rst          ),
    .ins        (index_one_slot_break_r   ),
    .ins_valid  (dataAvailable),
    .ins_ready  (one_slot_break_rOut_ready),
    .outs       (index        ),
    .outs_valid (one_slot_break_rOut_valid),
    .outs_ready (readyToFork  )
  );

  // Instantiate Fork_dataless
  {fork_dataless_name} fork_dataless (
    .clk        (clk                      ),
    .rst        (rst                      ),
    .ins_valid  (one_slot_break_rOut_valid            ),
    .ins_ready  (readyToFork              ),
    .outs_valid ({{index_valid, outs_valid}}),
    .outs_ready ({{index_ready, outs_ready}})
  );

endmodule
"""

    return merge_dataless + one_slot_break_r + fork_dataless + controll_merge_dataless_body


def generate_control_merge(name, params):
    """With extra signals, the unit without them in the VHDL route's signal
    manager (its own, tools/unit-generators/vhdl/generators/handshake/control_merge.py);
    else the unit itself."""
    extra_signals = params.get("extra_signals", None)
    if extra_signals:
        return _generate_control_merge_signal_manager(name, params, extra_signals)
    return _generate_control_merge_without_extra_signals(name, params)


def _generate_control_merge_signal_manager(name, params, extra_signals):
    """The data and the extra signals concatenated through the control
    merge; the index's extra signals 0, as the VHDL manager drives them."""
    size = params["size"]
    data_bitwidth = params["data_bitwidth"]
    index_bitwidth = params["index_bitwidth"]
    entity = generate_entity(
        name,
        [{"name": "ins", "bitwidth": data_bitwidth, "size": size,
          "extra_signals": extra_signals}],
        [{"name": "index", "bitwidth": index_bitwidth,
          "extra_signals": extra_signals},
         {"name": "outs", "bitwidth": data_bitwidth,
          "extra_signals": extra_signals}])
    layout = ConcatLayout(extra_signals)
    width = data_bitwidth + layout.total_bitwidth
    decls = create_internal_channel_decl(
        {"name": "ins_inner", "bitwidth": width, "size": size})
    decls += create_internal_channel_decl({"name": "outs_inner", "bitwidth": width})
    assigns = generate_concat_and_handshake("ins", data_bitwidth, "ins_inner", layout, size)
    assigns += generate_slice_and_handshake("outs_inner", "outs", data_bitwidth, layout)
    assigns += [f"assign index_{s} = 1'b0;" for s in extra_signals]
    inner = Inner("control_merge", {"SIZE": size, "DATA_TYPE": width,
                                    "INDEX_TYPE": index_bitwidth})
    inst = instantiate(inner, None, "inner", [
        ".ins(ins_inner)", ".ins_valid(ins_inner_valid)", ".ins_ready(ins_inner_ready)",
        ".outs(outs_inner)", ".outs_valid(outs_inner_valid)", ".outs_ready(outs_inner_ready)",
        ".index(index)", ".index_valid(index_valid)", ".index_ready(index_ready)"])
    return "\n".join([entity, "  " + "\n  ".join(decls + assigns), inst, "endmodule\n"])
