def _vec(width):
    return f"[{width} - 1 : 0] " if width > 1 else ""


def generate_unbundle(name, params):
    """`handshake.unbundle` splits a channel-like value into its signals, the
    VHDL generator's unit (tools/unit-generators/vhdl/generators/handshake/
    unbundle.py), wire for wire. Two forms, told apart by FORM:

      channel: channel -> (control, data, extras)  -- ins -> ctrl, data, ...
      control: (control, ready) -> valid           -- ins, ready -> valid

    Pure rewiring. Each extra signal is split out under its own name: a
    downstream one travels with the data and is read out, an upstream one
    travels against it and is driven in. A one-bit bare port is a scalar; a
    channel's extra signal is a vector ([0:0] at one bit), as the exporter
    declares them."""
    form = params["form"]
    data_width = params["data_width"]
    extra_down = params.get("extra_down", {}) or {}
    extra_up = params.get("extra_up", {}) or {}
    if form == "channel":
        return _generate_unbundle_channel(name, data_width, extra_down, extra_up)
    return _generate_unbundle_control(name)


def _generate_unbundle_channel(name, data_width, extra_down, extra_up):
    ports = ["input  clk", "input  rst"]
    if data_width > 0:
        ports.append(f"input  [{data_width} - 1 : 0] ins")
    ports += ["input  ins_valid", "output ins_ready"]
    # On an INPUT channel a downstream extra arrives with the data; an
    # upstream one is driven back out, like ready.
    for sig, width in extra_down.items():
        ports.append(f"input  [{width} - 1 : 0] ins_{sig}")
    for sig, width in extra_up.items():
        ports.append(f"output [{width} - 1 : 0] ins_{sig}")
    ports += ["output ctrl_valid", "input  ctrl_ready"]
    if data_width > 0:
        ports.append(f"output {_vec(data_width)}data")
    for sig, width in extra_down.items():
        ports.append(f"output {_vec(width)}{sig}")
    for sig, width in extra_up.items():
        ports.append(f"input  {_vec(width)}{sig}")

    body = ["assign ctrl_valid = ins_valid;", "assign ins_ready  = ctrl_ready;"]
    if data_width > 0:
        body.append("assign data = ins;")
    for sig in extra_down:
        body.append(f"assign {sig} = ins_{sig};")
    for sig in extra_up:
        body.append(f"assign ins_{sig} = {sig};")

    port_block = ",\n  ".join(ports)
    body_block = "\n  ".join(body)
    return f"""
// Module of unbundle (channel -> control + data + extras)
module {name}(
  {port_block}
);
  {body_block}
endmodule
"""


def _generate_unbundle_control(name):
    return f"""
// Module of unbundle (control -> valid, taking ready)
module {name}(
  input  clk,
  input  rst,
  // input control
  input  ins_valid,
  output ins_ready,
  // ready is supplied by the consumer as a bare signal
  input  ready,
  // valid is produced as a bare signal
  output valid
);
  assign valid     = ins_valid;
  assign ins_ready = ready;
endmodule
"""
