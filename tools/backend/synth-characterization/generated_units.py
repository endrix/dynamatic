# The units of a generator RTL config (data/rtl-config-vhdl.json), as
# export-rtl instantiates them.
#
# A circuit exported by export-rtl is made of these generators' RTL, not of
# the hand-written files rtl-config-vhdl-vivado.json lists: a fork in an
# exported design is `vhdl-unit-generator.py -t fork`, written at its size and
# width. A model measured on the hand-written files describes RTL no exported
# design contains, so a characterization for a design flow reads this config.
# Where this config lists a generic entity ahead of a unit's generator, the
# entity is the generator's logic without extra signals, and the unit is
# measured from the generator (main.py, generated_entries). The units of a
# state register's loop (STATE_LOOP) are the exception: less than their
# generator's logic, not measured, and bounded by the generic unit's model.
#
# A generator entry has no generics. export-rtl fills its command's variables
# -- from the operation's attributes (the entry's `parameters`: SIZE,
# PREDICATE, BUFFER_TYPE, ...) and from its port types (BITWIDTH,
# DATA_BITWIDTH, ..., and EXTRA_SIGNALS, which no entry declares) -- and the
# generator bakes them into the RTL. Each point of the sweep is then a unit of
# its own, generated and characterized at the one width it was written at,
# the way the sequential divider and multiplier are (utils.impl_variants).

import math
import re

from utils import parameters_ranges, dataless_units

# The variables a command names that are not the unit's: where to write it.
PATH_VARIABLES = ("DYNAMATIC", "OUTPUT_DIR", "MODULE_NAME")

# What export-rtl writes for a channel that carries no extra signal
# (RTL.cpp's serializeExtraSignals); the shell that runs the command removes
# the quotes, and the generator reads a dictionary.
NO_EXTRA_SIGNALS = "'{}'"

# The values an attribute is swept over, for an entry that declares it. A
# unit name has one entry in the model, so the delays are reduced over the
# values with the maximum, as over the six hand-written buffers: the model
# never says a path is shorter than some instance makes it.
#
#   SIZE       the base entry's size, the one the hand-written
#              characterization used (parameters_ranges); the other sizes
#              are entries of their own (SIZES below).
#   PREDICATE  every integer comparison: an equality is a tree of XORs, an
#              order is a carry chain, and both are `handshake.cmpi`.
#   TEHB       a mux or merge with and without its output buffer.
#   IMPL       the implementation named after the unit: the pipelined one.
#              The sequential divider and multiplier are models of their own
#              (utils.impl_variants), and an entry that asks for IMPL
#              "sequential" is theirs.
#   STEP       unused by a pipelined multiplier.
#   ANTITOKEN_DEPTH  a select's default, one antitoken. (The generator's
#              select counts antitokens in a state machine; without extra
#              signals this depth is the generic entity handshake_select, two
#              registers, which the generator's logic stands for here.)
#   KILL_DROP  a load with and without the count of the words it drops on a
#              kill: another circuit (HandshakeToHW sets it on a load in a
#              kill domain), an entry of its own (VARIANT_KEYS), not reduced
#              into the base entry, which stays the plain load every other
#              design has.
#   KILL_AT_VALID  a commit whose kill comes when its token is first offered
#              (a flip-flop more, the kill from the valid alone) and the
#              transfer's: another circuit, an entry of its own as KILL_DROP's
#              (`handshake.commit.at_valid`).
ATTRIBUTE_VALUES = {
    "SIZE": parameters_ranges["SIZE"],
    "PREDICATE": ["eq", "ne", "ult", "ule", "ugt", "uge",
                  "slt", "sle", "sgt", "sge"],
    "TEHB": [0, 1],
    "IMPL": ["pipelined"],
    "STEP": [1],
    "ANTITOKEN_DEPTH": [1],
    "KILL_DROP": [0, 1],
    "KILL_AT_VALID": [0, 1],
}

# The attributes that, set, make a point another circuit with an entry of its
# own, `<name>.<suffix>`, rather than one more instance the base entry
# reduces over: attribute -> suffix.
VARIANT_KEYS = {
    "KILL_DROP": "kill_drop",
    "KILL_AT_VALID": "at_valid",
}


def variant_key(unit_name, variables):
    """The model key of a point that VARIANT_KEYS sends to an entry of its
    own, or None for a point of the base entry."""
    for name, suffix in VARIANT_KEYS.items():
        if int(variables.get(name, 0) or 0):
            return f"{unit_name}.{suffix}"
    return None


# The sizes a unit with a SIZE attribute is characterized at, each an entry
# `<name>.size.<N>` of its own: a fork's ready is an AND over its outputs and
# a mux's data a select over its inputs, so the delays grow with the
# size, and a design's forks reach two hundred outputs. TimingDatabase's
# getModel times an op by the smallest size at or above its own. Past the
# base size, a unit is written at the widths SIZED_WIDTHS only: a width is
# also looked up at the smallest one at or above it, and every size times
# the sweep's widths would be most of the run.
SIZES = [2, 3, 4, 8, 16, 32, 64, 128, 256]
SIZED_WIDTHS = [1, 8, 32, 64]


# THE RACE (`handshake.race`) is written at a structure, not at a size: its
# CANDIDATES name what each candidate reads and after whom it comes. An entry
# `handshake.race.size.<N>` times a race of at most N inputs (tokens and
# flags together) and N candidates (TimingDatabase's getUnitSize takes the
# larger of the two: each shape below has N inputs and at most N
# candidates), so each size is characterized at the nests a lowering makes
# of N inputs, and the model keeps the maximum over them, as over any unit's
# instances: a chain of priorities over one flag each (the deepest `after`),
# an F of N guards (the widest tie between winners), a guard over every flag
# (the widest AND), a chain of priorities over tokens (the hold's P over a
# settled network, at any width), and a mixed nest -- a token first, then
# guards over two flags, one of them negated, in turn P and F, as the
# per-state decisions of picorv32's Cpu are. A nest whose flag candidates
# need more distinct payloads than the width holds is not written at that
# width (each shape's payloads are distinct and non-zero; alternatives, two
# candidates of one payload, add candidates and no input, and are not
# characterized apart: getUnitSize counts them). The sizes go to 128:
# TimingDatabase times a larger op by the largest entry, a lower bound for
# it, and the cut and the placer would take such a race for fitting where
# it may not.
RACE_UNIT = "handshake.race"
RACE_SIZES = [2, 3, 4, 8, 16, 32, 64, 128]


def race_shapes(size):
    """The nests of `size` inputs the race is characterized at: name ->
    (tokens, flags, candidates as dicts with payload rank or token, flags,
    unless, after). A flag candidate's payload is given as its rank among the
    flag candidates (0, 1, ...), made a value at a width by race_encoding."""
    shapes = {}
    n = size
    # P(g(f0), P(g(f1), ...)): candidate k after every one before it
    shapes["chain"] = (0, n, [{"rank": k, "flags": [k], "unless": [],
                               "after": list(range(k))} for k in range(n)])
    # F(g(f0), ..., g(fn-1)): no order
    shapes["f"] = (0, n, [{"rank": k, "flags": [k], "unless": [], "after": []}
                          for k in range(n)])
    # one guard over every flag, the last negated
    shapes["guard"] = (0, n, [{"rank": 0, "flags": list(range(n - 1)) if n > 1 else [0],
                               "unless": [n - 1] if n > 1 else [], "after": []}])
    # P(t0, P(t1, ...)): the priority chain over tokens
    shapes["tokens"] = (n, 0, [{"token": k, "flags": [], "unless": [],
                                "after": list(range(k))} for k in range(n)])
    # a token, then guards over two flags in turn P and F
    flags = n - 1
    cands = [{"token": 0, "flags": [], "unless": [], "after": []}]
    done = [0]
    f, rank = 0, 0
    while f < flags:
        group = []
        for _ in range(2):  # an F of two guards, after everything before
            if f >= flags:
                break
            unless = [f + 1] if f + 1 < flags else []
            group.append({"rank": rank, "flags": [f], "unless": unless,
                          "after": list(done)})
            rank += 1
            f += 2 if unless else 1
        cands.extend(group)
        done += list(range(len(cands) - len(group), len(cands)))
    if flags > 0:
        shapes["mixed"] = (1, flags, cands)
    return shapes


def race_encoding(cands, width):
    """CANDIDATES (RaceOp::getCandidatesEncoding) of a shape at `width`: a
    flag candidate's payload one-hot where the width holds one bit each, its
    rank + 1 otherwise; None when the width cannot tell the candidates
    apart."""
    ranks = [c["rank"] for c in cands if "rank" in c]
    if ranks and len(ranks) > 2 ** width - 1:
        return None
    onehot = len(ranks) <= width
    parts = []
    for c in cands:
        if "token" in c:
            field = f"t{c['token']}"
        else:
            field = f"p{(1 << c['rank']) if onehot else c['rank'] + 1}"
        for letter, key in (("f", "flags"), ("u", "unless"), ("a", "after")):
            if c[key]:
                field += f":{letter}" + ",".join(map(str, c[key]))
        parts.append(field)
    return "/".join(parts)


def race_points(entries, widths, sizes):
    """Every race the sweep characterizes: (entry, variables, width) per
    shape, size and width, `SIZE` its inputs (which keys its entry), `SHAPE`
    the nest's name (which the command does not read). A form the
    configuration pins with `eq` is written at each point when VARIANT_KEYS
    sends it to an entry of its own, and skipped otherwise: its points would
    be reduced into the plain race's entry, moving it by synthesis noise.
    REOPEN_AFTER_TAKEN, a race whose inputs reopen only after its answer was
    taken, is such a form -- it is timed by the plain race's entry
    (TimingDatabase::getModel) -- so only the plain race is characterized."""
    result = []
    for entry in entries:
        fixed = {param["name"]: param["eq"]
                 for param in entry.get("parameters", []) if "eq" in param}
        if any(name not in VARIANT_KEYS for name in fixed):
            continue
        for size in sizes:
            point_widths = widths if size == sizes[0] else SIZED_WIDTHS
            for name, (nt, nf, cands) in race_shapes(size).items():
                for width in point_widths:
                    encoding = race_encoding(cands, width)
                    if encoding is None:
                        continue
                    variables = dict(fixed)
                    variables.update({"SIZE": size, "SHAPE": name,
                                      "SIZE_TOKENS": nt, "SIZE_FLAGS": nf,
                                      "CANDIDATES": encoding,
                                      "BITWIDTH": width,
                                      "EXTRA_SIGNALS": NO_EXTRA_SIGNALS})
                    missing = command_variables(entry["generator"]) - set(variables)
                    assert not missing, f"{RACE_UNIT}: nothing fills {sorted(missing)}"
                    result.append((entry, variables, width))
    return result


# THE ELASTIC ROUND'S STATE AND ITS VIEW QUEUES. Both are written at a
# structure too, and neither has one width to sweep: a view queue's delays
# grow with its readers (`ins_ready` is an OR over their takes and the grant
# a priority over them) and with its slots (the answer's mux reads one of
# them), a state store's with the writers of a field (its next value is the
# OR of each writer's slice) and with its fields (the answer puts them side
# by side). A size is one number, so each unit's shapes put the size in one
# dimension at a time and the model keeps the maximum over them, as over any
# unit's instances: `one` is a size's writers over one field and `fields` a
# size's fields with one writer each, so an op whose larger dimension is N is
# bounded by the shapes of size N. getUnitSize takes that larger dimension.
VIEW_QUEUE_UNIT = "handshake.view_queue"
STATE_STORE_UNIT = "handshake.state_store"

# The units whose generator bakes a structure rather than a width alone, and
# whose points a function of their own writes.
STRUCTURE_UNITS = (RACE_UNIT, VIEW_QUEUE_UNIT, STATE_STORE_UNIT)

# A view queue's readers or slots, and a state store's write ports, fields
# or read ports. A round reads a queue once per action that takes from the
# port, and writes a field from every action that sets it: picorv32's
# `reg_op1` is written by 11 actions, and an actor's state reaches 132
# fields (the SNN designs), so the sizes go past what the units are usually
# built at. Past the largest, TimingDatabase::getModel takes the largest
# entry with a remark, which is a lower bound and not a bound.
VIEW_QUEUE_SIZES = [1, 2, 4, 8, 16, 32]
# The state store stops at 128 because of what the measurement costs, not
# because a larger one cannot be built: a shape's ports grow with its size,
# and OpenSTA reports a path between groups of them, so on ASAP7 the size-64
# points take four minutes together, the size-128 points twenty-four, and the
# size-256 points over seventy-seven. The SNN designs build a store of 132
# fields, which therefore takes the size-128 entry with
# TimingDatabase::getModel's remark -- a lower bound, and over in the fields
# alone, the dimension whose cost is fan-out.
STATE_STORE_SIZES = [1, 2, 4, 8, 16, 32, 64, 128]
# The largest size written with all three write channels on every port
# (`state_store_shapes`, the `three` shape).
THREE_CHANNEL_MAX = 64


def view_queue_depths(size):
    """The depths a view queue of `size` is written at, so that the maximum
    over them bounds every depth up to `size`.

    The depth is not monotone in the delays: `mem((head + t) mod n)` and the
    head's wrap are cheap when `n` is a power of two and dearest just above
    one. Measured on ASAP7 SLVT at 16 bits, two readers, the ready into the
    registers is 154 ps at 8 slots, 121 at 16 and 125 at 64, against 192 at
    9, 214 at 17 and 244 at 33. So a set of round depths does not bound a
    design's: 18 slots (184 ps) is under 9 (192), and a model built from 1,
    2, 8 and 18 understated the 9-slot queues of the SNN designs by 38 ps.
    The depths are therefore 1, every `2**j + 1` up to the size (the dearest
    of each class) and the size itself."""
    depths = {1, size}
    j = 0
    while 2 ** j + 1 <= size:
        depths.add(2 ** j + 1)
        j += 1
    return sorted(depths)


def view_queue_shapes(size):
    """The view queues of `size` that are characterized: name -> (num_slots,
    READERS, PEEK).

    A queue is sized by the larger of its readers and its slots
    (getUnitSize), and the two cost in different places -- the readers an OR
    over their takes and a priority among them, the slots the answer's
    multiplexer and the head's arithmetic -- so each shape puts the size in
    one of them and the maximum is kept over the shapes: `readers<N>` is N
    readers over the shallowest queue, and each `slots<D>` is a depth up to
    N with two readers (one where the size is one).

    PEEK 0 answers with the count alone, 1 with the count and the first
    token. A slotless queue is peeked too, at the token `ins` is offering:
    that peek is a combinational path from `ins` to the answer the queue
    otherwise has none of, and leaving it out understated the slotless
    queues of the SNN designs (which all ask for one) on every class -- 9.6
    ps of data delay against none, and 102 against 68 ps out of the
    registers. A peek above one is not characterized: no exported design
    asks for one, and a round peeks as many tokens as a guard reads.

    A reader of a rate above one takes its tokens serially and waits for the
    whole rate, which is what the front emits for an action that reads
    several tokens of a port (EsaToHandshake, rule N2). It is a circuit of
    its own: an `owe` counter per such reader and the `can`/`dlv`/`last`
    logic around it, which no reader of rate one has, and with a peeked view
    it is the dearest shape of the unit. A rate above one that is NOT serial
    cannot come from the front, and is not characterized; neither is a rate
    above the size.

    The depth and the reader do not cost in separate places, so every depth
    is written against each kind of reader rather than one dimension at a
    time: `mem((head + t) mod n)` is bit masking when `n` is a power of two
    and an add with a conditional subtract otherwise, and a reader that owes
    tokens drives that arithmetic from its own counter. A reader cannot take
    more tokens than the queue holds, so each depth carries a serial reader
    of its own depth's rate. A serial reader over three slots measures 233 ps
    into the registers on ready where the same reader over four measures 134, and four readers over two slots measure
    136 where four over four measure 134 -- so a shape that puts the size in
    one dimension and leaves the other round is not a bound for the pair. An
    earlier set that did missed it by 99 ps."""
    shapes = {}
    few = ",".join(["1"] * min(2, size))
    many = ",".join(["1"] * size)
    for peek in (0, 1):
        suffix = "peek" if peek else ""
        # the size in the readers, over the shallowest queue that holds a token
        shapes[f"readers{size}{suffix}"] = (1, many, peek)
        # the slotless form, an entry of its own, sized by its readers alone
        shapes[f"slots0{suffix}"] = (0, many, peek)
        # every depth the size reaches, against each kind of reader
        for depth in view_queue_depths(size):
            # the readers a round usually gives one
            shapes[f"slots{depth}{suffix}"] = (depth, few, peek)
            if size > 1:
                # the size in the readers as well as in the depth
                shapes[f"slots{depth}readers{suffix}"] = (depth, many, peek)
                # one reader taking a whole rate serially, beside one of
                # rate one. The rate is the depth: a reader cannot take more
                # tokens than the queue holds (the generator refuses it), so
                # the depth is both the deepest answer and the widest `owe`
                # counter the shape can carry.
                if depth > 1:
                    shapes[f"slots{depth}serial{suffix}"] = (
                        depth, f"{depth}sw,1", peek)
    return shapes


def view_queue_points(entries, widths, sizes):
    """Every view queue the sweep characterizes: (entry, variables, width)
    per shape, size and width. `SIZE` is the readers, which keys the entry;
    a shape with no slot goes to the no-slot entry (NO_SLOT_SUFFIX), which
    the model looks up for such a queue (TimingDatabase::getModel)."""
    result = []
    for entry in entries:
        for size in sizes:
            point_widths = widths if size == sizes[0] else SIZED_WIDTHS
            for name, (slots, readers, peek) in view_queue_shapes(size).items():
                for width in point_widths:
                    variables = {"NUM_SLOTS": slots, "READERS": readers,
                                 "PEEK": peek, "VIEW": 1, "SIZE": size,
                                 "SHAPE": name, "BITWIDTH": width}
                    missing = command_variables(entry["generator"]) - set(variables)
                    assert not missing, \
                        f"{VIEW_QUEUE_UNIT}: nothing fills {sorted(missing)}"
                    result.append((entry, variables, width))
    return result


def state_store_shapes(size, width):
    """The state stores of `size` that are characterized: name -> the
    generator's parameters.

    A store is sized by the largest of its write ports, its fields and its
    read ports (getUnitSize), and the three cost in different places, so each
    shape puts the size in one of them and the maximum is kept over the
    shapes:

      writers  one field of `width` bits and `size` write ports, all writing
               it: the deepest OR a field's next value is, which is what a
               wide variable written by many actions costs (picorv32's
               `reg_op1` is written by eleven actions).
      fields   `size` fields of `width` bits, one write port each, answered
               by one read port: the widest answer, and the shallowest OR.
               The SNN designs build a store of 132 fields.
      reads    `size` read ports over a few fields, each answering all of
               them: the registers drive one answer a port, so this is the
               fan-out the answers cost. Exported designs build three.
      fsm      a field and an FSM field, `size` ports moving both through a
               `next` and a `go`: a round's schedule state beside a variable,
               which is the form every exported store's FSM port has.
      three    `size` ports carrying all three channels at once, a `set`, a
               `next` and a `go`. A port takes its channels together, so the
               AND over them is on every write path: at size two this
               measures a valid-to-ready of 29 ps where a one-channel port
               measures 10. No exported design builds one yet, and the op's
               description presents it as the ordinary round form.
      array    a register array of `size` elements of `width` bits, written
               by index: the index compared at every element and an enable a
               piece.

    Every write port carries a `go` (`write_go`), as every port of every
    exported store does: the port's channels are taken together, so a shape
    without one measures a shorter AND than any real store has.

    A field with no writer is folded away by synthesis, so each shape writes
    every field it answers -- an earlier `reads` wrote only the first, which
    left the others constant and made the shape measure the same delays at
    every size."""
    import math
    shapes = {}
    shapes["writers"] = dict(
        field_widths=[width], field_inits=[0], fsm_field=-1, field_array=[],
        field_elem=[], read_fields=[[0]], set_widths=[width] * size,
        write_set=list(range(size)), write_next=[-1] * size,
        write_go=list(range(size)),
        write_items=[[0, width, 0, 0] for _ in range(size)],
        write_floats=[[] for _ in range(size)])
    shapes["fields"] = dict(
        field_widths=[width] * size, field_inits=[0] * size, fsm_field=-1,
        field_array=[], field_elem=[], read_fields=[list(range(size))],
        set_widths=[width] * size, write_set=list(range(size)),
        write_next=[-1] * size, write_go=list(range(size)),
        write_items=[[0, width, 0, k] for k in range(size)],
        write_floats=[[] for _ in range(size)])
    answered = min(4, size)
    shapes["reads"] = dict(
        field_widths=[width] * answered, field_inits=[0] * answered,
        fsm_field=-1, field_array=[], field_elem=[],
        read_fields=[list(range(answered)) for _ in range(size)],
        # one port writing every field it answers, so none is folded away
        set_widths=[width * answered], write_set=[0], write_next=[-1],
        write_go=[0],
        write_items=[[q for k in range(answered)
                      for q in (k * width, width, 0, k)]],
        write_floats=[[]])
    fsm_width = max(1, math.ceil(math.log2(size + 1)))
    shapes["fsm"] = dict(
        field_widths=[width, fsm_width], field_inits=[0, 0], fsm_field=1,
        field_array=[-1, -1], field_elem=[0, 0], read_fields=[[0, 1]],
        set_widths=[], write_set=[-1] * size,
        write_next=list(range(size)), write_go=list(range(size)),
        write_items=[[] for _ in range(size)],
        write_floats=[[] for _ in range(size)])
    # All three channels on every port. Only up to THREE_CHANNEL_MAX: the
    # shape is the one a port's own AND grows with, and that AND is three
    # inputs whatever the port count, while the OR over the writers that
    # follows it is what `writers` and `fsm` measure at every size. Above
    # that the point is also the dearest in the sweep -- 128 ports of a
    # `set`, a `next` and a `go` at 64 bits is 384 channels, and OpenSTA
    # reports a path between groups of them for an hour, where every other
    # size-128 point together takes twenty-four minutes.
    if size <= THREE_CHANNEL_MAX:
        shapes["three"] = dict(
            field_widths=[width, fsm_width], field_inits=[0, 0], fsm_field=1,
            field_array=[-1, -1], field_elem=[0, 0], read_fields=[[0, 1]],
            set_widths=[width] * size, write_set=list(range(size)),
            write_next=list(range(size)), write_go=list(range(size)),
            write_items=[[0, width, 0, 0] for _ in range(size)],
            write_floats=[[] for _ in range(size)])
    index_width = max(1, math.ceil(math.log2(size)))
    shapes["array"] = dict(
        field_widths=[width] * size, field_inits=[0] * size, fsm_field=-1,
        field_array=[0] * size, field_elem=list(range(size)),
        read_fields=[list(range(size))],
        set_widths=[1 + index_width + width], write_set=[0],
        write_next=[-1], write_go=[0],
        write_items=[[0, 1, 1, 0,
                      1, index_width, 2, 0,
                      1 + index_width, width, 3, 0]],
        write_floats=[[]])
    return shapes


def state_store_points(entries, widths, sizes):
    """Every state store the sweep characterizes: (entry, variables, width)
    per shape, size and width. `SIZE` is the largest of the write ports, the
    fields and the read ports, which keys the entry."""
    result = []
    for entry in entries:
        for size in sizes:
            point_widths = widths if size == sizes[0] else SIZED_WIDTHS
            for width in point_widths:
                for name, params in state_store_shapes(size, width).items():
                    variables = {key.upper(): value
                                 for key, value in params.items()}
                    variables.update({"SIZE": size, "SHAPE": name,
                                      "BITWIDTH": width})
                    missing = command_variables(entry["generator"]) - set(variables)
                    assert not missing, \
                        f"{STATE_STORE_UNIT}: nothing fills {sorted(missing)}"
                    result.append((entry, variables, width))
    return result


# A view queue with no slot is another circuit, and the model gives it an
# entry of its own; a slotted one is the base entry's.
NO_SLOT_SUFFIX = "no_slot"


def structure_sizes(unit_name):
    """The sizes a structured unit is characterized at, or None for a unit
    that is not one."""
    if unit_name == RACE_UNIT:
        return RACE_SIZES
    if unit_name == VIEW_QUEUE_UNIT:
        return VIEW_QUEUE_SIZES
    if unit_name == STATE_STORE_UNIT:
        return STATE_STORE_SIZES
    return None


def structure_base(unit_name, variables):
    """The model key a structured unit's point is an entry of, before its
    size: a view queue with no slot is the no-slot entry's."""
    if (unit_name == VIEW_QUEUE_UNIT
            and not int(variables.get("NUM_SLOTS", 1))):
        return f"{unit_name}.{NO_SLOT_SUFFIX}"
    return unit_name


def size_key(unit_name, size):
    """The model key of a unit's entry at one size."""
    return f"{unit_name}.size.{size}"


def base_size(entries):
    """
    The size a sized unit's base entry is characterized at, with every width:
    parameters_ranges' (2), or the smallest the unit has when its entry says
    a smaller one is legal (`lb`): a stand-in takes one kill or more, and one
    is what most have.
    """
    size = ATTRIBUTE_VALUES["SIZE"][0]
    for entry in entries:
        for param in entry.get("parameters", []):
            if param["name"] == "SIZE" and "lb" in param:
                size = min(size, int(param["lb"]))
    return size


def sizes_of(entries):
    """The sizes a sized unit is characterized at: its base size, then every
    larger one of SIZES."""
    base = base_size(entries)
    return [base] + [size for size in SIZES if size > base]


def base_unit(key):
    """The unit a model key is an entry of: `handshake.fork.size.8` is
    `handshake.fork`'s."""
    return re.sub(r"\.size\.\d+$", "", key)


# A buffer's six types are one unit, `handshake.buffer`, whose base entry
# reduces over them; each type has an entry of its own too,
# `handshake.buffer.ONE_SLOT_BREAK_R`, since the types share no path: an
# opaque slot registers its data and valid, a transparent one passes them
# through a multiplexer its register selects.
def type_key(unit_name, buffer_type):
    """The model key of a buffer type's entry."""
    return f"{unit_name}.{buffer_type}"


def type_base(key):
    """The unit a buffer type's entry is an entry of: `handshake.buffer.
    ONE_SLOT_BREAK_R` is `handshake.buffer`'s."""
    return re.sub(r"\.(ONE_SLOT|FIFO|SHIFT_REG)_[A-Z_]+$", "", key)


# A buffer's type decides its slots and its data-to-valid latency, which the
# buffer operation's verifier holds to (HandshakeOps.cpp, BufferOp::verify),
# so the three are swept together: the six types the hand-written
# characterization had a file for, at the depth it used for a FIFO.
BUFFER_CONFIGS = [
    {"BUFFER_TYPE": "ONE_SLOT_BREAK_DV", "NUM_SLOTS": 1, "DV_LATENCY": 1},
    {"BUFFER_TYPE": "ONE_SLOT_BREAK_R", "NUM_SLOTS": 1, "DV_LATENCY": 0},
    {"BUFFER_TYPE": "ONE_SLOT_BREAK_DVR", "NUM_SLOTS": 1, "DV_LATENCY": 1},
    {"BUFFER_TYPE": "FIFO_BREAK_NONE", "NUM_SLOTS": 2, "DV_LATENCY": 0},
    {"BUFFER_TYPE": "FIFO_BREAK_DV", "NUM_SLOTS": 2, "DV_LATENCY": 1},
    {"BUFFER_TYPE": "SHIFT_REG_BREAK_DV", "NUM_SLOTS": 2, "DV_LATENCY": 2},
]
BUFFER_ATTRIBUTES = ("BUFFER_TYPE", "NUM_SLOTS", "DV_LATENCY")


def type_variables(unit_name, width, size):
    """
    The variables export-rtl derives from a unit's port types
    (RTLMatch::registerParameters in lib/Support/RTL/RTL.cpp), for a unit
    whose data channels carry `width` bits.

    Args:
        unit_name (str): the operation, `handshake.fork`.
        width (int): the data width.
        size (int): the number of inputs or outputs a sized unit has.

    Returns:
        dict: variable name -> value.
    """
    index = max(1, math.ceil(math.log2(size))) if size > 1 else 1
    if unit_name in ("handshake.mux", "handshake.control_merge"):
        return {"DATA_BITWIDTH": width, "INDEX_BITWIDTH": index}
    if unit_name in ("handshake.load", "handshake.store"):
        return {"DATA_BITWIDTH": width,
                "ADDR_BITWIDTH": parameters_ranges["ADDR_TYPE"][0]}
    return {"BITWIDTH": width}


def substitute(command, variables):
    """
    Fill a generator command's variables, `$NAME` or `${NAME}`.

    export-rtl substitutes them with one regular expression per name; the
    longest names go first here, and a name only matches as a whole word, so
    that `$SIZE` cannot eat the start of `$SIZE_WIDTH`.

    Args:
        command (str): the entry's generator command.
        variables (dict): name -> value.

    Returns:
        str: the command, with every variable named in `variables` filled.
    """
    for name in sorted(variables, key=len, reverse=True):
        command = re.sub(r"\$\{?" + re.escape(name) + r"\}?(?![A-Za-z0-9_])",
                         str(variables[name]).replace("\\", "\\\\"), command)
    return command


def command_variables(command):
    """The unit's variables a generator command names (not the paths)."""
    names = set(re.findall(r"\$\{?([A-Za-z_][A-Za-z0-9_]*)", command))
    return names - set(PATH_VARIABLES)


# The variables only export-rtl's reading of the port types fills.
TYPE_VARIABLES = {"BITWIDTH", "DATA_BITWIDTH", "INDEX_BITWIDTH",
                  "ADDR_BITWIDTH", "EXTRA_SIGNALS"}


def bakes_types(entry):
    """
    Whether an entry is a generator that writes the unit at its port types.

    Such an entry has no width generic to sweep in a wrapper. The generators
    the hand-written config names (rtl-cmpi-generator and the like) copy a
    file with generics and fill only the predicate, and are not this; nor are
    the sequential units of utils.impl_variants, which say their own widths.
    """
    if "generic" in entry or "bitwidths" in entry or not entry.get("generator"):
        return False
    # A structured unit's generator names none of the type variables: its
    # widths are inside its structure (a state store's FIELD_WIDTHS), or it
    # takes its width under another name.
    if entry.get("name") in STRUCTURE_UNITS:
        return True
    # A unit with no data takes its size alone (`kill_or`): its generator
    # writes it at that size all the same.
    return bool(command_variables(entry["generator"]) & (TYPE_VARIABLES | {"SIZE"}))


def reference_latency(latency_table):
    """
    The cycles a reference model gives a unit: the operation's LATENCY
    attribute, which the compiler sets from the same table. The table maps a
    retiming path, then a width, then a delay to cycles; a pipelined unit has
    one value.

    Args:
        latency_table (dict): the unit's `latency` entry, or None.

    Returns:
        int: the cycles, 0 for a unit with no table.
    """
    cycles = [c for by_width in (latency_table or {}).values()
              for by_delay in by_width.values() for c in by_delay.values()]
    return int(max(cycles)) if cycles else 0


def entry_matches(entry, attributes):
    """
    Whether an entry is the one export-rtl would pick for these attributes:
    every parameter it constrains with `eq` has that value.
    """
    for param in entry.get("parameters", []):
        if "eq" in param and str(attributes.get(param["name"])) != str(param["eq"]):
            return False
    return True


def points(entries, widths, latency_table=None, sizes=None):
    """
    Every instance of a unit the sweep characterizes.

    Args:
        entries (list): the config's entries for one unit name, in order
            (export-rtl takes the first that matches).
        widths (list): the data widths to write it at.
        latency_table (dict): the unit's latency in the reference model, for
            a unit with a LATENCY attribute.
        sizes (list): the sizes to write a unit with a SIZE attribute at;
            the base size alone when None. Past the base size (base_size),
            the widths are SIZED_WIDTHS.

    Returns:
        list: (entry, variables, width) per instance; `variables` fills the
            entry's command.
    """
    unit_name = entries[0]["name"]
    if unit_name == RACE_UNIT:
        return race_points(entries, widths, sizes or RACE_SIZES[:1])
    if unit_name == VIEW_QUEUE_UNIT:
        return view_queue_points(entries, widths,
                                 sizes or VIEW_QUEUE_SIZES[:1])
    if unit_name == STATE_STORE_UNIT:
        return state_store_points(entries, widths,
                                  sizes or STATE_STORE_SIZES[:1])
    declared = []
    for entry in entries:
        for param in entry.get("parameters", []):
            if param["name"] not in declared:
                declared.append(param["name"])

    # The attribute combinations: buffers' coupled triples, then the product
    # of every other declared attribute's values.
    combos = [{}]
    if any(name in BUFFER_ATTRIBUTES for name in declared):
        combos = [dict(config) for config in BUFFER_CONFIGS]
    for name in declared:
        if name in BUFFER_ATTRIBUTES:
            continue
        if name == "LATENCY":
            values = [reference_latency(latency_table)]
        elif name == "SIZE" and sizes:
            values = sizes
        elif name == "SIZE":
            values = [base_size(entries)]
        else:
            assert name in ATTRIBUTE_VALUES, \
                f"{unit_name}: no values to sweep its attribute {name} over"
            values = ATTRIBUTE_VALUES[name]
        combos = [dict(combo, **{name: value})
                  for combo in combos for value in values]

    result = []
    for attributes in combos:
        entry = next((e for e in entries if entry_matches(e, attributes)), None)
        if entry is None:
            continue
        size = int(attributes.get("SIZE", base_size(entries)))
        point_widths = widths if size == base_size(entries) else SIZED_WIDTHS
        if unit_name in dataless_units:
            # no data: one width at every size
            point_widths = widths
        for width in point_widths:
            variables = dict(attributes)
            variables.update(type_variables(
                unit_name, width, int(attributes.get("SIZE", 1))))
            variables["EXTRA_SIGNALS"] = NO_EXTRA_SIGNALS
            missing = command_variables(entry["generator"]) - set(variables)
            assert not missing, f"{unit_name}: nothing fills {sorted(missing)}"
            result.append((entry, variables, width))
    return result
