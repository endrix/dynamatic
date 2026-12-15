from generators.support.unary import generate_unary


def generate_negf(name, params):
    """handshake.negf: the sign bit flipped, the VHDL generator's unit."""
    bitwidth = params["bitwidth"]
    body = (f"assign outs = {{~ins[{bitwidth - 1}], ins[{bitwidth - 2}:0]}};")
    return generate_unary(name=name, handshake_op="negf", bitwidth=bitwidth,
                          body=body, extra_signals=None)
