`timescale 1ns/1ps
// handshake_merge: the first valid input, by a parallel prefix over the
// valids (each input's `below`: some input below it is valid), its data
// the OR of the inputs masked by `first`, valid when any input is; with
// TEHB /= 0 a transparent slot (tehb) on the output. The VHDL generic
// entity's logic (data/vhdl/handshake/generic/handshake_merge.vhd), stage
// for stage.
module handshake_merge #(
  parameter SIZE = 2,
  parameter DATA_TYPE = 32,
  parameter TEHB = 0
)(
  input  clk,
  input  rst,
  input  [SIZE * DATA_TYPE - 1 : 0] ins,
  input  [SIZE - 1 : 0] ins_valid,
  output [SIZE - 1 : 0] ins_ready,
  output [DATA_TYPE - 1 : 0] outs,
  output outs_valid,
  input  outs_ready
);
  // ceil(log2(SIZE)), at least one: the stages of the parallel prefix
  localparam STAGES = (SIZE <= 2) ? 1 : $clog2(SIZE);
  // stage s's bits at [s * SIZE +: SIZE] (one vector: split for Verilator)
  wire [(STAGES + 1) * SIZE - 1 : 0] below /* verilator split_var */;
  wire [SIZE - 1 : 0] first;
  // input i's masked data at [i * DATA_TYPE +: DATA_TYPE], the OR of the
  // first i at acc[i * DATA_TYPE +: DATA_TYPE]
  wire [SIZE * DATA_TYPE - 1 : 0] masked;
  wire [(SIZE + 1) * DATA_TYPE - 1 : 0] acc /* verilator split_var */;
  wire [DATA_TYPE - 1 : 0] arb_data;
  wire arb_valid, arb_ready;
  genvar i, s;
  generate
    // stage 0: what is strictly below each input, one step
    assign below[0] = 1'b0;
    for (i = 1; i < SIZE; i = i + 1) begin : g_stage0
      assign below[i] = ins_valid[i - 1];
    end
    // stage s: doubling the reach
    for (s = 1; s <= STAGES; s = s + 1) begin : g_stages
      for (i = 0; i < SIZE; i = i + 1) begin : g_bits
        if (i >= (1 << (s - 1))) begin : g_far
          assign below[s * SIZE + i] = below[(s - 1) * SIZE + i] | below[(s - 1) * SIZE + i - (1 << (s - 1))];
        end else begin : g_near
          assign below[s * SIZE + i] = below[(s - 1) * SIZE + i];
        end
      end
    end
    assign first = ins_valid & ~below[STAGES * SIZE +: SIZE];
    assign acc[0 +: DATA_TYPE] = {DATA_TYPE{1'b0}};
    for (i = 0; i < SIZE; i = i + 1) begin : g_mask
      assign masked[i * DATA_TYPE +: DATA_TYPE] = first[i] ? ins[i * DATA_TYPE +: DATA_TYPE] : {DATA_TYPE{1'b0}};
      assign acc[(i + 1) * DATA_TYPE +: DATA_TYPE] = acc[i * DATA_TYPE +: DATA_TYPE] | masked[i * DATA_TYPE +: DATA_TYPE];
    end
  endgenerate
  assign arb_data = acc[SIZE * DATA_TYPE +: DATA_TYPE];
  assign arb_valid = |ins_valid;
  assign ins_ready = arb_ready ? first : {SIZE{1'b0}};
  generate
    if (TEHB != 0) begin : g_slot
      tehb #(.DATA_TYPE(DATA_TYPE)) slot (
        .clk(clk), .rst(rst),
        .ins(arb_data), .ins_valid(arb_valid), .ins_ready(arb_ready),
        .outs(outs), .outs_valid(outs_valid), .outs_ready(outs_ready)
      );
    end else begin : g_bare
      // no slot: the arbiter drives the output channel and reads its ready
      assign outs = arb_data;
      assign outs_valid = arb_valid;
      assign arb_ready = outs_ready;
    end
  endgenerate
endmodule
