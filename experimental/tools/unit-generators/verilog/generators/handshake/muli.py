from generators.support.arith_binary import generate_arith_binary


def generate_muli(name, params):
    """handshake.muli by its IMPL, as the VHDL generator's muli.py. The
    sequential and the combinational multipliers carry no extra signals and
    are the configuration's static modules (muli_sequential.v, muli_comb.v);
    this generator writes the pipelined one, of any LATENCY, with or without
    extra signals."""
    impl = params.get("impl", "pipelined")
    extra_signals = params.get("extra_signals", None)
    if impl in ("sequential", "comb"):
        if extra_signals:
            raise ValueError(
                f"muli: the {impl} multiplier carries no extra signals")
        raise ValueError(
            f"muli: the {impl} multiplier is the configuration's static module")
    if impl != "pipelined":
        raise ValueError(f"muli: unknown impl {impl!r} (pipelined, sequential or comb)")
    return _generate_muli_pipelined(name, params)


def _generate_muli_pipelined(name, params):
    """The product in one cycle behind LATENCY registers, the VHDL
    generator's _generate_muli_pipelined: operand registers, the whole
    multiply, and three delay registers, all enabled by the valid buffer's
    ready (the valid itself goes through the LATENCY-slot valid buffer of
    the arith_binary frame). The data stages are four whatever LATENCY is,
    as in the VHDL unit."""
    bitwidth = params["bitwidth"]
    latency = params["latency"]

    body = f"""
  reg  [{bitwidth} - 1 : 0] a_reg;
  reg  [{bitwidth} - 1 : 0] b_reg;
  reg  [{bitwidth} - 1 : 0] q0;
  reg  [{bitwidth} - 1 : 0] q1;
  reg  [{bitwidth} - 1 : 0] q2;
  wire [{bitwidth} - 1 : 0] mul;

  assign mul = $signed(a_reg) * $signed(b_reg);

  always @(posedge clk) begin
    if (valid_buffer_ready) begin
      a_reg <= lhs;
      b_reg <= rhs;
      q0    <= mul;
      q1    <= q0;
      q2    <= q1;
    end
  end

  assign result = q2;
"""

    return generate_arith_binary(
        name=name,
        op_body=body,
        handshake_op="muli",
        latency=latency,
        bitwidth=bitwidth,
        extra_signals=params.get("extra_signals", None))
