from generators.support.signal_manager.utils import (
    ConcatLayout, generate_entity, create_internal_channel_decl,
    create_internal_vector_decl, generate_concat, generate_slice,
    generate_concat_and_handshake, generate_slice_and_handshake,
    generate_signal_wise_forwarding, instantiate, inner_code)
from generators.support.signal_manager import (
    Inner, generate_default_signal_manager, generate_concat_signal_manager,
    get_concat_extra_signals_bitwidth)


def generate_select(name, params):
    """With extra signals, the unit without them in the VHDL route's signal
    manager (its own, tools/unit-generators/vhdl/generators/handshake/select.py);
    else the unit itself."""
    # Maximum number of tokens that may be owed to be killed on one data input,
    # i.e., how far one data input may run ahead of the other. With 0, the
    # select waits for the condition and both data inputs (join).
    antitoken_depth = params.get("antitoken_depth", 1)
    if antitoken_depth < 0:
        raise ValueError(
            f"antitoken_depth must be non-negative, got {antitoken_depth}")
    extra_signals = params.get("extra_signals", None)
    if extra_signals:
        return _generate_select_signal_manager(name, params, extra_signals,
                                               antitoken_depth)
    bitwidth = params["bitwidth"]
    if antitoken_depth == 0:
        return _generate_join_select(name, bitwidth)
    return _generate_select(name, bitwidth, antitoken_depth)


def _generate_select(name, bitwidth, antitoken_depth):
    cnt_bitwidth = antitoken_depth.bit_length()

    selector = f"""
// Module of select
// trueValue is selected when condition = 1, falseValue when condition = 0.
// When the selector fires with one value while the token of the other value has
// not arrived yet, that token is owed to be killed when it arrives. Kills are
// owed to at most one of trueValue and falseValue at a time: a condition
// selecting a value waits at the head of the condition channel until all kills
// owed to that value are done, so the next token of that value is the one it
// selects.
//   NORMAL     : no kill owed (cnt = 0)
//   KILL_TRUE  : cnt trueValue tokens owed to be killed, falseValue may run ahead
//   KILL_FALSE : cnt falseValue tokens owed to be killed, trueValue may run ahead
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

  localparam NORMAL = 2'd0, KILL_TRUE = 2'd1, KILL_FALSE = 2'd2;

  reg [1 : 0] state = NORMAL;
  reg [{cnt_bitwidth}-1 : 0] cnt = 0;

  wire killTrueOwed, killFalseOwed, full;
  wire selTrue, selFalse, canTrue, canFalse, fireTrue, fireFalse, discardTrue, discardFalse;

  assign killTrueOwed = (state == KILL_TRUE);
  assign killFalseOwed = (state == KILL_FALSE);
  assign full = (cnt == {antitoken_depth});

  assign selTrue = condition_valid & condition;
  assign selFalse = condition_valid & !condition;

  // Select a value if its next token is not owed a kill, and if firing does not
  // add a kill to the other value when that one is full
  assign canTrue = selTrue & trueValue_valid & !killTrueOwed &
                   !(killFalseOwed & full & !falseValue_valid);
  assign canFalse = selFalse & falseValue_valid & !killFalseOwed &
                    !(killTrueOwed & full & !trueValue_valid);

  assign fireTrue = canTrue & result_ready;
  assign fireFalse = canFalse & result_ready;

  // Kill an arriving token if a kill is owed to its value, or if the other value
  // is selected in the same cycle (normal join)
  assign discardTrue = trueValue_valid & (killTrueOwed | fireFalse);
  assign discardFalse = falseValue_valid & (killFalseOwed | fireTrue);

  assign result_valid = canTrue | canFalse;
  assign trueValue_ready = !trueValue_valid | fireTrue | discardTrue;
  assign falseValue_ready = !falseValue_valid | fireFalse | discardFalse;
  assign condition_ready = !condition_valid | fireTrue | fireFalse;

  assign result = condition ? trueValue : falseValue;

  // State and counter update:
  //   - NORMAL -> KILL_TRUE with cnt = 1 when falseValue is selected and no
  //     trueValue token is present to kill in the same cycle.
  //   - KILL_TRUE: cnt + 1 when falseValue is selected and no trueValue token
  //     is present, cnt - 1 when a trueValue token is killed and falseValue is
  //     not selected, unchanged otherwise. Back to NORMAL when cnt reaches 0.
  //   - NORMAL -> KILL_FALSE and KILL_FALSE are symmetric.
  always @(posedge clk) begin
    if (rst) begin
      state <= NORMAL;
      cnt <= 0;
    end else begin
      case (state)
        NORMAL: begin
          if (fireFalse & !trueValue_valid) begin
            state <= KILL_TRUE;
            cnt <= 1;
          end else if (fireTrue & !falseValue_valid) begin
            state <= KILL_FALSE;
            cnt <= 1;
          end
        end
        KILL_TRUE: begin
          if (fireFalse & !trueValue_valid) begin
            cnt <= cnt + 1;
          end else if (!fireFalse & trueValue_valid) begin
            cnt <= cnt - 1;
            // cnt still holds the old value: the last owed token is killed
            // and cnt becomes 0 together with the move to NORMAL
            if (cnt == 1)
              state <= NORMAL;
          end
        end
        KILL_FALSE: begin
          if (fireTrue & !falseValue_valid) begin
            cnt <= cnt + 1;
          end else if (!fireTrue & falseValue_valid) begin
            cnt <= cnt - 1;
            // cnt still holds the old value: the last owed token is killed
            // and cnt becomes 0 together with the move to NORMAL
            if (cnt == 1)
              state <= NORMAL;
          end
        end
        default: begin
          state <= NORMAL;
          cnt <= 0;
        end
      endcase
    end
  end

endmodule
"""
    return selector


def _generate_join_select(name, bitwidth):
    return f"""
// Module of select with antitoken depth 0
// The selector waits for the condition and both data inputs, and consumes all
// three when the result is produced (join): no token is killed afterwards.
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

  wire allValid, fire;

  assign allValid = condition_valid & trueValue_valid & falseValue_valid;
  assign fire = allValid & result_ready;

  assign result_valid = allValid;
  assign trueValue_ready = !trueValue_valid | fire;
  assign falseValue_ready = !falseValue_valid | fire;
  assign condition_ready = !condition_valid | fire;

  assign result = condition ? trueValue : falseValue;

endmodule
"""


def _generate_select_signal_manager(name, params, extra_signals, antitoken_depth):
    """The values and their extra signals concatenated through the select
    (data/verilog/arith/select.v, `selector`); the result's extra signals the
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
    inner = Inner("selector", {"DATA_TYPE": width,
                               "ANTITOKEN_DEPTH": antitoken_depth})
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
