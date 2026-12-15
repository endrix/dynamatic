from generators.support.unary import generate_unary
from generators.support.float_conv import int_to_f32, generate_delay_stages


def generate_uitofp(name, params):
    """handshake.uitofp: the VHDL generator's unit (to_float of the unsigned
    integer of `bitwidth` bits, to nearest, ties to even) with its
    latency."""
    latency = params["latency"]
    width = params["bitwidth"]
    delay_signals, delay_body = generate_delay_stages(
        "converted", "outs", 32, latency)
    signals = f"""wire [31:0] converted;
  {delay_signals}
{int_to_f32("u_to_f32", width, False)}"""
    body = f"""assign converted = u_to_f32(ins);
  {delay_body}"""
    return generate_unary(name=name, handshake_op="uitofp",
                          input_bitwidth=width, output_bitwidth=32,
                          signals=signals, body=body, extra_signals=None,
                          latency=latency)
