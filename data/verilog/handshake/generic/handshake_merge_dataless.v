`timescale 1ns/1ps
// handshake_merge_dataless: handshake_merge's arbiter without data, with
// TEHB /= 0 a transparent slot (tehb_dataless) on the output. The VHDL
// generic entity's logic (data/vhdl/handshake/generic/
// handshake_merge_dataless.vhd).
module handshake_merge_dataless #(
  parameter SIZE = 2,
  parameter TEHB = 0
)(
  input  clk,
  input  rst,
  input  [SIZE - 1 : 0] ins_valid,
  output [SIZE - 1 : 0] ins_ready,
  output outs_valid,
  input  outs_ready
);
  localparam STAGES = (SIZE <= 2) ? 1 : $clog2(SIZE);
  // stage s's bits at [s * SIZE +: SIZE] (one vector: split for Verilator)
  wire [(STAGES + 1) * SIZE - 1 : 0] below /* verilator split_var */;
  wire [SIZE - 1 : 0] first;
  wire arb_valid, arb_ready;
  genvar i, s;
  generate
    assign below[0] = 1'b0;
    for (i = 1; i < SIZE; i = i + 1) begin : g_stage0
      assign below[i] = ins_valid[i - 1];
    end
    for (s = 1; s <= STAGES; s = s + 1) begin : g_stages
      for (i = 0; i < SIZE; i = i + 1) begin : g_bits
        if (i >= (1 << (s - 1))) begin : g_far
          assign below[s * SIZE + i] = below[(s - 1) * SIZE + i] | below[(s - 1) * SIZE + i - (1 << (s - 1))];
        end else begin : g_near
          assign below[s * SIZE + i] = below[(s - 1) * SIZE + i];
        end
      end
    end
  endgenerate
  assign first = ins_valid & ~below[STAGES * SIZE +: SIZE];
  assign arb_valid = |ins_valid;
  assign ins_ready = arb_ready ? first : {SIZE{1'b0}};
  generate
    if (TEHB != 0) begin : g_slot
      tehb_dataless slot (
        .clk(clk), .rst(rst),
        .ins_valid(arb_valid), .ins_ready(arb_ready),
        .outs_valid(outs_valid), .outs_ready(outs_ready)
      );
    end else begin : g_bare
      assign outs_valid = arb_valid;
      assign arb_ready = outs_ready;
    end
  endgenerate
endmodule
