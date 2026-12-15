from generators.support.arith_binary import generate_arith_binary


def generate_maxui(name, params):
    """lhs when it is greater than rhs (unsigned), else rhs: the VHDL
    generator's maxui.py."""
    bitwidth = params["bitwidth"]

    body = f"""
  assign result = (lhs > rhs) ? lhs : rhs;
"""

    return generate_arith_binary(
        name=name,
        op_body=body,
        handshake_op="maxui",
        bitwidth=bitwidth,
        extra_signals=params.get("extra_signals", None))
