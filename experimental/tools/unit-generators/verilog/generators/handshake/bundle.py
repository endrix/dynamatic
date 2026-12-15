def _vec(width):
    return f"[{width} - 1 : 0] " if width > 1 else ""


def generate_bundle(name, params):
    """`handshake.bundle` joins individual signals back into a channel-like
    value, the exact inverse of `handshake.unbundle`; the VHDL generator's
    unit (tools/unit-generators/vhdl/generators/handshake/bundle.py), wire
    for wire.

      control: valid -> (control, ready)             -- valid -> ctrl, ready
      channel: (control, data, extras) -> channel    -- ctrl, data, ... -> outs
    """
    form = params["form"]
    data_width = params["data_width"]
    extra_down = params.get("extra_down", {}) or {}
    extra_up = params.get("extra_up", {}) or {}
    if form == "channel":
        return _generate_bundle_channel(name, data_width, extra_down, extra_up)
    return _generate_bundle_control(name)


def _generate_bundle_channel(name, data_width, extra_down, extra_up):
    ports = ["input  clk", "input  rst", "input  ctrl_valid", "output ctrl_ready"]
    if data_width > 0:
        ports.append(f"input  {_vec(data_width)}data")
    # Mirror of unbundle: a downstream extra is consumed and sent on with the
    # data, an upstream one arrives from the consumer and is handed back.
    for sig, width in extra_down.items():
        ports.append(f"input  {_vec(width)}{sig}")
    for sig, width in extra_up.items():
        ports.append(f"output {_vec(width)}{sig}")
    if data_width > 0:
        ports.append(f"output [{data_width} - 1 : 0] outs")
    ports += ["output outs_valid", "input  outs_ready"]
    for sig, width in extra_down.items():
        ports.append(f"output [{width} - 1 : 0] outs_{sig}")
    for sig, width in extra_up.items():
        ports.append(f"input  [{width} - 1 : 0] outs_{sig}")

    body = ["assign outs_valid = ctrl_valid;", "assign ctrl_ready = outs_ready;"]
    if data_width > 0:
        body.append("assign outs = data;")
    for sig in extra_down:
        body.append(f"assign outs_{sig} = {sig};")
    for sig in extra_up:
        body.append(f"assign {sig} = outs_{sig};")

    port_block = ",\n  ".join(ports)
    body_block = "\n  ".join(body)
    return f"""
// Module of bundle (control + data + extras -> channel)
module {name}(
  {port_block}
);
  {body_block}
endmodule
"""


def _generate_bundle_control(name):
    return f"""
// Module of bundle (valid -> control, yielding ready)
module {name}(
  input  clk,
  input  rst,
  // valid is supplied as a bare signal
  input  valid,
  // output control
  output ctrl_valid,
  input  ctrl_ready,
  // ready is handed back as a bare signal
  output ready
);
  assign ctrl_valid = valid;
  assign ready      = ctrl_ready;
endmodule
"""
