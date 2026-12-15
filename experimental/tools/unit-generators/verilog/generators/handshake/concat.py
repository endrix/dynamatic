def _fail(name, why):
    raise ValueError(f"concat {name}: {why}")


def generate_concat(name, params):
    """handshake.concat: a join of its inputs whose token is their data side
    by side, input 0 in the low bits. Valid when every input is; an input is
    ready when the token is taken and every other input is valid (the
    join's). The data are wires. The VHDL generator's unit
    (tools/unit-generators/vhdl/.../concat.py): an input's ready is the AND
    of the valids below it, the output's ready and the valids above it."""
    widths = list(params["widths"])
    if not widths:
        _fail(name, "no input")
    for k, w in enumerate(widths):
        if w < 1:
            _fail(name, f"input {k} of {w} bits")
    size = len(widths)
    total = sum(widths)

    ports = ["input  clk", "input  rst"]
    for k, w in enumerate(widths):
        ports += [f"input  [{w - 1}:0] ins{k}", f"input  ins{k}_valid",
                  f"output ins{k}_ready"]
    ports += [f"output [{total - 1}:0] outs", "output outs_valid",
              "input  outs_ready"]
    port_list = ",\n  ".join(ports)
    data = ", ".join(f"ins{k}" for k in reversed(range(size)))

    if size == 1:
        return f"""
// Module of concat
module {name}(
  {port_list}
);
  assign outs = ins0;
  assign outs_valid = ins0_valid;
  assign ins0_ready = outs_ready;
endmodule
"""
    # Scalar wires, not a vector whose bits read each other: the valids
    # below an input a prefix AND from 1, the readies above it a suffix AND
    # from the output's ready, as the VHDL unit's process variables are.
    lines = [f"  wire vb{k}, ra{k};" for k in range(size)]
    lines.append("  assign vb0 = 1'b1;")
    for k in range(1, size):
        lines.append(f"  assign vb{k} = vb{k - 1} & ins{k - 1}_valid;")
    lines.append(f"  assign ra{size - 1} = outs_ready;")
    for k in reversed(range(size - 1)):
        lines.append(f"  assign ra{k} = ra{k + 1} & ins{k + 1}_valid;")
    for k in range(size):
        lines.append(f"  assign ins{k}_ready = vb{k} & ra{k};")
    readies = "\n".join(lines)
    valid = f"vb{size - 1} & ins{size - 1}_valid"
    return f"""
// Module of concat
module {name}(
  {port_list}
);
  assign outs = {{{data}}};
  assign outs_valid = {valid};
{readies}
endmodule
"""
