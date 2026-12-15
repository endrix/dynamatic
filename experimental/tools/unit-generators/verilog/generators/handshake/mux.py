from generators.support.signal_manager.utils import (
    ConcatLayout, generate_entity, create_internal_channel_decl,
    create_internal_vector_decl, generate_concat, generate_slice,
    generate_concat_and_handshake, generate_slice_and_handshake,
    generate_signal_wise_forwarding, instantiate, inner_code)
from generators.support.signal_manager import (
    Inner, generate_default_signal_manager, generate_concat_signal_manager,
    get_concat_extra_signals_bitwidth)


def _generate_mux_without_extra_signals(name, params):
    # Number of data input ports
    size = params["size"]

    data_bitwidth = params["data_bitwidth"]
    index_bitwidth = params["index_bitwidth"]

    if data_bitwidth == 0:
        return _generate_mux_dataless(name, size, index_bitwidth)
    else:
        return _generate_mux(name, size, index_bitwidth, data_bitwidth)


def _generate_mux(name, size, index_bitwidth, data_bitwidth):

    _mux_dataless = f"""
// Module of smux
module {name}(
  input  clk,
  input  rst,
  // Data input channels
  input  [({size} * {data_bitwidth}) - 1 : 0] ins, 
  input  [{size} - 1 : 0] ins_valid,
  output reg [{size} - 1 : 0] ins_ready,
  // Index input channel
  input  [{index_bitwidth} - 1 : 0] index,
  input  index_valid,
  output index_ready,
  // Output channel
  output [{data_bitwidth} - 1 : 0] outs,
  output outs_valid,
  input  outs_ready
);
  reg [{data_bitwidth} - 1 : 0] selectedData;
  reg selectedData_valid;

  integer i;
  always @(*) begin
    if(rst) begin
      selectedData_valid = 0;
      for (i = {data_bitwidth} - 1; i >= 0; i = i - 1) begin
        selectedData[i] = 0;
      end
      for (i = {size} - 1; i >= 0; i = i - 1) begin
        ins_ready[i] = 0;
      end
    end else begin
      selectedData = ins[0 * {data_bitwidth} +: {data_bitwidth}];
      selectedData_valid = 0;

      for (i = {size} - 1; i >= 0; i = i - 1) begin
        if (((i[{index_bitwidth} - 1 : 0] == index) & index_valid & outs_ready & ins_valid[i]) | ~ins_valid[i]) begin
          ins_ready[i] = 1;
        end else begin
          ins_ready[i] = 0;
        end

        if (index == i[{index_bitwidth} - 1 : 0] && index_valid && ins_valid[i]) begin
          selectedData = ins[i * {data_bitwidth} +: {data_bitwidth}];
          selectedData_valid = 1;
        end
      end
    end 

  end

  assign index_ready = ~index_valid | (selectedData_valid & outs_ready);
  assign outs = selectedData;
  assign outs_valid = selectedData_valid;

endmodule
"""
    return _mux_dataless


def _generate_mux_dataless(name, size, index_bitwidth):

    _mux_dataless = f"""
// Module of_mux_dataless
module {name}(
  input  clk,
  input  rst,
  // Data input channels
  input  [{size} - 1 : 0] ins_valid,
  output reg [{size} - 1 : 0] ins_ready,
  // Index input channel
  input  [{index_bitwidth} - 1 : 0] index,
  input  index_valid,
  output index_ready,
  // Output channel
  output outs_valid,
  input  outs_ready
);
  reg selectedData_valid;
  integer i;

  always @(*) begin
    selectedData_valid = 0;

    for (i = {size} - 1; i >= 0 ; i = i - 1) begin
      if (((i[{index_bitwidth} - 1 : 0] == index) & index_valid & ins_valid[i] & outs_ready) | ~ins_valid[i])
        ins_ready[i] = 1;
      else
        ins_ready[i] = 0;

      if (index == i[{index_bitwidth} - 1 : 0] && index_valid && ins_valid[i]) begin
        selectedData_valid = 1;
      end    
    end
  end

  assign outs_valid = selectedData_valid;
  assign index_ready = ~index_valid | (selectedData_valid & outs_ready);

endmodule
"""

    return _mux_dataless


def generate_mux(name, params):
    """With extra signals, the unit without them in the VHDL route's signal
    manager (its own, tools/unit-generators/vhdl/generators/handshake/mux.py);
    else the unit itself."""
    extra_signals = params.get("extra_signals", None)
    if extra_signals:
        return _generate_mux_signal_manager(name, params, extra_signals)
    return _generate_mux_without_extra_signals(name, params)


def _generate_mux_signal_manager(name, params, extra_signals):
    """The data and the extra signals concatenated through the mux (its
    output slot kept: tehb 1); the output's extra signals the forwarding of
    the index's and the chosen input's."""
    size = params["size"]
    data_bitwidth = params["data_bitwidth"]
    index_bitwidth = params["index_bitwidth"]
    if not params.get("tehb", 1):
        raise ValueError(
            "mux: tehb=0 is not written for a channel with extra signals")
    entity = generate_entity(
        name,
        [{"name": "ins", "bitwidth": data_bitwidth, "size": size,
          "extra_signals": extra_signals},
         {"name": "index", "bitwidth": index_bitwidth,
          "extra_signals": extra_signals}],
        [{"name": "outs", "bitwidth": data_bitwidth,
          "extra_signals": extra_signals}])
    layout = ConcatLayout(extra_signals)
    width = data_bitwidth + layout.total_bitwidth
    decls = create_internal_channel_decl(
        {"name": "ins_inner", "bitwidth": width, "size": size})
    decls += create_internal_channel_decl(
        {"name": "outs_inner_concat", "bitwidth": width})
    decls += create_internal_channel_decl(
        {"name": "outs_inner", "bitwidth": data_bitwidth,
         "extra_signals": layout.extra_signals})
    assigns = generate_concat_and_handshake("ins", data_bitwidth, "ins_inner", layout, size)
    assigns += generate_slice_and_handshake("outs_inner_concat", "outs_inner",
                                            data_bitwidth, layout)
    for s in extra_signals:
        assigns += generate_signal_wise_forwarding(["index", "outs_inner"], ["outs"], s)
    if data_bitwidth:
        assigns.append("assign outs = outs_inner;")
    assigns += ["assign outs_valid = outs_inner_valid;",
                "assign outs_inner_ready = outs_ready;"]
    inner = Inner("handshake_mux", {"SIZE": size, "DATA_TYPE": width,
                                    "SELECT_TYPE": index_bitwidth, "TEHB": 1})
    inst = instantiate(inner, None, "inner", [
        ".ins(ins_inner)", ".ins_valid(ins_inner_valid)", ".ins_ready(ins_inner_ready)",
        ".index(index)", ".index_valid(index_valid)", ".index_ready(index_ready)",
        ".outs(outs_inner_concat)", ".outs_valid(outs_inner_concat_valid)",
        ".outs_ready(outs_inner_concat_ready)"])
    return "\n".join([entity, "  " + "\n  ".join(decls + assigns), inst, "endmodule\n"])
