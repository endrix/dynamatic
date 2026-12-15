from generators.support.unary import generate_unary


def generate_absi(name, params):
    """The magnitude of a signed integer, the most negative value its own
    (numeric_std's abs, as the VHDL generator's absi.py)."""
    bitwidth = params["bitwidth"]

    body = f"""
  assign outs = ins[{bitwidth} - 1] ? -ins : ins;
"""

    return generate_unary(
        name=name,
        handshake_op="absi",
        bitwidth=bitwidth,
        body=body,
        extra_signals=params.get("extra_signals", None),
    )
