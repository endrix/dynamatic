`timescale 1ns/1ps
// The sharing wrapper's support units, as data/vhdl/support/sharing_support.vhd
// writes them, unit for unit: bitscan, crush_sync, crush_oh_mux,
// crush_oh_branch and crush_credit_dataless. A data array is one vector,
// element i at bits [i*DATA_WIDTH +: DATA_WIDTH].

// Simple request handling: it takes whatever is more prioritized. `grant` is
// one-hot; LSBs are more prioritized than MSBs.
module bitscan #(
  parameter SIZE = 2
)(
  input  [SIZE - 1 : 0] request,
  output [SIZE - 1 : 0] grant
);
  assign grant = request & ~(request - 1'b1);
endmodule

// Synchronizes the input tokens (credits and operands): valid only when all
// of them are present; one handshake for the output, the data bundled.
module crush_sync #(
  parameter NUM_OPERANDS = 2,
  parameter DATA_WIDTH = 32
)(
  input  [NUM_OPERANDS * DATA_WIDTH - 1 : 0] ins,
  input  [NUM_OPERANDS - 1 : 0] ins_valid,
  output reg [NUM_OPERANDS - 1 : 0] ins_ready,
  output [NUM_OPERANDS * DATA_WIDTH - 1 : 0] outs,
  output outs_valid,
  input  outs_ready
);
  assign outs = ins;

  // An input channel is ready if all other inputs have a valid token and
  // the output channel is ready.
  reg [NUM_OPERANDS - 1 : 0] all_other_inputs_valid;
  integer i, j;
  always @(*) begin
    for (i = 0; i < NUM_OPERANDS; i = i + 1) begin
      all_other_inputs_valid[i] = 1'b1;
      for (j = 0; j < NUM_OPERANDS; j = j + 1)
        if (i != j)
          all_other_inputs_valid[i] = all_other_inputs_valid[i] & ins_valid[j];
    end
    for (i = 0; i < NUM_OPERANDS; i = i + 1)
      ins_ready[i] = all_other_inputs_valid[i] & outs_ready;
  end

  assign outs_valid = &ins_valid;
endmodule

// A non-elastic mux on a one-hot select: the input of the lowest set select
// bit, the last input when none is set.
module crush_oh_mux #(
  parameter MUX_WIDTH = 2,
  parameter DATA_WIDTH = 32
)(
  input  [MUX_WIDTH * DATA_WIDTH - 1 : 0] ins,
  input  [MUX_WIDTH - 1 : 0] sel,
  output reg [DATA_WIDTH - 1 : 0] outs
);
  integer i;
  always @(*) begin
    outs = ins[(MUX_WIDTH - 1) * DATA_WIDTH +: DATA_WIDTH];
    // from the highest index down, as the VHDL loop over sel'range: the
    // lowest set bit is assigned last
    for (i = MUX_WIDTH - 1; i >= 0; i = i - 1)
      if (sel[i])
        outs = ins[i * DATA_WIDTH +: DATA_WIDTH];
  end
endmodule

// An elastic branch on a one-hot select.
module crush_oh_branch #(
  parameter BRANCH_WIDTH = 2,
  parameter DATA_WIDTH = 32
)(
  // data channel
  input  [DATA_WIDTH - 1 : 0] ins,
  input  ins_valid,
  output ins_ready,
  // sel channel
  input  [BRANCH_WIDTH - 1 : 0] sel,
  input  sel_valid,
  output sel_ready,
  // output channels
  output [BRANCH_WIDTH * DATA_WIDTH - 1 : 0] outs,
  output [BRANCH_WIDTH - 1 : 0] outs_valid,
  input  [BRANCH_WIDTH - 1 : 0] outs_ready
);
  assign outs = {BRANCH_WIDTH{ins}};
  assign outs_valid = sel & {BRANCH_WIDTH{sel_valid}} & {BRANCH_WIDTH{ins_valid}};

  wire output_stalled = |(sel & ~outs_ready);
  assign sel_ready = ins_valid & ~output_stalled;
  assign ins_ready = sel_valid & ~output_stalled;
endmodule

// A credit counter: NUM_CREDITS at reset, one taken at each output transfer,
// one returned at each input transfer.
module crush_credit_dataless #(
  parameter NUM_CREDITS = 1
)(
  input  clk,
  input  rst,
  // input channel
  input  ins_valid,
  output ins_ready,
  // output channel
  output outs_valid,
  input  outs_ready
);
  // the counter holds 0 to NUM_CREDITS, NUM_CREDITS + 1 values
  localparam COUNTER_WIDTH = $clog2(1 + NUM_CREDITS);
  localparam [COUNTER_WIDTH - 1 : 0] COUNTER_INIT = NUM_CREDITS;

  reg  [COUNTER_WIDTH - 1 : 0] counter_reg = COUNTER_INIT;
  wire valid_internal, ready_internal;
  wire full_reg, empty_reg;
  wire output_transfer = valid_internal & outs_ready;
  wire input_transfer = ins_valid & ready_internal;

  always @(posedge clk) begin
    if (rst)
      // the counter resets at the maximum number of credits
      counter_reg <= COUNTER_INIT;
    else if (input_transfer & ~output_transfer)
      // a credit returned and none taken
      counter_reg <= counter_reg + 1'b1;
    else if (~input_transfer & output_transfer)
      // a credit taken and none returned
      counter_reg <= counter_reg - 1'b1;
  end

  assign outs_valid = valid_internal;
  assign ins_ready = ready_internal;

  // the credit counter breaks the combinational path in the ready
  // direction; the shared unit already breaks it in the valid direction
  assign ready_internal = ~full_reg;
  assign valid_internal = ~empty_reg;

  assign full_reg = counter_reg == COUNTER_INIT;
  assign empty_reg = counter_reg == {COUNTER_WIDTH{1'b0}};
endmodule
