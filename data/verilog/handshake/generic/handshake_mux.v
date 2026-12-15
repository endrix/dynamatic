`timescale 1ns/1ps
// handshake_mux: input `index` passes, when the index and that input are
// valid; an input not valid is ready (it holds nothing to drop); with
// TEHB /= 0 a transparent slot (tehb) on the output. The VHDL generic
// entity's logic (data/vhdl/handshake/generic/handshake_mux.vhd): the index
// compared with each input's number at the index's width.
module handshake_mux #(
  parameter SIZE = 2,
  parameter DATA_TYPE = 32,
  parameter SELECT_TYPE = 1,
  parameter TEHB = 0
)(
  input  clk,
  input  rst,
  input  [SELECT_TYPE - 1 : 0] index,
  input  index_valid,
  output index_ready,
  input  [SIZE * DATA_TYPE - 1 : 0] ins,
  input  [SIZE - 1 : 0] ins_valid,
  output [SIZE - 1 : 0] ins_ready,
  output [DATA_TYPE - 1 : 0] outs,
  output outs_valid,
  input  outs_ready
);
  reg [DATA_TYPE - 1 : 0] sel_data;
  reg sel_valid;
  reg [SIZE - 1 : 0] ready;
  wire sel_ready;
  reg indexEqual;
  integer i;
  always @(*) begin
    sel_data = ins[0 +: DATA_TYPE];
    sel_valid = 1'b0;
    for (i = SIZE - 1; i >= 0; i = i - 1) begin
      indexEqual = (index == i[SELECT_TYPE - 1 : 0]);
      if (indexEqual & index_valid & ins_valid[i]) begin
        sel_data = ins[i * DATA_TYPE +: DATA_TYPE];
        sel_valid = 1'b1;
      end
      ready[i] = (indexEqual & index_valid & ins_valid[i] & sel_ready) | ~ins_valid[i];
    end
  end
  assign ins_ready = ready;
  assign index_ready = ~index_valid | (sel_valid & sel_ready);
  generate
    if (TEHB != 0) begin : g_slot
      tehb #(.DATA_TYPE(DATA_TYPE)) slot (
        .clk(clk), .rst(rst),
        .ins(sel_data), .ins_valid(sel_valid), .ins_ready(sel_ready),
        .outs(outs), .outs_valid(outs_valid), .outs_ready(outs_ready)
      );
    end else begin : g_bare
      // no slot: the select drives the output channel and reads its ready
      assign outs = sel_data;
      assign outs_valid = sel_valid;
      assign sel_ready = outs_ready;
    end
  endgenerate
endmodule
