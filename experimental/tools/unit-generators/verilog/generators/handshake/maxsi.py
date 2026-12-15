from generators.support.arith_binary import generate_arith_binary


def generate_maxsi(name, params):
    """lhs when it is greater than rhs (signed), else rhs: the VHDL
    generator's maxsi.py."""
    bitwidth = params["bitwidth"]

    body = f"""
  assign result = ($signed(lhs) > $signed(rhs)) ? lhs : rhs;
"""

    return generate_arith_binary(
        name=name,
        op_body=body,
        handshake_op="maxsi",
        bitwidth=bitwidth,
        extra_signals=params.get("extra_signals", None))
