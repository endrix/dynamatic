def generate_or_n(name, size):
    """The OR of a vector, as the VHDL support's or_n (and the Verilog
    data/verilog/support/logic.v or_n) writes it."""
    return f"""
// Module of {name}: the OR of {size} bits
module {name}(
  input  [{size - 1}:0] ins,
  output outs
);
  assign outs = (ins == {size}'b0) ? 1'b0 : 1'b1;
endmodule
"""


def generate_eager_fork_register_block(name):
    """One output of an eager fork: the VHDL support's
    eager_fork_register_block, signal for signal. transmitValue is 1 out of
    reset; an output whose token is not taken keeps it (keepValue), and it is
    set again the cycle no output stops the token (backpressure is 0)."""
    return f"""
// Module of {name}: an eager fork's register for one output
module {name}(
  input  clk,
  input  rst,
  input  ins_valid,
  input  outs_ready,
  input  backpressure,
  output outs_valid,
  output blockStop
);
  reg  transmitValue;
  wire keepValue;
  assign keepValue = ~outs_ready & transmitValue;
  always @(posedge clk) begin
    if (rst)
      transmitValue <= 1'b1;
    else
      transmitValue <= keepValue | ~backpressure;
  end
  assign outs_valid = transmitValue & ins_valid;
  assign blockStop = keepValue;
endmodule
"""
