from generators.handshake.lazy_fork import generate_lazy_fork
from generators.handshake.speculation.common import SpecDefect, fork_with_extra_signals

# spec_types' State_type, in GHDL's encoding (declaration order)
IDLE, KILL, KILL_ONLY_DATA = "2'd0", "2'd1", "2'd2"


def generate_speculator(name, params):
    """handshake.speculator: the central control unit of the speculative
    circuit, the VHDL generator's speculator.py signal for signal: the data
    fork, the specGen core (specFSM and specFSMOutputs), the predictor, the
    prediction FIFO (predFifo), four lazy forks of the core's events, and
    four decoders of the outputs (data, ctrl_issue, ctrl_history,
    ctrl_commit)."""
    bitwidth = params["bitwidth"]
    fifo_depth = params["fifo_depth"]
    extra_signals = params["extra_signals"]
    if len(extra_signals) > 1:
        # The VHDL route's spec_units signal manager slices the control
        # outputs (ctrl_issue, ctrl_history, ctrl_commit) as data channels:
        # it drives ctrl_issue_tag, ctrl_issue_spec, ... that the entity does
        # not declare, and maps a trigger_concat the inner unit has no port
        # for. GHDL refuses it ("no declaration for "ctrl_issue_tag"").
        raise SpecDefect(
            f"{name}: handshake.speculator with extra signals other than spec "
            f"({extra_signals}): the VHDL route's signal manager drives "
            "undeclared control-output signals and does not elaborate; the "
            "Verilog route follows it and builds no such unit")
    return _generate_speculator(name, bitwidth, fifo_depth)


def _generate_specGen_core(name, bitwidth):
    specFSM_name = f"{name}_specFSM"
    specFSMOutputs_name = f"{name}_specFSMOutputs"
    bw = bitwidth

    specFSM = f"""
// Module of specFSM
module {specFSM_name}(
  input  clk,
  input  rst,
  input  data_in_valid,
  input  [0:0] is_data_in_spec,
  input  pred_hist_in_valid,
  input  new_pred_valid,
  input  [0:0] new_pred_spec,
  input  misspec_detected,
  output reg [1:0] state
);
  reg [1:0] next_state;

  // the prediction history is empty: required to speculate again
  wire no_pred_history = ~pred_hist_in_valid;
  // a non-speculative trigger: required to speculate again
  wire nonspec_trigger_arrived = new_pred_valid & (new_pred_spec == 1'b0);
  // speculating again: the history empty and a non-spec trigger
  wire ready_to_re_speculate = no_pred_history & nonspec_trigger_arrived;
  // the input data is non-speculative
  wire nonspec_data_arrived = data_in_valid & (is_data_in_spec == 1'b0);

  always @(posedge clk) begin
    if (rst)
      state <= {IDLE};
    else
      state <= next_state;
  end

  always @(*) begin
    next_state = state;
    case (state)
      // speculating
      {IDLE}: begin
        // real data that does not match the prediction: killing
        if (misspec_detected)
          next_state = {KILL};
      end
      // recovering from mis-prediction, not speculating yet
      {KILL}: begin
        if (ready_to_re_speculate) begin
          if (nonspec_data_arrived)
            next_state = {IDLE};
          else
            next_state = {KILL_ONLY_DATA};
        end
      end
      // speculating and recovering
      {KILL_ONLY_DATA}: begin
        if (nonspec_data_arrived)
          next_state = {IDLE};
      end
      default: ;
    endcase
  end
endmodule
"""

    specFSMOutputs = f"""
// Module of specFSMOutputs
module {specFSMOutputs_name}(
  input  clk,
  input  rst,
  input  [1:0] state,
  input  [{bw - 1}:0] data_in,
  input  data_in_valid,
  input  [0:0] is_data_in_spec,
  output reg data_in_ready,
  input  trigger_valid,
  input  [0:0] trigger_spec,
  output reg trigger_ready,
  input  pred_hist_in_valid,
  output reg pred_hist_in_ready,
  output reg [{bw - 1}:0] data_to_resend,
  output reg pred_hist_out_valid,
  input  pred_hist_out_ready,
  output reg do_spec_valid,
  input  do_spec_ready,
  output reg resolve_spec_valid,
  input  resolve_spec_ready,
  output reg kill_valid,
  input  kill_ready,
  output reg resend_valid,
  input  resend_ready,
  output reg no_cmp_valid,
  input  no_cmp_ready,
  input  misspec_detected,
  input  data_matches_prediction
);
  reg resend_done;

  // incoming data, no prediction yet
  wire data_before_prediction = trigger_valid & data_in_valid & ~pred_hist_in_valid;
  // a trigger to speculate with, and room in the history
  wire do_spec = trigger_valid & pred_hist_out_ready;

  // whether the data and RESEND tokens have left during KILL
  always @(posedge clk) begin
    if (rst)
      resend_done <= 1'b0;
    else if (state == {IDLE} && misspec_detected)
      resend_done <= 1'b0;
    else if (state == {KILL} && resend_ready)
      resend_done <= 1'b1;
  end

  // written when the misspeculation is detected: no reset
  always @(posedge clk) begin
    if (state == {IDLE} && misspec_detected)
      data_to_resend <= data_in;
  end

  always @(*) begin
    // defaults
    data_in_ready = 1'b0;
    trigger_ready = 1'b0;
    pred_hist_in_ready = 1'b0;
    pred_hist_out_valid = 1'b0;
    do_spec_valid = 1'b0;
    resolve_spec_valid = 1'b0;
    kill_valid = 1'b0;
    no_cmp_valid = 1'b0;
    resend_valid = 1'b0;

    case (state)
      {IDLE}: begin
        if (misspec_detected) begin
          // data_in is taken into data_to_resend
          data_in_ready = 1'b1;
          // any trigger now is speculative: killed
          trigger_ready = 1'b1;
        end else begin
          // confirm the speculation with the incoming data
          if (data_matches_prediction) begin
            resolve_spec_valid = 1'b1;
            data_in_ready = resolve_spec_ready;
            pred_hist_in_ready = resolve_spec_ready;
          end
          // data before any speculation: the real data, no speculating
          if (data_before_prediction) begin
            no_cmp_valid = 1'b1;
            data_in_ready = no_cmp_ready;
            trigger_ready = no_cmp_ready;
          end else if (do_spec) begin
            // speculate
            do_spec_valid = 1'b1;
            trigger_ready = do_spec_ready;
            pred_hist_out_valid = do_spec_ready;
          end
        end
      end
      {KILL}: begin
        // spec data and triggers are taken to kill them
        data_in_ready = is_data_in_spec[0];
        trigger_ready = trigger_spec[0];
        // kills while the history holds predictions
        kill_valid = pred_hist_in_valid;
        pred_hist_in_ready = kill_ready;
        // a resend until it has left
        resend_valid = ~resend_done;
      end
      {KILL_ONLY_DATA}: begin
        // spec data only is taken to kill it
        data_in_ready = is_data_in_spec[0];
        // speculating again
        if (do_spec) begin
          do_spec_valid = 1'b1;
          trigger_ready = do_spec_ready;
          pred_hist_out_valid = do_spec_ready;
        end
      end
      default: ;
    endcase
  end
endmodule
"""

    core = f"""
// Module of specGen core
module {name}(
  input  clk,
  input  rst,
  input  [{bw - 1}:0] data_in,
  input  data_in_valid,
  input  [0:0] is_data_in_spec,
  output data_in_ready,
  input  trigger_valid,
  input  [0:0] trigger_spec,
  output trigger_ready,
  input  [{bw - 1}:0] pred_hist_in,
  input  pred_hist_in_valid,
  output pred_hist_in_ready,
  output [{bw - 1}:0] data_to_resend,
  output pred_hist_out_valid,
  input  pred_hist_out_ready,
  output do_spec_valid,
  input  do_spec_ready,
  output resolve_spec_valid,
  input  resolve_spec_ready,
  output kill_valid,
  input  kill_ready,
  output resend_valid,
  input  resend_ready,
  output no_cmp_valid,
  input  no_cmp_ready
);
  wire [1:0] state_int;
  wire misspec_detected = data_in_valid & pred_hist_in_valid & (data_in != pred_hist_in);
  wire data_matches_prediction = data_in_valid & pred_hist_in_valid & (data_in == pred_hist_in);

  {specFSM_name} specFSM (
    .clk(clk),
    .rst(rst),
    .data_in_valid(data_in_valid),
    .is_data_in_spec(is_data_in_spec),
    .pred_hist_in_valid(pred_hist_in_valid),
    .new_pred_valid(trigger_valid),
    .new_pred_spec(trigger_spec),
    .misspec_detected(misspec_detected),
    .state(state_int)
  );

  {specFSMOutputs_name} specFSMOutputs (
    .clk(clk),
    .rst(rst),
    .state(state_int),
    .data_in(data_in),
    .data_in_valid(data_in_valid),
    .is_data_in_spec(is_data_in_spec),
    .data_in_ready(data_in_ready),
    .trigger_valid(trigger_valid),
    .trigger_spec(trigger_spec),
    .trigger_ready(trigger_ready),
    .pred_hist_in_valid(pred_hist_in_valid),
    .pred_hist_in_ready(pred_hist_in_ready),
    .data_to_resend(data_to_resend),
    .pred_hist_out_valid(pred_hist_out_valid),
    .pred_hist_out_ready(pred_hist_out_ready),
    .do_spec_valid(do_spec_valid),
    .do_spec_ready(do_spec_ready),
    .resolve_spec_valid(resolve_spec_valid),
    .resolve_spec_ready(resolve_spec_ready),
    .kill_valid(kill_valid),
    .kill_ready(kill_ready),
    .resend_valid(resend_valid),
    .resend_ready(resend_ready),
    .no_cmp_valid(no_cmp_valid),
    .no_cmp_ready(no_cmp_ready),
    .misspec_detected(misspec_detected),
    .data_matches_prediction(data_matches_prediction)
  );
endmodule
"""
    return specFSM + specFSMOutputs + core


def _generate_data_decoder(name, bitwidth):
    return f"""
// Module of the data decoder
module {name}(
  input  do_spec_in_valid,
  output do_spec_in_ready,
  input  [{bitwidth - 1}:0] do_spec_data,
  input  resend_in_valid,
  output resend_in_ready,
  input  [{bitwidth - 1}:0] resend_data,
  input  no_cmp_in_valid,
  output no_cmp_in_ready,
  input  [{bitwidth - 1}:0] no_cmp_data,
  output [{bitwidth - 1}:0] outs,
  output [0:0] outs_spec,
  output outs_valid,
  input  outs_ready
);
  // the lazy fork's valids are exclusive: each with its data
  assign outs = do_spec_in_valid ? do_spec_data :
                resend_in_valid ? resend_data : no_cmp_data;
  // speculative if do_spec, non-speculative if no_cmp or resend
  assign outs_spec = do_spec_in_valid ? 1'b1 : 1'b0;
  assign outs_valid = do_spec_in_valid | resend_in_valid | no_cmp_in_valid;
  assign do_spec_in_ready = outs_ready;
  assign resend_in_ready = outs_ready;
  assign no_cmp_in_ready = outs_ready;
endmodule
"""


def _generate_sc_issue_decoder(name):
    return f"""
// Module of the save-commits' issue decoder
module {name}(
  input  do_spec_in_valid,
  output do_spec_in_ready,
  input  resend_in_valid,
  output resend_in_ready,
  input  no_cmp_in_valid,
  output no_cmp_in_ready,
  output [1:0] outs,
  output outs_valid,
  input  outs_ready
);
  // ISSUE_RESEND "01", ISSUE_NO_CMP "10", ISSUE_DO_SPEC "00"
  assign outs = resend_in_valid ? 2'b01 :
                no_cmp_in_valid ? 2'b10 : 2'b00;
  assign outs_valid = do_spec_in_valid | resend_in_valid | no_cmp_in_valid;
  assign do_spec_in_ready = outs_ready;
  assign resend_in_ready = outs_ready;
  assign no_cmp_in_ready = outs_ready;
endmodule
"""


def _generate_sc_resolve_decoder(name):
    return f"""
// Module of the save-commits' history decoder
module {name}(
  input  resolve_in_valid,
  output resolve_in_ready,
  input  resend_in_valid,
  output resend_in_ready,
  input  no_cmp_in_valid,
  output no_cmp_in_ready,
  output [1:0] outs,
  output outs_valid,
  input  outs_ready
);
  // HISTORY_RESEND "01", HISTORY_NO_CMP "10", HISTORY_RESOLVE "00"
  assign outs = resend_in_valid ? 2'b01 :
                no_cmp_in_valid ? 2'b10 : 2'b00;
  assign outs_valid = resolve_in_valid | resend_in_valid | no_cmp_in_valid;
  assign resolve_in_ready = outs_ready;
  assign resend_in_ready = outs_ready;
  assign no_cmp_in_ready = outs_ready;
endmodule
"""


def _generate_commit_decoder(name):
    return f"""
// Module of the commits' decoder
module {name}(
  input  resolve_in_valid,
  output resolve_in_ready,
  input  kill_in_valid,
  output kill_in_ready,
  output [0:0] outs,
  output outs_valid,
  input  outs_ready
);
  // kill (1) or pass (0)
  assign outs = kill_in_valid ? 1'b1 : 1'b0;
  assign outs_valid = resolve_in_valid | kill_in_valid;
  assign resolve_in_ready = outs_ready;
  assign kill_in_ready = outs_ready;
endmodule
"""


def _generate_predictor(name, bitwidth):
    return f"""
// Module of the predictor
module {name}(
  input  clk,
  input  rst,
  input  trigger_valid,
  input  [0:0] trigger_spec,
  output trigger_ready,
  input  [{bitwidth - 1}:0] data_in,
  input  data_in_valid,
  output data_in_ready,
  output [{bitwidth - 1}:0] data_out,
  output data_out_valid,
  output [0:0] data_out_spec,
  input  data_out_ready
);
  reg [{bitwidth - 1}:0] data_reg;

  // the VHDL's asynchronous reset
  always @(posedge clk or posedge rst) begin
    if (rst)
      data_reg <= {bitwidth}'b0;
    else if (data_in_valid)
      data_reg <= data_in;
  end

  assign data_in_ready = 1'b1;
  assign data_out = data_reg;
  assign data_out_valid = trigger_valid;
  assign trigger_ready = data_out_ready;
  assign data_out_spec = trigger_spec;
endmodule
"""


def _generate_predFifo(name, bitwidth, fifo_depth):
    depth = int(fifo_depth)
    if depth < 1:
        raise ValueError(f"{name}: a prediction FIFO of {depth} slots")
    # the pointers (VHDL: natural range 0 to FIFO_DEPTH - 1)
    pw = max(1, (depth - 1).bit_length())
    return f"""
// Module of the prediction FIFO
module {name}(
  input  clk,
  input  rst,
  input  [{bitwidth - 1}:0] data_in,
  input  data_in_valid,
  output data_in_ready,
  output [{bitwidth - 1}:0] data_out,
  output data_out_valid,
  input  data_out_ready
);
  wire HeadEn;
  wire TailEn;
  reg [{pw - 1}:0] Tail;
  reg [{pw - 1}:0] Head;
  reg Empty;
  reg Full;
  reg [{bitwidth - 1}:0] Memory [0:{depth - 1}];

  assign data_out_valid = ~Empty;
  assign data_in_ready = ~Full;
  assign TailEn = ~Full & data_in_valid;
  assign HeadEn = ~Empty & data_out_ready;
  assign data_out = Memory[Head];

  always @(posedge clk) begin
    if (rst) begin
    end else if (TailEn) begin
      Memory[Tail] <= data_in;
    end
  end

  always @(posedge clk) begin
    if (rst)
      Tail <= 0;
    else if (TailEn)
      Tail <= (Tail + 1) % {depth};
  end

  always @(posedge clk) begin
    if (rst)
      Head <= 0;
    else if (HeadEn)
      Head <= (Head + 1) % {depth};
  end

  always @(posedge clk) begin
    if (rst) begin
      Full <= 1'b0;
    end else if (TailEn && !HeadEn) begin
      if ((Tail + 2) % {depth} == Head)
        Full <= 1'b1;
    end else if (!TailEn && HeadEn) begin
      Full <= 1'b0;
    end
  end

  always @(posedge clk) begin
    if (rst) begin
      Empty <= 1'b1;
    end else if (!TailEn && HeadEn) begin
      if ((Head + 1) % {depth} == Tail)
        Empty <= 1'b1;
    end else if (TailEn && !HeadEn) begin
      Empty <= 1'b0;
    end
  end
endmodule
"""


def _generate_speculator(name, bitwidth, fifo_depth):
    bw = bitwidth
    if bw < 1:
        raise ValueError(f"{name}: a speculator's data is at least one bit")
    data_fork_name = f"{name}_data_fork"
    specGen_name = f"{name}_specGen"
    predictor_name = f"{name}_predictor"
    predFifo_name = f"{name}_predFifo"
    do_spec_fork_name = f"{name}_do_spec_fork"
    resolve_fork_name = f"{name}_resolve_fork"
    resend_fork_name = f"{name}_resend_fork"
    no_cmp_fork_name = f"{name}_no_cmp_fork"
    data_dec_name = f"{name}_data_dec"
    sc_issue_dec_name = f"{name}_sc_issue_dec"
    sc_resolve_dec_name = f"{name}_sc_resolve_dec"
    commit_dec_name = f"{name}_commit_dec"

    deps = (
        fork_with_extra_signals(data_fork_name, 2, bw, {"spec": 1}) +
        _generate_specGen_core(specGen_name, bw) +
        _generate_predictor(predictor_name, bw) +
        _generate_predFifo(predFifo_name, bw, fifo_depth) +
        generate_lazy_fork(do_spec_fork_name, {"size": 2, "bitwidth": 0}) +
        generate_lazy_fork(resolve_fork_name, {"size": 2, "bitwidth": 0}) +
        generate_lazy_fork(resend_fork_name, {"size": 3, "bitwidth": 0}) +
        generate_lazy_fork(no_cmp_fork_name, {"size": 3, "bitwidth": 0}) +
        _generate_data_decoder(data_dec_name, bw) +
        _generate_sc_issue_decoder(sc_issue_dec_name) +
        _generate_sc_resolve_decoder(sc_resolve_dec_name) +
        _generate_commit_decoder(commit_dec_name))

    return deps + f"""
// Module of speculator
module {name}(
  input  clk,
  input  rst,
  input  [{bw - 1}:0] ins,
  input  ins_valid,
  input  [0:0] ins_spec,
  output ins_ready,
  input  trigger_valid,
  input  [0:0] trigger_spec,
  output trigger_ready,
  output [{bw - 1}:0] outs,
  output outs_valid,
  output [0:0] outs_spec,
  input  outs_ready,
  output [1:0] ctrl_issue,
  output ctrl_issue_valid,
  input  ctrl_issue_ready,
  output [1:0] ctrl_history,
  output ctrl_history_valid,
  input  ctrl_history_ready,
  output [0:0] ctrl_commit,
  output ctrl_commit_valid,
  input  ctrl_commit_ready
);
  wire [{2 * bw - 1}:0] fork_data_outs;
  wire [1:0] fork_data_outs_valid;
  wire [0:0] fork_data_outs_0_spec;
  wire [1:0] fork_data_outs_ready;

  wire [{bw - 1}:0] predictor_data_out;
  wire predictor_data_out_valid;
  wire [0:0] predictor_data_out_spec;
  wire predictor_data_out_ready;

  wire [{bw - 1}:0] core_data_to_resend;
  wire core_pred_hist_out_valid;
  wire core_pred_hist_out_ready;

  wire core_do_spec_valid, core_do_spec_ready;
  wire core_resolve_valid, core_resolve_ready;
  wire core_kill_valid, core_kill_ready;
  wire core_resend_valid, core_resend_ready;
  wire core_no_cmp_valid, core_no_cmp_ready;

  wire [{bw - 1}:0] predFifo_data_out;
  wire predFifo_data_out_valid;
  wire predFifo_data_out_ready;

  wire [1:0] do_spec_fork_outs_valid, do_spec_fork_outs_ready;
  wire [1:0] resolve_fork_outs_valid, resolve_fork_outs_ready;
  wire [2:0] resend_fork_outs_valid, resend_fork_outs_ready;
  wire [2:0] no_cmp_fork_outs_valid, no_cmp_fork_outs_ready;

  {data_fork_name} data_fork (
    .clk(clk),
    .rst(rst),
    .ins(ins),
    .ins_valid(ins_valid),
    .ins_spec(ins_spec),
    .ins_ready(ins_ready),
    .outs(fork_data_outs),
    .outs_valid(fork_data_outs_valid),
    .outs_0_spec(fork_data_outs_0_spec),
    .outs_1_spec(),
    .outs_ready(fork_data_outs_ready)
  );

  {specGen_name} specgenCore (
    .clk(clk),
    .rst(rst),
    .data_in(fork_data_outs[{bw - 1}:0]),
    .data_in_valid(fork_data_outs_valid[0]),
    .is_data_in_spec(fork_data_outs_0_spec),
    .data_in_ready(fork_data_outs_ready[0]),
    .trigger_valid(predictor_data_out_valid),
    .trigger_spec(predictor_data_out_spec),
    .trigger_ready(predictor_data_out_ready),
    .pred_hist_in(predFifo_data_out),
    .pred_hist_in_valid(predFifo_data_out_valid),
    .pred_hist_in_ready(predFifo_data_out_ready),
    .data_to_resend(core_data_to_resend),
    .pred_hist_out_valid(core_pred_hist_out_valid),
    .pred_hist_out_ready(core_pred_hist_out_ready),
    .do_spec_valid(core_do_spec_valid),
    .do_spec_ready(core_do_spec_ready),
    .resolve_spec_valid(core_resolve_valid),
    .resolve_spec_ready(core_resolve_ready),
    .kill_valid(core_kill_valid),
    .kill_ready(core_kill_ready),
    .resend_valid(core_resend_valid),
    .resend_ready(core_resend_ready),
    .no_cmp_valid(core_no_cmp_valid),
    .no_cmp_ready(core_no_cmp_ready)
  );

  {predictor_name} predictor0 (
    .clk(clk),
    .rst(rst),
    .trigger_valid(trigger_valid),
    .trigger_spec(trigger_spec),
    .trigger_ready(trigger_ready),
    .data_in(fork_data_outs[{2 * bw - 1}:{bw}]),
    .data_in_valid(fork_data_outs_valid[1]),
    .data_in_ready(fork_data_outs_ready[1]),
    .data_out(predictor_data_out),
    .data_out_valid(predictor_data_out_valid),
    .data_out_spec(predictor_data_out_spec),
    .data_out_ready(predictor_data_out_ready)
  );

  {predFifo_name} predFifo0 (
    .clk(clk),
    .rst(rst),
    .data_in(predictor_data_out),
    .data_in_valid(core_pred_hist_out_valid),
    .data_in_ready(core_pred_hist_out_ready),
    .data_out(predFifo_data_out),
    .data_out_valid(predFifo_data_out_valid),
    .data_out_ready(predFifo_data_out_ready)
  );

  {do_spec_fork_name} do_spec_fork (
    .clk(clk),
    .rst(rst),
    .ins_valid(core_do_spec_valid),
    .ins_ready(core_do_spec_ready),
    .outs_valid(do_spec_fork_outs_valid),
    .outs_ready(do_spec_fork_outs_ready)
  );

  {resolve_fork_name} resolve_fork (
    .clk(clk),
    .rst(rst),
    .ins_valid(core_resolve_valid),
    .ins_ready(core_resolve_ready),
    .outs_valid(resolve_fork_outs_valid),
    .outs_ready(resolve_fork_outs_ready)
  );

  {resend_fork_name} resend_fork (
    .clk(clk),
    .rst(rst),
    .ins_valid(core_resend_valid),
    .ins_ready(core_resend_ready),
    .outs_valid(resend_fork_outs_valid),
    .outs_ready(resend_fork_outs_ready)
  );

  {no_cmp_fork_name} no_cmp_fork (
    .clk(clk),
    .rst(rst),
    .ins_valid(core_no_cmp_valid),
    .ins_ready(core_no_cmp_ready),
    .outs_valid(no_cmp_fork_outs_valid),
    .outs_ready(no_cmp_fork_outs_ready)
  );

  {data_dec_name} data_dec0 (
    .do_spec_in_valid(do_spec_fork_outs_valid[0]),
    .do_spec_in_ready(do_spec_fork_outs_ready[0]),
    .do_spec_data(predictor_data_out),
    .resend_in_valid(resend_fork_outs_valid[0]),
    .resend_in_ready(resend_fork_outs_ready[0]),
    .resend_data(core_data_to_resend),
    .no_cmp_in_valid(no_cmp_fork_outs_valid[0]),
    .no_cmp_in_ready(no_cmp_fork_outs_ready[0]),
    .no_cmp_data(fork_data_outs[{bw - 1}:0]),
    .outs(outs),
    .outs_spec(outs_spec),
    .outs_valid(outs_valid),
    .outs_ready(outs_ready)
  );

  {sc_issue_dec_name} sc_issue_dec0 (
    .do_spec_in_valid(do_spec_fork_outs_valid[1]),
    .do_spec_in_ready(do_spec_fork_outs_ready[1]),
    .resend_in_valid(resend_fork_outs_valid[1]),
    .resend_in_ready(resend_fork_outs_ready[1]),
    .no_cmp_in_valid(no_cmp_fork_outs_valid[1]),
    .no_cmp_in_ready(no_cmp_fork_outs_ready[1]),
    .outs(ctrl_issue),
    .outs_valid(ctrl_issue_valid),
    .outs_ready(ctrl_issue_ready)
  );

  {sc_resolve_dec_name} sc_resolve_dec0 (
    .resolve_in_valid(resolve_fork_outs_valid[0]),
    .resolve_in_ready(resolve_fork_outs_ready[0]),
    .resend_in_valid(resend_fork_outs_valid[2]),
    .resend_in_ready(resend_fork_outs_ready[2]),
    .no_cmp_in_valid(no_cmp_fork_outs_valid[2]),
    .no_cmp_in_ready(no_cmp_fork_outs_ready[2]),
    .outs(ctrl_history),
    .outs_valid(ctrl_history_valid),
    .outs_ready(ctrl_history_ready)
  );

  {commit_dec_name} commit_dec0 (
    .resolve_in_valid(resolve_fork_outs_valid[1]),
    .resolve_in_ready(resolve_fork_outs_ready[1]),
    .kill_in_valid(core_kill_valid),
    .kill_in_ready(core_kill_ready),
    .outs(ctrl_commit),
    .outs_valid(ctrl_commit_valid),
    .outs_ready(ctrl_commit_ready)
  );
endmodule
"""
