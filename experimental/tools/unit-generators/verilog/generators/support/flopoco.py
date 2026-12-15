from generators.support.arith_binary import generate_arith_binary


def generate_flopoco_ip_wrapper(name, handshake_op, core_unit, latency,
                                is_double, internal_delay):
    """A FloPoCo floating-point unit: the VHDL generators' wrapper
    (tools/unit-generators/vhdl/generators/support/arith_ip.py) in Verilog.
    The operands joined and, at a latency, carried by the valid propagation
    buffer whose ready is every pipeline stage's clock enable; both converted
    to FloPoCo's format (InputIEEE_<w>bit), the core of that width and
    internal delay (<core_unit>_<w>_<delay>, from data/verilog/support/
    flopoco/: the VHDL route's cores of data/vhdl/support/
    flopoco_ip_cores.vhd translated to Verilog, those the designs use), the
    result converted back (OutputIEEE_<w>bit)."""
    bw = 64 if is_double else 32
    enables = "".join(f"    .ce_{i}(valid_buffer_ready),\n"
                      for i in range(1, latency + 1))
    body = f"""
  wire [{bw + 2} - 1 : 0] ip_lhs, ip_rhs, ip_result;

  InputIEEE_{bw}bit ieee2nfloat_0 (.X(lhs), .R(ip_lhs));
  InputIEEE_{bw}bit ieee2nfloat_1 (.X(rhs), .R(ip_rhs));

  {core_unit}_{bw}_{internal_delay} operator (
    .clk(clk),
{enables}    .X(ip_lhs),
    .Y(ip_rhs),
    .R(ip_result)
  );

  OutputIEEE_{bw}bit nfloat2ieee (.X(ip_result), .R(result));
"""
    return generate_arith_binary(name=name, handshake_op=handshake_op,
                                 extra_signals=None, op_body=body,
                                 latency=latency, bitwidth=bw)


def _flopoco_unit(op, core):
    def generate(name, params):
        if params["fpu_impl"] != "flopoco":
            raise ValueError(f"{op} {name}: only the flopoco implementation "
                             "has a Verilog unit")
        return generate_flopoco_ip_wrapper(
            name, op, core, params["latency"], params["is_double"],
            params["internal_delay"])
    return generate


generate_addf = _flopoco_unit("addf", "FloatingPointAdder")


def generate_subf(name, params):
    """handshake.subf: an addf of the operands with the sign bit of rhs
    flipped, as the VHDL generator's unit (handshake/subf.py) wraps one."""
    bw = 64 if params["is_double"] else 32
    inner = generate_addf(f"{name}_addf", params)
    return inner + f"""
// Module of subf
module {name}(
  input  clk,
  input  rst,
  input  [{bw} - 1 : 0] lhs,
  input  lhs_valid,
  input  [{bw} - 1 : 0] rhs,
  input  rhs_valid,
  input  result_ready,
  output [{bw} - 1 : 0] result,
  output result_valid,
  output lhs_ready,
  output rhs_ready
);
  wire [{bw} - 1 : 0] rhs_neg = {{~rhs[{bw} - 1], rhs[{bw} - 2 : 0]}};
  {name}_addf addf (
    .clk(clk), .rst(rst),
    .lhs(lhs), .lhs_valid(lhs_valid), .lhs_ready(lhs_ready),
    .rhs(rhs_neg), .rhs_valid(rhs_valid), .rhs_ready(rhs_ready),
    .result(result), .result_valid(result_valid), .result_ready(result_ready)
  );
endmodule
"""


generate_mulf = _flopoco_unit("mulf", "FloatingPointMultiplier")
generate_divf = _flopoco_unit("divf", "FloatingPointDivider")


_PREDICATES = {
    "oeq": "~{u} & {e}", "ogt": "~{u} & XgtY", "oge": "~{u} & XgeY",
    "olt": "~{u} & XltY", "ole": "~{u} & XleY", "one": "~{u} & ~{e}",
    "ord": "~{u}", "ueq": "{u} | {e}", "ugt": "{u} | XgtY",
    "uge": "{u} | XgeY", "ult": "{u} | XltY", "ule": "{u} | XleY",
    "une": "{u} | ~{e}", "uno": "{u}",
}


def generate_cmpf(name, params):
    """handshake.cmpf with FloPoCo's comparator, the VHDL generator's unit
    (handshake/cmpf.py): FPComparator_<w>bit on the converted operands, its
    clock enable the valid propagation buffer's ready at a latency (1 when
    combinational); at a latency the comparator's `unordered` and `XeqY`,
    combinational where the inequalities are registered, are delayed one
    cycle under the same enable; the predicate an expression of them."""
    if params["fpu_impl"] != "flopoco":
        raise ValueError(f"cmpf {name}: only the flopoco implementation has "
                         "a Verilog unit")
    predicate = params["predicate"]
    latency = params["latency"]
    bw = 64 if params["is_double"] else 32
    if predicate not in _PREDICATES:
        raise ValueError(f"Unsupported flopoco predicate: {predicate}")
    if latency > 0:
        ce, u, e = "valid_buffer_ready", "unordered_delayed", "XeqY_delayed"
        align = """
  reg unordered_delayed, XeqY_delayed;
  always @(posedge clk) begin
    if (valid_buffer_ready) begin
      unordered_delayed <= unordered;
      XeqY_delayed <= XeqY;
    end
  end
"""
    else:
        ce, u, e, align = "1'b1", "unordered", "XeqY", ""
    expression = _PREDICATES[predicate].format(u=u, e=e)
    body = f"""
  wire unordered, XltY, XeqY, XgtY, XleY, XgeY;
  wire [{bw + 2} - 1 : 0] ip_lhs, ip_rhs;

  InputIEEE_{bw}bit ieee2nfloat_0 (.X(lhs), .R(ip_lhs));
  InputIEEE_{bw}bit ieee2nfloat_1 (.X(rhs), .R(ip_rhs));

  FPComparator_{bw}bit operator (
    .clk(clk), .ce({ce}), .X(ip_lhs), .Y(ip_rhs),
    .unordered(unordered), .XltY(XltY), .XeqY(XeqY), .XgtY(XgtY),
    .XleY(XleY), .XgeY(XgeY)
  );
{align}
  assign result[0] = {expression};
"""
    return generate_arith_binary(name=name, handshake_op="cmpf",
                                 extra_signals=None, op_body=body,
                                 latency=latency, input_bitwidth=bw,
                                 output_bitwidth=1)
