`timescale 1ns/1ps
// handshake_buffer_state: the slot of a state register's loop, the
// flip-flops the state variable lives in (the init's STATE_LOOP form draws
// the loop). Outside such a loop this is NOT a buffer. In that loop the
// one-slot buffer (oehb) loads at every clock, so the register has no
// enable; the valid is a flip-flop that is 0 for the first cycle after
// reset. The VHDL generic entity
// (data/vhdl/handshake/generic/handshake_buffer_state.vhd), stage for stage.
module handshake_buffer_state #(
  parameter DATA_TYPE = 32
)(
  input  clk,
  input  rst,
  // input channel
  input  [DATA_TYPE - 1 : 0] ins,
  input  ins_valid,
  output ins_ready,
  // output channel
  output reg [DATA_TYPE - 1 : 0] outs,
  output outs_valid,
  input  outs_ready
);
  reg outputValid;

  always @(posedge clk) begin
    if (rst) begin
      outputValid <= 1'b0;
      outs        <= {DATA_TYPE{1'b0}};
    end else begin
      outputValid <= 1'b1;
      outs        <= ins;
    end
  end

  assign outs_valid = outputValid;
  assign ins_ready  = ~outputValid | outs_ready;
endmodule
