from generators.support.unary import generate_unary
from generators.support.float_conv import int_to_f32, generate_delay_stages


def generate_sitofp(name, params):
    """handshake.sitofp: the VHDL generator's unit (to_float of the signed
    32-bit integer, to nearest, ties to even) with its latency."""
    latency = params["latency"]
    delay_signals, delay_body = generate_delay_stages(
        "converted", "outs", 32, latency)
    signals = f"""wire [31:0] converted;
  {delay_signals}
{int_to_f32("i_to_f32", 32, True)}"""
    body = f"""assign converted = i_to_f32(ins);
  {delay_body}"""
    return generate_unary(name=name, handshake_op="sitofp", input_bitwidth=32,
                          output_bitwidth=32, signals=signals, body=body,
                          extra_signals=None, latency=latency)
