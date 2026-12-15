from generators.support.arith_binary import generate_arith_binary


def generate_minsi(name, params):
    """lhs when it is less than rhs (signed), else rhs: the VHDL
    generator's minsi.py."""
    bitwidth = params["bitwidth"]

    body = f"""
  assign result = ($signed(lhs) < $signed(rhs)) ? lhs : rhs;
"""

    return generate_arith_binary(
        name=name,
        op_body=body,
        handshake_op="minsi",
        bitwidth=bitwidth,
        extra_signals=params.get("extra_signals", None))
