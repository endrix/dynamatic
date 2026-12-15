from generators.support.unary import generate_unary


def generate_noti(name, params):
    """The bitwise complement (the VHDL generator's noti.py)."""
    bitwidth = params["bitwidth"]

    body = """
  assign outs = ~ins;
"""

    return generate_unary(
        name=name,
        handshake_op="noti",
        bitwidth=bitwidth,
        body=body,
        extra_signals=params.get("extra_signals", None),
    )
