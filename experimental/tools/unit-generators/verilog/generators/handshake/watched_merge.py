from generators.handshake.buffers.one_slot_break_r import generate_one_slot_break_r


def generate_watched_merge(name, params):
    """`handshake.watched_merge` -- a merge that tells each writer when its
    token has left: the VHDL generator's watched_merge.py, signal for
    signal.

    SIZE inputs `ins` (element i at bits [i*BITWIDTH +: BITWIDTH]; 0: no
    data), one output `outs`, and one control `left<i>` an input. Input i's
    token passes to the output and a token leaves on `left<i>` in one cycle.
    It is a lazy fork of two on each input in front of a merge with no slot
    behind it, with no channel between the two:

      offer(i)       = ins_valid(i) and left<i> can be taken
      first(i)       = offer(i) and no offer below i   (a merge's selection)
      outs_valid     = some offer
      outs           = ins(i) of the first
      ins_ready(i)   = first(i) and outs_ready
      left<i>_valid  = first(i) and outs_ready

    LEFT_SLOTS = 1: each `left<i>` leaves through a transparent slot (a
    one_slot_break_r), which holds it until it is taken; "can be taken" is
    then the slot's register, and input i's token passes whether or not
    `left<i>` is taken in that cycle. LEFT_SLOTS = 0: "can be taken" is
    `left<i>_ready` itself, and the unit holds nothing.
    """
    size = int(params["size"])
    bitwidth = int(params.get("bitwidth", 0))
    left_slots = int(params.get("left_slots", 0))
    if size < 1:
        raise ValueError(f"{name}: a watched merge of {size} inputs")
    if bitwidth < 0:
        raise ValueError(f"{name}: tokens of {bitwidth} bits")
    if left_slots not in (0, 1):
        raise ValueError(f"{name}: left_slots is 0 or 1, not {left_slots}")
    if params.get("extra_signals", None):
        raise ValueError(f"{name}: a watched merge carries no extra signals")

    slot_name = f"{name}_left_slot"
    dependencies = ""
    if left_slots:
        dependencies = generate_one_slot_break_r(slot_name, {"bitwidth": 0})

    data = bitwidth > 0
    stages = max(1, (size - 1).bit_length())
    lefts = "".join(f""",
  output left{i}_valid,
  input  left{i}_ready""" for i in range(size))
    data_in = f"""
  input  [{size * bitwidth - 1}:0] ins,""" if data else ""
    data_out = f"""
  output [{bitwidth - 1}:0] outs,""" if data else ""

    # the prefix OR: stage 0 one step, stage s doubling the reach
    prefix = ["  assign before0 = {offer[%d:0], 1'b0};" % (size - 2)
              if size > 1 else "  assign before0 = 1'b0;"]
    for s in range(1, stages + 1):
        step = 2 ** (s - 1)
        if step < size:
            prefix.append(
                f"  assign before{s} = before{s - 1} | "
                f"{{before{s - 1}[{size - 1 - step}:0], {step}'b0}};")
        else:
            prefix.append(f"  assign before{s} = before{s - 1};")
    befores = "\n".join(f"  wire [{size - 1}:0] before{s};" for s in range(stages + 1))

    data_logic = ""
    if data:
        terms = " |\n    ".join(
            f"({{{bitwidth}{{first[{i}]}}}} & ins[{i * bitwidth + bitwidth - 1}:{i * bitwidth}])"
            for i in range(size))
        data_logic = f"""
  // the selected input's data: an AND-OR over the one-hot `first`
  assign outs =
    {terms};
"""
    if left_slots:
        watches = "".join(f"""
  {slot_name} left_slot{i} (
    .clk        (clk),
    .rst        (rst),
    .ins_valid  (take[{i}]),
    .ins_ready  (room[{i}]),
    .outs_valid (left{i}_valid),
    .outs_ready (left{i}_ready)
  );""" for i in range(size))
    else:
        watches = "".join(f"""
  assign left{i}_valid = take[{i}];
  assign room[{i}] = left{i}_ready;""" for i in range(size))

    return dependencies + f"""
// Module of watched_merge
//
// A lazy fork on each input and a merge of the forks' first copies, with
// no channel between them: an input offers when it is valid and its `left`
// can be taken (`room`), the first offer wins (a parallel prefix OR, as the
// merge's), and the winner's token, its `left` and the output's transfer
// are one event (`take`).
module {name}(
  input  clk,
  input  rst,
  // the writers' pushes{data_in}
  input  [{size - 1}:0] ins_valid,
  output [{size - 1}:0] ins_ready,
  // the port{data_out}
  output outs_valid,
  input  outs_ready{lefts}
);
  wire [{size - 1}:0] room;
  wire [{size - 1}:0] offer;
  wire [{size - 1}:0] first;
  wire [{size - 1}:0] take;
{befores}

  assign offer = ins_valid & room;
{chr(10).join(prefix)}
  assign first = offer & ~before{stages};{data_logic}
  assign outs_valid = |offer;
  assign take = outs_ready ? first : {size}'b0;
  assign ins_ready = take;
  // the watches{watches}
endmodule
"""
