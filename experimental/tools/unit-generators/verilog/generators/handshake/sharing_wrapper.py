from generators.handshake.buffers.fifo_break_none import generate_fifo_break_none
from generators.handshake.buffers.fifo_break_dv import generate_fifo_break_dv
from generators.handshake.lazy_fork import generate_lazy_fork


def generate_sharing_wrapper(name, params):
    """`handshake.sharing_wrapper`: the logic that selects one access at a
    time to a shared unit and sends each result back to the operation that
    asked, as the VHDL generator's sharing_wrapper.py builds it, unit for
    unit (its support units are data/verilog/support/sharing_support.v).

    For each operation i of the group: a crush_sync joins its operands and
    a credit; a bitscan grants the lowest requesting operation; one-hot
    muxes send the granted operands to the shared unit, valid when any
    operation requests; a FIFO of LATENCY slots (fifo_break_dv) remembers
    which operation each access was for; a one-hot branch sends the shared
    unit's result to that operation, through a FIFO of its credits
    (fifo_break_none) and a lazy fork whose second copy returns the credit.

    As in the VHDL unit, the shared unit's ready (toSharedUnitIn<j>_ready)
    is read nowhere, and neither is the select FIFO's ready: the wrapper
    takes the shared unit to accept an access every cycle (the credits keep
    the select FIFO from overflowing). VHDL declares that ready as an
    output it never drives; here it is the input the exporter connects."""
    bitwidth = params["bitwidth"]
    num_shared_operands = params["num_shared_operands"]
    latency = params["latency"]
    credits = [int(c) for c in str(params["credits"]).split()]
    group_size = len(credits)
    if params.get("extra_signals", None):
        raise ValueError(f"{name}: a sharing wrapper carries no extra signals")

    buff_name = f"{name}_fifo_break_dv"
    lazy_fork_name = f"{name}_lazy_fork"
    dependencies = generate_fifo_break_dv(
        buff_name, {"num_slots": latency, "bitwidth": group_size}) + \
        generate_lazy_fork(lazy_fork_name, {"size": 2, "bitwidth": bitwidth})
    for i, num_credits in enumerate(credits):
        dependencies += generate_fifo_break_none(
            f"{name}_fifo_break_none_{i}",
            {"num_slots": num_credits, "bitwidth": bitwidth})

    n, g, w = num_shared_operands, group_size, bitwidth
    ports = ["  input  clk", "  input  rst"]
    for i in range(g):
        for j in range(n):
            ports += [f"  input  [{w - 1}:0] op{i}in{j}",
                      f"  input  op{i}in{j}_valid",
                      f"  output op{i}in{j}_ready"]
    for i in range(g):
        ports += [f"  output [{w - 1}:0] op{i}out0",
                  f"  output op{i}out0_valid",
                  f"  input  op{i}out0_ready"]
    for j in range(n):
        ports += [f"  output [{w - 1}:0] toSharedUnitIn{j}",
                  f"  output toSharedUnitIn{j}_valid",
                  f"  input  toSharedUnitIn{j}_ready"]
    ports += [f"  input  [{w - 1}:0] fromSharedUnitOut0",
              "  input  fromSharedUnitOut0_valid",
              "  output fromSharedUnitOut0_ready"]

    body = []
    # the operations' synchronizers: operands and a credit (data zero)
    for i in range(g):
        ins = ", ".join([f"{w}'b0"] + [f"op{i}in{j}" for j in reversed(range(n))])
        valids = ", ".join([f"credit{i}_out0_valid"] +
                           [f"op{i}in{j}_valid" for j in reversed(range(n))])
        body.append(f"""
  wire [{(n + 1) * w - 1}:0] sync{i}_outs;
  wire sync{i}_out0_valid;
  wire [{n}:0] sync{i}_ins_ready;
  wire credit{i}_out0_valid, credit{i}_out0_ready;
  crush_sync #(.NUM_OPERANDS({n + 1}), .DATA_WIDTH({w})) sync{i} (
    .ins        ({{{ins}}}),
    .ins_valid  ({{{valids}}}),
    .ins_ready  (sync{i}_ins_ready),
    .outs       (sync{i}_outs),
    .outs_valid (sync{i}_out0_valid),
    .outs_ready (arbiter_out[{i}])
  );""" + "".join(f"""
  assign op{i}in{j}_ready = sync{i}_ins_ready[{j}];""" for j in range(n)) + f"""
  assign credit{i}_out0_ready = sync{i}_ins_ready[{n}];""")
    requests = ", ".join(f"sync{i}_out0_valid" for i in reversed(range(g)))
    head = f"""
  wire [{g - 1}:0] arbiter_out;
  wire arbiter_out_valid;
  wire [{g - 1}:0] requests = {{{requests}}};
  wire [{g - 1}:0] cond_buffer_out0_data;
  wire cond_buffer_out0_valid, cond_buffer_out0_ready;"""
    # the muxes of the shared unit's operands
    for j in range(n):
        ins = ", ".join(f"sync{i}_outs[{j * w + w - 1}:{j * w}]" for i in reversed(range(g)))
        body.append(f"""
  wire [{w - 1}:0] mux{j}_out0_data;
  crush_oh_mux #(.MUX_WIDTH({g}), .DATA_WIDTH({w})) mux{j} (
    .ins  ({{{ins}}}),
    .sel  (arbiter_out),
    .outs (mux{j}_out0_data)
  );""")
    body.append(f"""
  bitscan #(.SIZE({g})) arbiter (
    .request (requests),
    .grant   (arbiter_out)
  );
  // or_n
  assign arbiter_out_valid = |requests;
""" + "".join(f"""
  assign toSharedUnitIn{j} = mux{j}_out0_data;
  assign toSharedUnitIn{j}_valid = arbiter_out_valid;""" for j in range(n)) + f"""

  {buff_name} cond_buffer (
    .clk        (clk),
    .rst        (rst),
    .ins        (arbiter_out),
    .ins_valid  (arbiter_out_valid),
    .ins_ready  (),
    .outs       (cond_buffer_out0_data),
    .outs_valid (cond_buffer_out0_valid),
    .outs_ready (cond_buffer_out0_ready)
  );

  wire [{g * w - 1}:0] branch0_outs;
  wire [{g - 1}:0] branch0_outs_valid;
  wire [{g - 1}:0] branch0_outs_ready;
  crush_oh_branch #(.BRANCH_WIDTH({g}), .DATA_WIDTH({w})) branch (
    .ins        (fromSharedUnitOut0),
    .ins_valid  (fromSharedUnitOut0_valid),
    .ins_ready  (fromSharedUnitOut0_ready),
    .outs       (branch0_outs),
    .outs_valid (branch0_outs_valid),
    .outs_ready (branch0_outs_ready),
    .sel        (cond_buffer_out0_data),
    .sel_valid  (cond_buffer_out0_valid),
    .sel_ready  (cond_buffer_out0_ready)
  );""")
    for i in range(g):
        body.append(f"""
  wire [{w - 1}:0] out_buffer{i}_out0_data;
  wire out_buffer{i}_out0_valid, out_buffer{i}_out0_ready;
  {name}_fifo_break_none_{i} out_buffer{i} (
    .clk        (clk),
    .rst        (rst),
    .ins        (branch0_outs[{i * w + w - 1}:{i * w}]),
    .ins_valid  (branch0_outs_valid[{i}]),
    .ins_ready  (branch0_outs_ready[{i}]),
    .outs       (out_buffer{i}_out0_data),
    .outs_valid (out_buffer{i}_out0_valid),
    .outs_ready (out_buffer{i}_out0_ready)
  );

  wire [{2 * w - 1}:0] out_fork{i}_outs;
  wire [1:0] out_fork{i}_outs_valid;
  wire out_fork{i}_out1_ready;
  {lazy_fork_name} out_fork{i} (
    .clk        (clk),
    .rst        (rst),
    .ins        (out_buffer{i}_out0_data),
    .ins_valid  (out_buffer{i}_out0_valid),
    .ins_ready  (out_buffer{i}_out0_ready),
    .outs       (out_fork{i}_outs),
    .outs_valid (out_fork{i}_outs_valid),
    .outs_ready ({{out_fork{i}_out1_ready, op{i}out0_ready}})
  );

  crush_credit_dataless #(.NUM_CREDITS({credits[i]})) credit{i} (
    .clk        (clk),
    .rst        (rst),
    .ins_valid  (out_fork{i}_outs_valid[1]),
    .ins_ready  (out_fork{i}_out1_ready),
    .outs_valid (credit{i}_out0_valid),
    .outs_ready (credit{i}_out0_ready)
  );

  assign op{i}out0 = out_fork{i}_outs[{w - 1}:0];
  assign op{i}out0_valid = out_fork{i}_outs_valid[0];""")

    return dependencies + f"""
// Module of sharing_wrapper
module {name}(
{(","+chr(10)).join(ports)}
);
{head}
{"".join(body)}
endmodule
"""
