from generators.support.eager_fork import (
    generate_or_n,
    generate_eager_fork_register_block,
)


def _fail(name, why):
    raise ValueError(f"split {name}: {why}")


def generate_split(name, params):
    """handshake.split: an eager fork whose output k is bits [offsets[k],
    offsets[k] + widths[k]) of the token. The control is the eager fork's,
    one register an output (the fork's first form, which an elastic round
    keeps at every size); the data are wires to the token's. One output is
    the window alone: valid and ready straight through, no register.
    The VHDL generator's unit (tools/unit-generators/vhdl/.../split.py),
    signal for signal."""
    width = params["input_width"]
    offsets = list(params["offsets"])
    widths = list(params["widths"])
    if width < 1:
        _fail(name, f"a token of {width} bits")
    if not offsets or len(offsets) != len(widths):
        _fail(name, f"{len(offsets)} offsets and {len(widths)} widths: "
              "one of each an output, at least one output")
    for k, (o, w) in enumerate(zip(offsets, widths)):
        if w < 1 or o < 0 or o + w > width:
            _fail(name, f"output {k} is bits [{o}, {o + w}) of a token "
                  f"of {width} bits")
    size = len(offsets)

    ports = ["input  clk", "input  rst",
             f"input  [{width - 1}:0] ins", "input  ins_valid",
             "output ins_ready"]
    for k, w in enumerate(widths):
        ports += [f"output [{w - 1}:0] outs{k}", f"output outs{k}_valid",
                  f"input  outs{k}_ready"]
    port_list = ",\n  ".join(ports)
    windows = "\n".join(
        f"  assign outs{k} = ins[{o + w - 1}:{o}];"
        for k, (o, w) in enumerate(zip(offsets, widths)))

    if size == 1:
        return f"""
// Module of split
module {name}(
  {port_list}
);
{windows}
  assign outs0_valid = ins_valid;
  assign ins_ready = outs0_ready;
endmodule
"""
    or_n_name = f"{name}_or_n"
    regblock_name = f"{name}_regblock"
    readies = "\n".join(f"  assign outsReady[{k}] = outs{k}_ready;"
                        for k in range(size))
    valids = "\n".join(f"  assign outs{k}_valid = outsValid[{k}];"
                       for k in range(size))
    return generate_or_n(or_n_name, size) + \
        generate_eager_fork_register_block(regblock_name) + f"""
// Module of split
module {name}(
  {port_list}
);
  wire [{size - 1}:0] blockStopArray;
  wire [{size - 1}:0] outsValid;
  wire [{size - 1}:0] outsReady;
  wire anyBlockStop;
  wire backpressure;

  {or_n_name} anyBlockFull (
    .ins(blockStopArray), .outs(anyBlockStop)
  );

  assign ins_ready = ~anyBlockStop;
  assign backpressure = ins_valid & anyBlockStop;

{readies}

  genvar i;
  generate
    for (i = {size} - 1; i >= 0; i = i - 1) begin : generateBlocks
      {regblock_name} regblock (
        .clk(clk), .rst(rst),
        .ins_valid(ins_valid), .outs_ready(outsReady[i]),
        .backpressure(backpressure),
        .outs_valid(outsValid[i]), .blockStop(blockStopArray[i])
      );
    end
  endgenerate

{valids}
{windows}
endmodule
"""
