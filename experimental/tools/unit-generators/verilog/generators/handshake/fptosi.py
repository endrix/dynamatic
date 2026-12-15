from generators.support.unary import generate_unary
from generators.support.float_conv import f32_to_i32, generate_delay_stages


def generate_fptosi(name, params):
    """handshake.fptosi: the VHDL generator's unit (to_signed of the float32,
    toward zero, saturating) with its latency: the conversion one
    combinational step, its result delayed by the latency's register stages
    behind the valid propagation buffer."""
    latency = params["latency"]
    delay_signals, delay_body = generate_delay_stages(
        "converted", "outs", 32, latency)
    signals = f"""wire [31:0] converted;
  {delay_signals}
{f32_to_i32()}"""
    body = f"""assign converted = f32_to_i32(ins);
  {delay_body}"""
    return generate_unary(name=name, handshake_op="fptosi", bitwidth=32,
                          signals=signals, body=body, extra_signals=None,
                          latency=latency)
