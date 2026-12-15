from generators.support.unary import generate_unary
from generators.support.float_conv import f64_to_f32


def generate_truncf(name, params):
    """handshake.truncf: float64 to float32, float_pkg's resize as the VHDL
    generator's unit calls it (to_float32), combinational; the input masked
    to zero while it is not valid, as the VHDL unit masks it (there, against
    float_pkg's assertions on a garbage double)."""
    signals = f64_to_f32()
    body = "assign outs = f64_to_f32(ins_valid ? ins : 64'd0);"
    return generate_unary(name=name, handshake_op="truncf", input_bitwidth=64,
                          output_bitwidth=32, signals=signals, body=body,
                          extra_signals=None)
