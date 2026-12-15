import ast


def generate_ii_monitor(name, params):
    """The II monitor: a simulation-only unit that reports the initiation of
    every iteration of a loop as it happens, by observing the select
    channels of the loop's header muxes; the VHDL generator's ii_monitor.py,
    its process line for line, `report` a `$display`.

    All ports are inputs, so that the monitor reads existing signals and
    drives none (the select channels' readies too: the exporter connects
    them to the wires the muxes drive). It prints, at each iteration taken
    in (when the smallest of the per-channel fire counts advances), the
    "II_INSTRUMENT: " prefix and a JSON object

      {"loop": "<path>", "depth": <d>, "max_depth": <m>, "iter": <i>,
       "interval": <n>}

    "loop" is the instance's hierarchical name (%m; VHDL prints its
    'path_name: either is the loop's key and nothing reads more of it),
    "iter" the iteration's index within its activation, "interval" the
    cycles since the previous iteration was taken in (null on the first
    line after the start or a reset). Synthesis skips the whole body (it is
    between `synthesis translate_off` and `translate_on`, and under `ifndef
    SYNTHESIS`), as GHDL's synthesis drops VHDL's `report`."""
    loop_depth = params["loop_depth"]
    loop_max_depth = params["loop_max_depth"]
    init_selects = params["init_selects"]
    if isinstance(init_selects, str):
        init_selects = ast.literal_eval(init_selects)
    sel_bitwidths = params["sel_bitwidths"]
    if isinstance(sel_bitwidths, str):
        sel_bitwidths = ast.literal_eval(sel_bitwidths)
    sel_extra_signals = params["sel_extra_signals"]
    if isinstance(sel_extra_signals, str):
        sel_extra_signals = ast.literal_eval(sel_extra_signals)
    num_sels = len(sel_bitwidths)

    ports = ["  input  clk", "  input  rst"]
    for idx, (bitwidth, extra) in enumerate(zip(sel_bitwidths, sel_extra_signals)):
        if bitwidth > 0:
            ports.append(f"  input  [{bitwidth - 1}:0] sel{idx}")
        ports += [f"  input  sel{idx}_valid", f"  input  sel{idx}_ready"]
        for sig, width in (extra or {}).items():
            ports.append(f"  input  [{width - 1}:0] sel{idx}_{sig}")

    wiring = []
    for idx in range(num_sels):
        test = " || ".join(f"sel{idx} == {v}" for v in init_selects) or "1'b0"
        wiring += [f"  assign sel_fire[{idx}] = sel{idx}_valid & sel{idx}_ready;",
                   f"  assign sel_init[{idx}] = ({test}) ? 1'b1 : 1'b0;"]

    return f"""
// Module of ii_monitor
//
// Each header mux carries a value from one iteration of the loop to the
// next, and its select is consumed the very cycle the mux fires. Every mux
// consumes the same select-token sequence (the header merge's index,
// forked), so the k-th fire of every channel belongs to iteration k: an
// iteration has been taken in once the slowest channel has consumed it,
// i.e. whenever the smallest of the per-channel fire counts advances.
module {name}(
{("," + chr(10)).join(ports)}
);
  // Per channel: whether it fires this cycle, and whether the value it
  // consumes marks an activation's first iteration.
  wire [{num_sels - 1}:0] sel_fire;
  wire [{num_sels - 1}:0] sel_init;
{chr(10).join(wiring)}

  // synthesis translate_off
`ifndef SYNTHESIS
  integer cycle = 0;
  // Tokens each select channel has consumed so far.
  integer sel_fire_count [0:{num_sels - 1}];
  // Iterations taken in so far (the smallest of the fire counts), the cycle
  // the latest one was taken in at, and its index within its activation.
  integer joined_iterations = 0;
  integer last_join_cycle = 0;
  integer iter_index = 0;
  // Scratch, per cycle: the fire counts' new minimum.
  integer new_joined_iterations;
  reg is_first_iteration;
  integer idx;

  initial
    for (idx = 0; idx < {num_sels}; idx = idx + 1)
      sel_fire_count[idx] = 0;

  always @(posedge clk) begin
    if (rst) begin
      cycle = 0;
      for (idx = 0; idx < {num_sels}; idx = idx + 1)
        sel_fire_count[idx] = 0;
      joined_iterations = 0;
      last_join_cycle = 0;
      iter_index = 0;
    end else begin
      cycle = cycle + 1;

      for (idx = 0; idx < {num_sels}; idx = idx + 1)
        if (sel_fire[idx])
          sel_fire_count[idx] = sel_fire_count[idx] + 1;

      // An iteration is taken in once every channel has consumed it. The
      // minimum advances by at most one per cycle (each channel fires at
      // most once), so this reports each iteration exactly once.
      new_joined_iterations = sel_fire_count[0];
      for (idx = 0; idx < {num_sels}; idx = idx + 1)
        if (sel_fire_count[idx] < new_joined_iterations)
          new_joined_iterations = sel_fire_count[idx];

      if (new_joined_iterations > joined_iterations) begin
        // A channel whose fire just completed the iteration carries its
        // select value this very cycle: whether it is an activation's
        // first.
        is_first_iteration = 1'b0;
        for (idx = 0; idx < {num_sels}; idx = idx + 1)
          if (sel_fire[idx] && sel_fire_count[idx] == new_joined_iterations)
            is_first_iteration = sel_init[idx];
        if (is_first_iteration)
          iter_index = 0;
        else
          iter_index = iter_index + 1;

        if (joined_iterations == 0)
          $display("II_INSTRUMENT: {{\\"loop\\": \\"%m\\", \\"depth\\": {loop_depth}, \\"max_depth\\": {loop_max_depth}, \\"iter\\": %0d, \\"interval\\": null}}",
                   iter_index);
        else
          $display("II_INSTRUMENT: {{\\"loop\\": \\"%m\\", \\"depth\\": {loop_depth}, \\"max_depth\\": {loop_max_depth}, \\"iter\\": %0d, \\"interval\\": %0d}}",
                   iter_index, cycle - last_join_cycle);

        last_join_cycle = cycle;
        joined_iterations = new_joined_iterations;
      end
    end
  end
`endif
  // synthesis translate_on
endmodule
"""
