from generators.support.signal_manager.utils import (
    ConcatLayout, generate_entity, create_internal_channel_decl,
    create_internal_vector_decl, generate_concat, generate_slice,
    generate_concat_and_handshake, generate_slice_and_handshake,
    generate_signal_wise_forwarding, instantiate, inner_code)
from generators.support.signal_manager import (
    Inner, generate_default_signal_manager, generate_concat_signal_manager,
    get_concat_extra_signals_bitwidth)


def _generate_select_without_extra_signals(name, params):
    bitwidth = params["bitwidth"]
    return _generate_select(name, bitwidth)


def _generate_select(name, bitwidth):

    antitoken_module_name = name + "_antitokens"

    antitokens = f"""
// Module of {antitoken_module_name} - Antitoken generation logic for handshake select
module {antitoken_module_name} (
  // inputs
  input  clk,
  input  reset,
  input  pvalid1,
  input  pvalid0,
  input  generate_at1,
  input  generate_at0,
  // outputs
  output  kill1,
  output  kill0,
  output  stop_valid
);

  wire reg_in0;
  wire reg_in1;
  reg reg_out0 = 1'b0;
  reg reg_out1 = 1'b0;

  always @(posedge clk) begin
    if (reset) begin
      reg_out0 <= 1'b0;
      reg_out1 <= 1'b0;
    end else begin
      reg_out0 <= reg_in0;
      reg_out1 <= reg_in1;
    end
  end

  assign reg_in0 = !pvalid0 & (generate_at0 | reg_out0);
  assign reg_in1 = !pvalid1 & (generate_at1 | reg_out1);

  assign stop_valid = reg_out0 | reg_out1;

  assign kill0 = generate_at0 | reg_out0;
  assign kill1 = generate_at1 | reg_out1;

endmodule
"""

    selector = f"""
// Module of select
module {name}(
  // inputs
  input  clk,
  input  rst,
  input  condition,
  input  condition_valid,
  input  [{bitwidth}-1 : 0] trueValue,
  input  trueValue_valid,
  input  [{bitwidth}-1 : 0] falseValue,
  input  falseValue_valid,
  input  result_ready,
  // outputs
  output  [{bitwidth}-1 : 0] result,
  output  result_valid,
  output  condition_ready,
  output  trueValue_ready,
  output  falseValue_ready
);

  wire ee, validInternal, kill0, kill1, antitokenStop, g0, g1;

  // condition and one input
  assign ee = condition_valid & ( ( !condition & falseValue_valid) | (condition & trueValue_valid) );
  // propagate ee if not stopped antitoken
  assign validInternal = ee & !antitokenStop;

  assign g0 = !trueValue_valid & validInternal & result_ready;
  assign g1 = !falseValue_valid & validInternal & result_ready;

  assign result_valid = validInternal;
  assign trueValue_ready = (validInternal & result_ready) | kill0; // normal join or antitoken
  assign falseValue_ready = (validInternal & result_ready) | kill1; // normal join or antitoken
  assign condition_ready = (validInternal & result_ready); // normal join

  assign result = condition ? trueValue : falseValue;

  {antitoken_module_name} antitokens (
    .clk(clk),
    .reset(rst),
    .pvalid0(trueValue_valid),
    .pvalid1(falseValue_valid),
    .generate_at0(g0),
    .generate_at1(g1),
    .kill0(kill0),
    .kill1(kill1),
    .stop_valid(antitokenStop)
  );

endmodule
"""
    return antitokens + selector


def generate_select(name, params):
    """With extra signals, the unit without them in the VHDL route's signal
    manager (its own, tools/unit-generators/vhdl/generators/handshake/select.py);
    else the unit itself."""
    extra_signals = params.get("extra_signals", None)
    if extra_signals:
        return _generate_select_signal_manager(name, params, extra_signals)
    return _generate_select_without_extra_signals(name, params)


def _generate_select_signal_manager(name, params, extra_signals):
    """The values and their extra signals concatenated through the select
    (the antitoken one, `selector`); the result's extra signals the
    forwarding of the condition's and the chosen value's."""
    bitwidth = params["bitwidth"]
    layout = ConcatLayout(extra_signals)
    width = bitwidth + layout.total_bitwidth
    entity = generate_entity(
        name,
        [{"name": "condition", "bitwidth": 1, "extra_signals": extra_signals},
         {"name": "trueValue", "bitwidth": bitwidth, "extra_signals": extra_signals},
         {"name": "falseValue", "bitwidth": bitwidth, "extra_signals": extra_signals}],
        [{"name": "result", "bitwidth": bitwidth, "extra_signals": extra_signals}])
    decls = create_internal_channel_decl({"name": "trueValue_inner", "bitwidth": width})
    decls += create_internal_channel_decl({"name": "falseValue_inner", "bitwidth": width})
    decls += create_internal_channel_decl({"name": "result_inner_concat", "bitwidth": width})
    decls += create_internal_channel_decl(
        {"name": "result_inner", "bitwidth": bitwidth,
         "extra_signals": layout.extra_signals})
    assigns = generate_concat_and_handshake("trueValue", bitwidth, "trueValue_inner", layout)
    assigns += generate_concat_and_handshake("falseValue", bitwidth, "falseValue_inner", layout)
    assigns += generate_slice_and_handshake("result_inner_concat", "result_inner",
                                            bitwidth, layout)
    for s in extra_signals:
        assigns += generate_signal_wise_forwarding(["condition", "result_inner"], ["result"], s)
    assigns += ["assign result = result_inner;",
                "assign result_valid = result_inner_valid;",
                "assign result_inner_ready = result_ready;"]
    inner = Inner("selector", {"DATA_TYPE": width})
    inst = instantiate(inner, None, "inner", [
        ".condition(condition)", ".condition_valid(condition_valid)",
        ".condition_ready(condition_ready)",
        ".trueValue(trueValue_inner)", ".trueValue_valid(trueValue_inner_valid)",
        ".trueValue_ready(trueValue_inner_ready)",
        ".falseValue(falseValue_inner)", ".falseValue_valid(falseValue_inner_valid)",
        ".falseValue_ready(falseValue_inner_ready)",
        ".result(result_inner_concat)", ".result_valid(result_inner_concat_valid)",
        ".result_ready(result_inner_concat_ready)"])
    return "\n".join([entity, "  " + "\n  ".join(decls + assigns), inst, "endmodule\n"])
