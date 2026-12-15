from generators.support.arith_binary import generate_arith_binary


def generate_shrsi(name, params):
    bitwidth = int(params["bitwidth"])
    # The amount is the low bitwidth - 1 bits of rhs, as the VHDL generator
    # reads it (to_integer of '0' & rhs(bitwidth - 2 downto 0)); the static
    # unit data/verilog/arith/shrsi.v caps it at 31 bits the same way.
    amount_bits = min(bitwidth - 1, 31)
    if amount_bits == 0:
        body = "assign result = lhs;"
    else:
        body = f"""
  wire signed [{bitwidth} - 1 : 0] signed_lhs = lhs;
  wire [{amount_bits} - 1 : 0] amount = rhs[{amount_bits} - 1 : 0];
  assign result = signed_lhs >>> amount;
"""

    return generate_arith_binary(
        name=name,
        op_body=body,
        handshake_op="shrsi",
        bitwidth=bitwidth,
        extra_signals=params.get("extra_signals", None))
