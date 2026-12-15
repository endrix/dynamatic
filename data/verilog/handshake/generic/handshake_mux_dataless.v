`timescale 1ns/1ps
// handshake_mux_dataless: handshake_mux without data, with TEHB /= 0 a
// transparent slot (tehb_dataless) on the output. The VHDL generic
// entity's logic (data/vhdl/handshake/generic/handshake_mux_dataless.vhd).
module handshake_mux_dataless #(
  parameter SIZE = 2,
  parameter SELECT_TYPE = 1,
  parameter TEHB = 0
)(
  input  clk,
  input  rst,
  input  [SELECT_TYPE - 1 : 0] index,
  input  index_valid,
  output index_ready,
  input  [SIZE - 1 : 0] ins_valid,
  output [SIZE - 1 : 0] ins_ready,
  output outs_valid,
  input  outs_ready
);
  reg sel_valid;
  reg [SIZE - 1 : 0] ready;
  wire sel_ready;
  reg indexEqual;
  integer i;
  always @(*) begin
    sel_valid = 1'b0;
    for (i = SIZE - 1; i >= 0; i = i - 1) begin
      indexEqual = (index == i[SELECT_TYPE - 1 : 0]);
      if (indexEqual & index_valid & ins_valid[i])
        sel_valid = 1'b1;
      ready[i] = (indexEqual & index_valid & ins_valid[i] & sel_ready) | ~ins_valid[i];
    end
  end
  assign ins_ready = ready;
  assign index_ready = ~index_valid | (sel_valid & sel_ready);
  generate
    if (TEHB != 0) begin : g_slot
      tehb_dataless slot (
        .clk(clk), .rst(rst),
        .ins_valid(sel_valid), .ins_ready(sel_ready),
        .outs_valid(outs_valid), .outs_ready(outs_ready)
      );
    end else begin : g_bare
      assign outs_valid = sel_valid;
      assign sel_ready = outs_ready;
    end
  endgenerate
endmodule
