from generators.support.signal_manager import generate_spec_units_signal_manager


def generate_spec_save_commit(name, params):
    """handshake.spec_save_commit: the VHDL generator's spec_save_commit.py,
    signal for signal. A FIFO of FIFO_DEPTH tokens with three pointers
    (`Tail` where an input is written, `Curr` the next to issue
    speculatively, `Head` the oldest kept), driven by the speculator's two
    control channels: `ctrl_issue` (DO_SPEC, RESEND, NO_CMP) and
    `ctrl_history` (RESOLVE, RESEND, NO_CMP); a code 3 is DO_SPEC on the
    first and RESOLVE on the second (spec_types' slv_to_*_ctrl). With extra
    signals other than `spec`, the spec_units signal manager: they ride
    above the data through a wider unit, the controls as they are."""
    bitwidth = params["bitwidth"]
    fifo_depth = params["fifo_depth"]
    extra_signals = params["extra_signals"]
    if len(extra_signals) > 1:
        return _generate_spec_save_commit_signal_manager(
            name, bitwidth, fifo_depth, extra_signals)
    return _generate_spec_save_commit(name, bitwidth, fifo_depth)


def _generate_spec_save_commit(name, bitwidth, fifo_depth):
    depth = int(fifo_depth)
    if depth < 1:
        raise ValueError(f"{name}: a save-commit of {depth} slots")
    # the pointers (VHDL: natural range 0 to FIFO_DEPTH - 1)
    pw = max(1, (depth - 1).bit_length())
    d = bitwidth > 0
    data_in = f"\n  input  [{bitwidth - 1}:0] ins," if d else ""
    data_out = f"\n  output reg [{bitwidth - 1}:0] outs," if d else ""
    memory = f"""
  reg [{bitwidth - 1}:0] Memory [0:{depth - 1}];""" if d else ""

    def out(expr):
        return f"\n        outs = {expr};" if d else ""

    fifo_proc = f"""
  always @(posedge clk) begin
    if (rst) begin
    end else if (TailEn) begin
      Memory[Tail] <= ins;
    end
  end
""" if d else ""

    return f"""
// Module of spec_save_commit
module {name}(
  input  clk,
  input  rst,{data_in}
  input  ins_valid,
  input  [0:0] ins_spec,
  input  [1:0] ctrl_issue,
  input  ctrl_issue_valid,
  output reg ctrl_issue_ready,
  input  [1:0] ctrl_history,
  input  ctrl_history_valid,
  output reg ctrl_history_ready,
  input  outs_ready,{data_out}
  output reg outs_valid,
  output reg [0:0] outs_spec,
  output ins_ready
);
  reg  HeadEn;
  wire TailEn;
  reg  CurrEn;

  reg [{pw - 1}:0] Tail;
  reg [{pw - 1}:0] Head;
  reg [{pw - 1}:0] Curr;

  reg CurrEmpty;
  reg Empty;
  reg Full;{memory}

  reg  misspec_recovery_bit;
  wire leaving_recovery;
  wire no_unkilled_mispreds;

  // spec_types' decoders: "00", "01", "10", and "11" as the first code
  wire issue_code_do_spec   = (ctrl_issue == 2'b00) | (ctrl_issue == 2'b11);
  wire issue_code_resend    = (ctrl_issue == 2'b01);
  wire issue_code_no_cmp    = (ctrl_issue == 2'b10);
  wire history_code_resolve = (ctrl_history == 2'b00) | (ctrl_history == 2'b11);
  wire history_code_resend  = (ctrl_history == 2'b01);
  wire history_code_no_cmp  = (ctrl_history == 2'b10);

  wire issue_is_do_spec = issue_code_do_spec & ctrl_issue_valid;
  wire issue_is_resend  = issue_code_resend & ctrl_issue_valid;
  wire issue_is_no_cmp  = issue_code_no_cmp & ctrl_issue_valid;

  wire resolve_is_resolve = history_code_resolve & ctrl_history_valid;
  wire resolve_is_resend  = history_code_resend & ctrl_history_valid;
  wire resolve_is_no_cmp  = history_code_no_cmp & ctrl_history_valid;

  wire do_spec        = no_unkilled_mispreds & issue_is_do_spec;
  wire do_cmp_correct = no_unkilled_mispreds & resolve_is_resolve;
  wire do_resend      = issue_is_resend & resolve_is_resend;
  wire do_no_cmp      = no_unkilled_mispreds & issue_is_no_cmp & resolve_is_no_cmp;

  // the arrival of a non-spec value tells us all misspec values are killed
  assign leaving_recovery = misspec_recovery_bit & ~ins_spec[0] & ins_valid;

  // save controls are accepted when the next cycle is not misspec recovery
  assign no_unkilled_mispreds = ~misspec_recovery_bit | leaving_recovery;

  // the oldest token can be re-issued: the resend is accepted
  wire resend_accept = do_resend & outs_ready;

  // a spec input during misspec recovery (or about to be) is dropped
  wire drop_spec_ins = (do_resend | misspec_recovery_bit) & ins_spec[0];

  assign ins_ready = drop_spec_ins | ~Full;

  // every token through the save-commit is written, but a dropped one
  assign TailEn = ins_valid & ins_ready & ~drop_spec_ins;

  always @(*) begin
    // defaults
    HeadEn = 1'b0;
    CurrEn = 1'b0;
    outs_valid = 1'b0;{out("Memory[Head]")}
    outs_spec = 1'b0;
    ctrl_issue_ready = 1'b0;
    ctrl_history_ready = 1'b0;

    // speculate
    if (do_spec) begin
      outs_spec = 1'b1;
      // nothing unsent: the input it is
      if (CurrEmpty) begin
        if (ins_valid && !Full) begin
          ctrl_issue_ready = outs_ready;
          CurrEn = outs_ready;
          outs_valid = 1'b1;{out("ins")}
        end
      end else begin
        ctrl_issue_ready = outs_ready;
        CurrEn = outs_ready;
        outs_valid = 1'b1;{out("Memory[Curr]")}
      end
    end

    // speculation resolved correct: discard the oldest
    if (do_cmp_correct) begin
      ctrl_history_ready = 1'b1;
      HeadEn = 1'b1;
    end

    // resend the oldest to recover from misspeculation
    if (do_resend) begin
      ctrl_issue_ready = outs_ready;
      ctrl_history_ready = outs_ready;
      outs_valid = 1'b1;{out("Memory[Head]")}
    end

    // the input non-speculatively
    if (do_no_cmp) begin
      if (Empty) begin
        if (ins_valid) begin
          ctrl_issue_ready = outs_ready;
          ctrl_history_ready = outs_ready;
          CurrEn = outs_ready;
          HeadEn = outs_ready;
          outs_valid = 1'b1;{out("ins")}
        end
      end else begin
        ctrl_issue_ready = outs_ready;
        ctrl_history_ready = outs_ready;
        CurrEn = outs_ready;
        HeadEn = outs_ready;
        outs_valid = 1'b1;{out("Memory[Head]")}
      end
    end
  end

  always @(posedge clk) begin
    if (rst) begin
      misspec_recovery_bit <= 1'b0;
    end else if (resend_accept) begin
      misspec_recovery_bit <= 1'b1;
    end else if (leaving_recovery) begin
      misspec_recovery_bit <= 1'b0;
    end
  end
{fifo_proc}
  always @(posedge clk) begin
    if (rst || resend_accept) begin
      Tail <= 0;
    end else if (TailEn) begin
      Tail <= (Tail + 1) % {depth};
    end
  end

  always @(posedge clk) begin
    if (rst || resend_accept) begin
      Head <= 0;
    end else if (HeadEn) begin
      Head <= (Head + 1) % {depth};
    end
  end

  always @(posedge clk) begin
    if (rst || resend_accept) begin
      Curr <= 0;
    end else if (CurrEn) begin
      Curr <= (Curr + 1) % {depth};
    end
  end

  always @(posedge clk) begin
    if (rst || resend_accept) begin
      Full <= 1'b0;
    end else if (TailEn && !HeadEn) begin
      if ((Tail + 2) % {depth} == Head)
        Full <= 1'b1;
    end else if (!TailEn && HeadEn) begin
      Full <= 1'b0;
    end
  end

  always @(posedge clk) begin
    if (rst || resend_accept) begin
      Empty <= 1'b1;
    end else if (!TailEn && HeadEn) begin
      if ((Head + 1) % {depth} == Tail)
        Empty <= 1'b1;
    end else if (TailEn && !HeadEn) begin
      Empty <= 1'b0;
    end
  end

  always @(posedge clk) begin
    if (rst || resend_accept) begin
      CurrEmpty <= 1'b1;
    end else if (!TailEn && CurrEn) begin
      if ((Curr + 1) % {depth} == Tail)
        CurrEmpty <= 1'b1;
    end else if (TailEn && !CurrEn) begin
      CurrEmpty <= 1'b0;
    end
  end
endmodule
"""


def _generate_spec_save_commit_signal_manager(name, bitwidth, fifo_depth, extra_signals):
    extra_signals_without_spec = dict(extra_signals)
    extra_signals_without_spec.pop("spec")
    extra_signals_bitwidth = sum(extra_signals.values())
    return generate_spec_units_signal_manager(
        name,
        [{"name": "ins", "bitwidth": bitwidth, "extra_signals": extra_signals},
         {"name": "ctrl_issue", "bitwidth": 2},
         {"name": "ctrl_history", "bitwidth": 2}],
        [{"name": "outs", "bitwidth": bitwidth, "extra_signals": extra_signals}],
        extra_signals_without_spec,
        ["ctrl_issue", "ctrl_history"],
        lambda inner_name: _generate_spec_save_commit(
            inner_name, bitwidth + extra_signals_bitwidth - 1, fifo_depth))
