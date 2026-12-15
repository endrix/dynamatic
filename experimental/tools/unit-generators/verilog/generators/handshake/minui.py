from generators.support.arith_binary import generate_arith_binary


def generate_minui(name, params):
    """lhs when it is less than rhs (unsigned), else rhs: the VHDL
    generator's minui.py."""
    bitwidth = params["bitwidth"]

    body = f"""
  assign result = (lhs < rhs) ? lhs : rhs;
"""

    return generate_arith_binary(
        name=name,
        op_body=body,
        handshake_op="minui",
        bitwidth=bitwidth,
        extra_signals=params.get("extra_signals", None))
