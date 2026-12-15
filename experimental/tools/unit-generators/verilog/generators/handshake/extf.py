from generators.support.unary import generate_unary
from generators.support.float_conv import f32_to_f64


def generate_extf(name, params):
    """handshake.extf: float32 to float64, float_pkg's resize as the VHDL
    generator's unit calls it (to_float64), combinational."""
    signals = f32_to_f64()
    body = "assign outs = f32_to_f64(ins);"
    return generate_unary(name=name, handshake_op="extf", input_bitwidth=32,
                          output_bitwidth=64, signals=signals, body=body,
                          extra_signals=None)
