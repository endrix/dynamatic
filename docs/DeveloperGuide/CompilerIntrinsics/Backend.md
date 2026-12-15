# Backend

This document provides an overview of the current system used to transform the external modules of the Hardware IR into concrete RTL units. (More information about the Hardware IR can be found in the [full backend documentation](Backend.md)).

How we emit the RTL units is far from a complete, finished product, but we here detail the reasons behind each decision, including both positive and negative consequences.

## How Dynamatic Calls the Beta Backend
### Background

To use the beta backend requires knowledge of some aspects of how Dynamatic compiles from the Handshake IR down to RTL, and so this is first discussed:

#### Handshake IR

In the Handshake IR, there are many types of operations, declared in [HandshakeOps.td](https://github.com/EPFL-LAP/dynamatic/blob/main/include/dynamatic/Dialect/Handshake/HandshakeOps.td) or [HandshakeArithOps.td](https://github.com/EPFL-LAP/dynamatic/blob/main/include/dynamatic/Dialect/Handshake/HandshakeArithOps.td). These operations become C++ classes, which provide many useful member functions and member variables. Each operation defines how it can be added to the IR (through [MLIR builders](https://mlir.llvm.org/docs/DefiningDialects/Operations/#builder-methods)), as well how it should be verified (both its own member variables, as well as verification of its input operands and output results).

Each Handshake operation is fully self-contained: all information about the operation is stored in the operation, and the operation knows nothing about other operations.


#### Hardware IR

During compilation, the Handshake IR is lowered to the Hardware IR.

RTL languages are based on a pattern of "definition" and "instances". The "definition" contains all information about an object in one place, and many "instances" can share this information by containing a reference to their corresponding definition.

The Hardware IR aims to replicate this pattern inside the MLIR eco-system. First, a definition is built for each Handshake operations. Then, if two (or more) operations have **exactly identical** definitions, their definitions are merged. 

##### ModuleExternOp

Each definition is added to the Hardware IR as a `HWModuleExternOp`(declared in [HWStructure.td](https://github.com/EPFL-LAP/dynamatic/blob/main/include/dynamatic/Dialect/HW/HWStructure.td)), an operation with no inputs or outputs. Any information needed to generate the RTL is stored in this operation, and it can be referenced by multiple instances.

##### InstanceOp

Each original Handshake operation is considered an instance, and so is converted to an `InstanceOp`, (also declared in [HWStructure.td](https://github.com/EPFL-LAP/dynamatic/blob/main/include/dynamatic/Dialect/HW/HWStructure.td)) a generic, (mostly empty) C++ class. Each `InstanceOp` has a reference to the corresponding `HWModuleExternOp`.

This means, in contrast to the Handshake IR, the Hardware IR does not use different C++ classes to represent different operations. There is very little functionality present to analyze or alter the Hardware IR once generated.

Each InstanceOp contains only 3 pieces of information: 1) its unique name, 2) a reference to a `HWExternalModuleOp`, 3) the names of its inputs and outputs.

##### Example

Below the serialized representation of a `ConstantOp` can be seen for both Handshake and Hardware. 

<img alt="the serialized IR of a constant" src="./Figures/BetaBackend/hs_vs_hw.png" width="700" />

The output of the operation is highlighted in red. The inputs to the operation are highlighted in blue. The C++ class of the operation is highlighted in green. The information the operation contains is highlighted in orange. The type information of the inputs and outputs is highlighted in pink.

In the Handshake IR, the `ConstantOp` contains `value = 30 : i6`, which indicates the value of the constant is a 6-bit integer of value 30. 

In the Hardware IR, the `InstanceOp` representing this constant instead has a reference to `@hardware_constant_1`. While all information about the inputs and outputs is present, there is no information about the operation itself (include what type of operation it is).

The `HWModuleExternOp` first contains the value used to reference it, in this case, `@handshake_constant_1`. It then redundantly contains all the input and output name and type information (as this information is also present on all the instances). Finally, after the attributes keywrod, it contains the information shared between the instances which they are missing: in this case, their original operation type (`handshake.constant`), (redundantly) the constant bitwidth (`6`), as well as the constant value (`"011110"`)


##### Value

The usefulness of the Hardware IR is unclear: if we simply generated a unique definition for every single Handshake operation, the RTL files would be larger, but the final circuits would be the same. The Hardware IR is serialized very differently to the Handshake IR, which can make them annoying to compare. 

While important memory system details are handled in the conversion between Handshake and Hardware, the fact that the printed IR is 1) not alterable or analyzable programatically due to the conversion to `InstanceOp`, and 2) annoying to read, means that its existance as an IR will probably be removed eventually.

### Step 1: Merging Definitions

The first relevant part of compilation is the process of generating `HWModuleExternOp` from all the HandshakeOps. The relevant piece of code is:

https://github.com/EPFL-LAP/dynamatic/blob/aa984a5925706e19fe718cabc05c9874e679dd39/lib/Conversion/HandshakeToHW/HandshakeToHW.cpp#L545-L561

An if statement checks for each type of Handshake operation, and from it builds a dictionary representing the definition. This dictionary will be stored directly on the `HWModuleExternOp`, and a `HWModuleExternOp` is generated for each unique dictionary. 

Any value which affects if two Handshake operations should share a `HWModuleExternOp` should be placed in this dictionary inside this if statement.

### Step 2: Additional Information for Generation

The dictionary used to define a `HWModuleExternOp` was not designed with the beta backend in mind, and is unsuitable for directly making RTL generation decisions. This is mainly based on serialization approaches: while the C++ dictionary can contain complex C++ objects, the RTL generation decisions must be encoded as strings.

For this reason, a **second set of if statements exists**, at:

https://github.com/EPFL-LAP/dynamatic/blob/aa984a5925706e19fe718cabc05c9874e679dd39/lib/Support/RTL/RTL.cpp#L284-L291

These if statements are analysis ran on the Hardware IR, which as discussed above cannot really by analyzed. They are therefore extremely fragile. However, they were placed here to minize impact on the default backend during development.

The second set of if statements analyzes the `HWModuleExternOp` dictionary to better format the information for RTL generation. This helps with the goal of keeping the RTL generation as simple as possible: analysis is done on the IR, the beta backend is simply text manipulation.

### Step 3: JSON Files for Parameter Passing

A [json file](https://github.com/EPFL-LAP/dynamatic/blob/main/data/rtl-config-vhdl.json) controls how information passes from the C++ MLIR-based flow to the python text printing logic. 

As discussed in the [backend documentation](Backend.md), the JSON file is relatively powerful. The beta backend uses very few of its features, as it is not quite powerful enough, but this means the syntax can be complex.

An example entry is:
```
  {
    "name": "handshake.addf",
    "parameters": [
      {
        "name": "LATENCY",
        "type": "unsigned"
      },
      {
        "name": "INTERNAL_DELAY",
        "type": "string"
      },
      {
        "name": "FPU_IMPL",
        "type": "string"
      }
    ],
    "generator": "python $DYNAMATIC/experimental/tools/unit-generators/vhdl/vhdl-unit-generator.py -n $MODULE_NAME -o $OUTPUT_DIR/$MODULE_NAME.vhd -t addf -p is_double=$IS_DOUBLE fpu_impl='\"$FPU_IMPL\"' internal_delay='\"$INTERNAL_DELAY\"' latency=$LATENCY extra_signals=$EXTRA_SIGNALS",
    "dependencies": [
      "${FPU_IMPL}_ip_cores"
    ]
  },
  { 
    "name": "second_dependency",
    "generic": "/path/to/second/dependency.vhd",
  }
]
```

At the moment the dependency management system is relatively barebone; only parameter-less components can appear in dependencies since there is no existing mechanism to transfer the original component's parameters to the component it depends on (therefore, any dependency with at least one parameter will fail to match due to the lack of parameters provided during dependency resolution, see [matching logic](#matching-logic)). The *name* of a dependency is substituted with the depending component's parameters, though (`$NAME`, or `${NAME}` where a letter or underscore follows), which is how the floating-point units depend on `${FPU_IMPL}_ip_cores`: the FloPoCo cores or the Vivado IP wrappers, whichever they were generated for, and never the other. (The Vivado file references Xilinx's `floating_point` library, which only a Vivado simulation has; shipped beside a FloPoCo design it stops GHDL.)

#### `module-name`

> [!NOTE]
> The `module-name` option supports parameter substitution.

During RTL emission, the backend associates a module name to each RTL component concretization to uniquely identify it with respect to

1. differently named RTL components, and to
2. other concretizations of the same RTL component with different RTL parameter values.

By default, the backend derives a unique module name for each concretization using the following logic.

- For generic components, the module name is set to be the filename part of the filepath, without the file extension. For the example given in the [generic section](#generic) which associates the string `$DYNAMATIC/data/vhdl/handshake/mux.vhd` to the `generic` key, the derived module name would simply be `mux`.
- For generated components, the module name is provided by the backend logic itself, and is in general derived from the specific RTL parameter values associated to the concretization.

The [`MODULE_NAME` backend parameter](#backend-parameters) stores, for each component concretization, the associated module name. This allows JSON values supporting parameter substitution to include the name of the RTL module they are expected to generate during concretization.

> [!WARNING]
> The backend uses module names to determine whether different component concretizations should be identical. When an RTL component is selected for concretization and the derived module name is identical to a previously  concretized component, then the current component will be assumed to be identical to the previous one and therefore will not be concretized anew. This makes sense when considering that each module name indicates the actual name of the RTL module (Verilog `module` keyword or VHDL `entity` keyword) that the backend expects the concretization step to bring into the "current workspace" (i.e., to implement in a file inside the output directory). Multiple modules with the same name would cause name clashes, making the resulting RTL ambiguous.

The `module-name`, when present, must map to a string which overrides the default module name for the component. In the following example, the generic `handshake.mux` component would normally get asssigned the `mux` module name by default, but if the actual RTL module inside the file was named `a_different_mux_name` we could indicate this using the option as follows (some JSON content omitted for brevity).

```json
{
  "name": "handshake.mux",
  "generic": "$DYNAMATIC/data/vhdl/handshake/mux.vhd",
  "module-name": "a_different_mux_name"
}
```

#### `arch-name`

> [!NOTE]
> The `arch-name` option supports parameter substitution.

The internal implementation of VHDL entities is contained in so-called "architectures". Because there may be multiple such architectures for a single entity, each of them maps to a unique name inside the VHDL implementation. Instantiating a VHDL entitiy requires that one specifies the chosen architecure by name in addition to the entity name itself. By default, the backend assumes that the architecture to choose when instantiating VHDL entities is called "arch".

The `arch-name` option, when present, must map to a string which overrides the default architecture name for the component. If the architecture of our usual `handshake.mux` example was named `a_different_arch_name` then we could indicate this using the option as follow (some JSON content omitted for brevity).

```json
{
  "name": "handshake.mux",
  "generic": "$DYNAMATIC/data/vhdl/handshake/mux.vhd",
  "arch-name": "a_different_arch_name"
}
```

**IMPORTANT**: To support this feature also in Veriloge where multiple architectures of the same module can coexist, we use this parameter to select the desired architecture. This parameter effectively replaces the module name, allowing each architecture variant to be treated as a distinct module. For example, when generating a floating-point adder with three pipeline stages—whose structure differs from versions with other pipeline depths—we use the architecture’s name as the module name. Consequently, this architecture name must match the module name defined in the corresponding Verilog file.

#### `use-json-config`

> [!NOTE]
> The `use-json-config` option supports parameter substitution.

When an RTL component is very complex and/or heavily parameterized (e.g., the LSQ), it may be cumbersome or impossible to specify all of its parameters using our rather simple RTL typed parameter system. Such components may provide the `use-json-config` option which, when present, must map to a string indicating the path to a file in which the backend can JSON-serialize all RTL parameters associated to the concretization. This file can then be deserialized from a component generator to get back all generation parameters easily. Consequentlt, this option does not really make sense for generic components.

Below is an example of how you would use such a parameter for generating an LSQ by first having the backend serialize all its RTL parameters to a JSON file.

```json
{
  "name": "handshake.lsq",
  "generic": "/my/lsq/generator --config \"$OUTPUT_DIR/$MODULE_NAME.json\"",
  "use-json-config": "$OUTPUT_DIR/$MODULE_NAME.json"
}
```

#### `hdl`

The `hdl` option, when present, must map to a string indicating the hardware description language (HDL) in which the concretized component is written. Possible values are `vhdl` (default), or `verilog`. If the `handshake.mux` component was written in Verilog, we would explictly specify it as follows.

```json
{
  "name": "handshake.mux",
  "generic": "$DYNAMATIC/data/vhdl/handshake/mux.vhd",
  "hdl": "verilog"
}
```

#### `io-kind`

The `io-kind` option, when present, must map to a string indicating the naming convention to use for the module's ports that logically belong to arrays of bitvectors. This matters when instantiating the associated RTL component because the backend must know how to name each of the individual bitvectors to do the port mapping.

- Generic RTL modules may have to use something akin to an array of bitvectors to represent such variable-sized ports. In this case, each individual bitvector's name will be formed from the base port name and a numeric index into the array it represents. This `io-kind` is called `hierarchical` (default).
- RTL generators, like Chisel, may flatten such arrays into separate bitvectors. In this case, each individual bitvector's name will be formed from the base port name along with a textual suffix indicating the logical port index. This `io-kind` is called `flat`.

Let's take the example of a multiplexer implementation with a configurable number of data inputs. Its VHDL implementation could follow any of the two conventions.

With `hierarchical` IO, the component's JSON description (some content omitted for brevity) and RTL implementation would look like the following.

```json
{
  "name": "handshake.mux",
  "generic": "$DYNAMATIC/data/vhdl/handshake/mux.vhd",
  "io-kind": "hierarchical"
}
```

```vhdl
entity mux is
  generic (SIZE : integer; DATA_WIDTH : integer);
  ports (
    -- all other IO omitted for brevity
    dataInputs : in array(SIZE) of std_logic_vector(DATA_WIDTH - 1 downto 0)
  );
end entity;
```

This entry matches to the `AddFOp` op based on the `name` field. 

The three parameters are values from the `HWModuleExternOp` dictionary. The JSON files allows different RTL generation methods to be "matched with" based on the values in the dictionary. Adding these 3 parameters enforces that every `AddFOp` contains these values in their dictionaries for generation, and therefore allows us to pass these values to the python script.

There are parameters in the python call that is not in the `parameters` JSON field. One example is `is_double`. This value is not in the `HWModuleExternOp` dictionary, but was added as further analysis in the second set of if statements, ran on the Hardware IR. Since it is not in the original dictionary, we do not need to "match with" it.


### Analysis of How Dynamatic Calls the Beta Backend

This system is very, very messy. Two sets of if statements, JSON matching based on the parameters in the first dictionary but not on the second, analysis on the Hardware IR: these should all be removed.

This is primarily due to Dynamatic's original backend foreseeing that it would generate a lot of the simple units internally, and only generate complex units externally. 

However, systems like speculation and taint tracking means that even simple units can have complex RTL generation. There are many many features in the original backend we no longer use, as while they are powerful, they do not give 100% of the functionality required. However, their existance makes the process more complex. The presence of the Hardware IR itself also makes this process more complex.

While pivoting from the Hardware IR is not possible in the immediate future, the goal is to remove both sets of if statements, and the JSON file, relatively soon. Instead interfaces will be used such that each Handshake operation has its own code to build its (correctly serialized) `HWModuleExternOp` dictionary.

## The sequential divider and multiplier in the three configurations

`handshake.muli` and `handshake.divui` have two implementations. The
pipelined one takes a pair of operands every cycle: the Vitis long division,
one stage a quotient bit, and the product in one cycle behind the unit's
latency in registers. The sequential one runs a single operation at a time on
one register set: the divider a quotient bit a cycle, the multiplier `STEP`
multiplier bits a cycle. On an FPGA the pipelined units are what the tool
retimes; on a cell library nothing retimes them, and the sequential units are
a fraction of the cells.

Which one an op gets is the op's own. `HandshakeToHW` writes `IMPL`
(`pipelined` or `sequential`) and, for the multiplier, `STEP` into the
`hw.parameters` of the `HWModuleExternOp`, from the `hw.parameters` the
frontend put on the op, and `LATENCY` comes from the op's latency attribute.
The three RTL configurations then read the same three parameters, each in the
way its own units are written.

A sequential multiplier may also name `ITER_WIDTH`: how many low bits of its
multiplier (`rhs`) can be set, every bit above them zero, as they are when
the operand is the zero extension of a narrower value (a 32 x 32 product
computed in 64 bits). The unit then steps over those bits only,
ceil(`ITER_WIDTH` / `STEP`) iterations instead of ceil(width / `STEP`), and
the op's `LATENCY` is the one that says so. `HandshakeToHW` passes it through
as the op carries it, an unsigned integer. The generic VHDL entity
(`data/vhdl/handshake/generic/handshake_muli_sequential.vhd`) and the Verilog
module take it as their last generic, 0 by default (every bit), and each
configuration has an entry naming it ahead of the entry that does not, so an
op without it matches as before. The VHDL generator does not take it: an op
reaches the generator only with extra signals, which its sequential
multiplier refuses.

- `rtl-config-vhdl.json` has one entry per op. The generator is given
  `impl` and `step`, and `tools/unit-generators/vhdl/generators/handshake/`
  dispatches on `impl` and writes the entity.
- `rtl-config-verilog.json` has no generator tree: its units are
  parameterized files. So it has two entries per op. The first names
  `data/verilog/arith/muli_sequential.v` or `divider_sequential.v` (whose
  `divui_sequential` module the entry's `arch-name` names) and matches
  only when `IMPL` is `sequential`, with `DATA_TYPE` and `STEP` as module
  parameters; the second is the pipelined entry, which carries no `IMPL`
  constraint and stays the fallback. A match is the first component whose
  parameters are all satisfied, so the order of the two entries is what makes
  the sequential one win.
- `rtl-config-smv.json` passes `latency=$LATENCY` and `impl` to the SMV
  generator. Both were fixed before: the model of a divider carried 35 cycles
  and a multiplier 4, whatever the op said. The sequential model is not the
  pipelined one with another latency: the pipelined model is a join and a
  delay buffer, which accepts a pair every cycle, where a sequential unit
  accepts a pair every `LATENCY` cycles and holds its result until it is
  taken.

The Verilog and the VHDL units are the same circuit, the Verilog one written
from the VHDL generator's output. Both were run against the same operand
streams under the same handshake testbench (exhaustive at 8 bits, 20,000
pairs at 32 and 64 with the edges, operands offered in different cycles and
the result channel's ready driven by an LFSR) and produce the same results
on the same cycles.

A whole `esa` design still does not export as Verilog, and the arithmetic is
not what stops it. On the picorv32 Core five kinds of unit find no component:
`handshake.blocker`, `handshake.init` and `handshake.queue`, which the
Verilog configuration does not name at all, and `handshake.bundle` and
`handshake.unbundle` when they carry an extra signal, which its entries
refuse. Every `muli` and `divui` of that design matches.

The Verilog configuration keeps the pipelined entry as the fallback, so an
op whose `IMPL` is neither `pipelined` nor `sequential` gets the pipelined
unit without a word, where the VHDL and SMV generators refuse the name.

`divsi`, `remui` and `remsi` are the other side of that. They have a
sequential implementation in VHDL and none in Verilog or SMV, and a
cell-library target now asks for it by default, so the fallback would have
handed back the Vitis unit at the pipelined latency against a compiler that
had placed the sequential one. Their entries in those two configurations
are therefore constrained to `IMPL` eq `pipelined`, and an op that asks for
the sequential unit finds no component at all: `Failed to find matching RTL
component`, which is the loud form of the same news. Writing the three
sequential units for those backends is what would replace the refusal with
a second entry apiece, as `divui` has. The SMV `divsi` entry hardcodes a
latency of 35, which is the pipelined unit's, and the constraint is what
makes that honest.
`rtl-config-verilog-beta.json` is not covered: it is opt-in
(`--hdl verilog-beta`), its multiplier generator is fixed at a latency of 4
and knows no `IMPL`, and it has no divider generator, so a sequential op
through it gets the pipelined multiplier.

## The state register's loop

A state variable of an actor is a token that never leaves a closed loop of
four units:

```mlir
%b = bundle %c, %next : _ to <i32>        // the next value, a bare wire
%i = init %b {hw.parameters = {INIT_VALUE = 4 : i32}} : <i32>
%s = buffer %i, bufferType = ONE_SLOT_BREAK_DV, numSlots = 1, dvLatency = 1 : <i32>
%c, %value = unbundle %s : <i32> to _     // the value read, a bare wire
```

The unbundle's control `%c` is read by the bundle and by nothing else, so no
unit outside the loop sees or drives the valid or the ready of its three
channels. The token is then in the slot at every cycle but the first after
reset: the init, emptied in that cycle, is never filled again, the slot
loads at every clock, and the logic of both that waits for a transfer
computes constants. Seeing that takes an argument over cycles, which the
synthesis recipes in use (yosys, abc) do not make: every state bit keeps an
enable in front of its flip-flop, and every loop its own valid logic.

`HandshakeToHW` finds these loops on the function it lowers (`markStateLoops`,
after the kill domains are closed) and writes `STATE_LOOP = 1` into the
`hw.parameters` of the init and of the slot. The shape above is all the
condition: what computes the next value, and in how many cycles, is outside
the loop. A loop one step away from it keeps the units of any channel: a
control read elsewhere too, a slot of any other type (a transparent one,
one that registers the ready too, a FIFO, a shift register or a counter of
one slot), a second buffer, a loop in a kill domain
(`test/Conversion/HandshakeToHW/state-loop.mlir` has each). The name is the
lowering's own: it is found at the last moment, so that no pass can open a
loop between the finding and the choice of the units, and a `STATE_LOOP`
that came with the IR on an init or a buffer is removed.

The VHDL configuration has one entry for each of the two, ahead of the
generic init and buffer, constrained to `STATE_LOOP` eq 1:

- `data/vhdl/handshake/generic/handshake_init_state.vhd`: a flag for the
  first cycle after reset, and the reset value put out in it;
- `data/vhdl/handshake/generic/handshake_buffer_state.vhd`: a register that
  loads at every clock, with no enable.

In the loop, every port of the two carries at every cycle what the generic
unit's carries; outside one they are not an init and not a buffer, which is
why only the lowering names them. `lower-handshake-to-hw{state-registers=false}`
names none, and the circuit is the same cycle for cycle either way
(`test/Conversion/HandshakeToHW/state-loop-units-ghdl.mlir` holds the two
loops together at every wire, `state-loop-ghdl.mlir` the two exports of one
function).

The two entries are not their generator's logic, unlike the other generic
entities listed ahead of a generator: they are less of it. The timing
characterization does not measure them: the buffer's is skipped as every
generic entry of a generated unit is, and no init is measured at all. The
buffer placer runs before the lowering and sees a buffer of that type: its
model of the slot is the generic buffer's, an upper bound. It has no model
of an init, in a loop or out of one.

The Verilog and SMV configurations name no init, so no state loop reaches
them; their buffer entries do not read `STATE_LOOP`.

## The Beta Backend

The majority of the Beta Backend is very simple: it prints RTL code which is only lightly parameterized.

There are three aspects worth discussing:

### Signal Managers

Speculation. taint tracking, and tagged tokens for multi-threading, require wrappers around core RTL units to deal with tokens that contain more than one payload. These are discussed in detail [here](SignalManager.md).

### Dependency Management

To avoid communication between the generators of each unit, each unit generates its own dependencies. This means there are many copies of common dependencies, such as joins and forks.


### SRAM Macros for `handshake.ram`

A `handshake.ram` is a flop array in the VHDL the `ram` generator writes (`tools/unit-generators/vhdl/generators/handshake/ram.py`): one read port, one write port, a registered read. On an ASIC a 64-word buffer is then 2,048 flip-flops and their muxes where an SRAM macro is one cell, so the generator also writes, for a memory large enough, a *synthesis view* of the same entity whose body instantiates a macro. Two options on the generator's line in `data/rtl-config-vhdl.json` control it:

```
-t ram -p ... sram_threshold=64 sram_name="'${SRAM_NAME:-}'" sram_interface="'${SRAM_INTERFACE:-fakeram}'" sram_ports=$PORTS sram_macros="${SRAM_MACROS:-[]}"
```

- `sram_threshold`: a memory of at least this many words gets the view; `0` means none does. The default line says 64, so an 8-word memory stays flops and a 64-word one becomes a macro.
- `sram_name`: the macro's cell name under `fakeram`, a Python format with `{size}` (words), `{width}` (bits) and `{addr}` (address bits); empty (the config's default, `SRAM_NAME` overrides it) means `fakeram7_{size}x{width}` for a one-port macro and `fakeram7_dp_{size}x{width}` for a dual-port one, the names `tools/backend/fakeram7.sh` generates macros for.

- `sram_interface`: the macro family, and with it the port map: `fakeram` (the default) is [FakeRAM2.0](https://github.com/The-OpenROAD-Project/OpenROAD-flow-scripts/tree/master/tools/FakeRAM2.0): its dual-port RAM, two read-write ports (`we_a`, `addr_a`, `din_a`, `dout_a`, `clk_a` and the same with `_b`), the store on port a and the load on port b, or, for a memory that needs one port (`sram_ports`, below), its one-port RAM (`rd_out`, `addr_in`, `we_in`, `wd_in`, `clk`, `ce_in`); `openram` is OpenRAM's 1rw1r macros (`clk0`, `csb0`, `web0`, `wmask0`, `addr0`, `din0`, `dout0` for the read-write port, `clk1`, `csb1`, `addr1`, `dout1` for the read port), as OpenROAD's flow scripts ship them for sky130 under `flow/platforms/sky130ram`. The config reads both from the environment: `SRAM_INTERFACE` and `SRAM_MACROS`.
- `sram_ports`: how many ports the memory needs, the RAM's `PORTS` parameter: `HandshakeToHW` copies a `handshake.ram_ports` attribute the front end put on the `handshake.ram` (streamblocks' `esa-annotate-ram-ports`: 1 where a load and a store never reach the memory in one cycle), and `export-rtl` serializes 2 when there is none. Two is always safe. Under `fakeram` it picks the macro; OpenRAM's macros have both ports whatever it says.
- `sram_macros`: the macros on hand, a Python list of `(name, words, width)` triples, for instance `[('sky130_sram_1rw1r_64x256_8',256,64),('sky130_sram_1rw1r_44x64_8',64,44)]` (the config double-quotes the value, so spaces are fine); a triple may carry the macro's area as a fourth element, `(name, words, width, area)`. Under `openram` the smallest macro that holds the memory is taken, the fewest words first and then the narrowest, and padded with zeros where it is deeper or wider; a memory no macro holds is tiled (below). FakeRAM (either interface) generates a macro of the memory's own size from `sram_name` and does not read the list: one macro, whatever the size. The string values reach the generator as Python literals, which is why the config wraps them in quotes.

A memory with a non-zero initial value never gets the view, whatever its size: a macro powers up empty, and the flop model's initial values are the reset content only flops carry.

The view is a companion file, `sram/<module>.vhd` next to the flop model `<module>.vhd`, both holding the entity. Nothing that reads the export's directory changes (the simulation scripts, `hdl-read.sh`, the harness's yosys runs all glob `*.vhd` at the top level), so a simulation keeps the flop model; a synthesis that wants the macro reads `sram/<module>.vhd` in place of `<module>.vhd` and gives yosys the macro's liberty as a blackbox before the design (`read_liberty -lib`), which the GHDL plugin binds the unbound component to, and OpenSTA the same liberty for the macro's arcs. Generators return companion files as a second value, `{relative path: code}`, and the driver writes them beside the unit.

The OpenRAM view serves the store on the read-write port and the load on the read port, so a load and a store in one cycle at different addresses are both served; at the same address the macro's read data is undefined (OpenRAM's own model warns), where the flop model reads the old word; chip select and write enable are active low, and every byte lane of the write mask is written. OpenRAM launches its read data on the falling edge of the cycle that sampled the address, so `dout1` is valid before the next rising edge, where the flop model's registered `loadData` would be sampled: the same cycle, with half of it for the path from the macro to the reader.

A memory deeper or wider than every macro on hand is *tiled* under `openram`: `ceil(words / macro words)` rows of one macro in depth and `ceil(width / macro width)` columns in width, all of one kind. The kind is the one of least total macro area, rows x columns x the macro's area, then the fewest macros: a macro is 0.1 to 0.7 mm^2 on sky130 and the decode around a tiling a few hundred cells, so area is what the choice costs and the count only breaks ties. Without an area in the table the macro's capacity (words x width) stands in for it, which ignores the periphery and so undercounts a small macro: on the sky130 macros it agrees with the liberties on MPEG-4 texture's 832 x 13 (13 rows of 44x64, 1.37 mm^2, before 4 of 64x256, 1.68 mm^2) and disagrees on 1,024 x 200 (80 x 44x64 at 8.5 mm^2 where 8 x 128x256 is 5.8), so a table meant for large memories should carry the areas. A row holds a power-of-two number of words, so the address's low bits are the macro's address and its top bits the row; a table with no power-of-two depth cannot tile, and the memory stays flops with a note on stderr.

Every macro of a tiling keeps the single macro's port map, the store on port 0 and the load on port 1. A store drives only its row's port-0 chip select low, a load only its row's port-1 chip select; address, data and write enable are shared, the data split across the columns and the last column padded with zeros. The read data comes from the row that load selected: a one-hot register takes the row select at the load's rising edge and holds it until the next load, and `loadData` is the AND-OR of each row's `dout1` with its bit. The register does not move while `dout1` settles after the falling edge, and the path from the macros to `loadData` is one AND and an OR tree, inside the half cycle OpenRAM leaves. The memory controller reads `loadData` only in the cycle after a load and keeps it itself, which is where the view and the flop model agree word for word; between loads the flop model holds its last word and the macros' model drives X. Checked in simulation against the flop model, the view synthesized by yosys with the GHDL plugin and run with OpenRAM's behavioural Verilog under Icarus, 200,000 random cycles each, a load and a store in the same cycle at different addresses included: 832 x 13 on 4 x 64x256 and on 13 x 44x64, 300 x 150 on 5 x 2 of 80x64, 1,000 x 200 on 16 x 5 of 44x64, and 64 x 200 on 1 x 5 of 44x64, every loaded word bit-exact (some 116,000 a run; two broken views, the row register loading on a store and the read select taken from the store address, fail it at once). Tested in `test/unit-generators/vhdl/ram-sram-openram-tiled.mlir`.

What the FakeRAM 1RW macro cannot do is a load and a store in one cycle: the flop model serves both, the load reading the old word; in the one-port view the store takes the port and the load is lost. The memory controller does issue the two together: MPEG-4 texture's 208 x 6 RAM in the intra/inter prediction actor gets two such cycles over the bench, and with the one-port view the output is wrong from the 129th value on (120 mismatches, the cycle count moved by the wrong data); with that one RAM left as flops and the other eight on macros it passes. So a memory gets the dual-port macro unless the front end says one port is enough: the store goes to port a and the load to port b, both clocked by the design's clock, so both are served, and at the same address the load reads the old word as in the flop model. The dual-port macro has no enable: port b reads `loadAddr` at every edge, and its registered `dout_b` is the flop model's `loadData` in the cycle after a load, the cycle the memory controller samples it. streamblocks' `esa-annotate-ram-ports` gives one port to a memory only loaded or only stored, and to a buffer local to an action body whose accesses its lowering chained (no parallel regions); an actor's memory, which several action bodies reach, gets two. Measured with the macros' Verilog models in place of the flop models, the same export and bench: the IDCT on 4 one-port macros, MPEG-4 texture on 8 one-port and 1 dual-port (the 208 x 6), the flop model's tokens and cycles exactly (texture's last token at cycle 16,461, the IDCT's at 3,431), no load and store together on a one-port macro and texture's two served by the dual-port one. Tested in `test/unit-generators/vhdl/ram-sram-dp.mlir` (no `PORTS`) and `ram-sram.mlir` (`PORTS = 1`).

The FakeRAM macros themselves come from `tools/backend/fakeram7.sh <hdl-dir> [out-dir]`: it collects the `fakeram7_dp_<words>x<bits>` and `fakeram7_<words>x<bits>` names the export's `sram/` views declare, generates each once with FakeRAM2.0 (`FAKERAM_DIR`, OpenROAD-flow-scripts' `tools/FakeRAM2.0`; ASAP7's pitches, one bank) and prints `MACRO_LIBS` and `MACRO_LEFS` for the caller to `eval` before `HDL_SRAM=1 report-timing.sh`, whose `macros:` line then carries each macro's area and whose cell area includes them. On MPEG-4 texture's export: 64x13 is 34.9 um^2, 64x32 86.0, 208x6 52.4 and 832x13 454.2; the transposer's actor is 697.7 um^2 of cells and two 64x32 macros, 869.6 um^2 in all, with the same critical path. FakeRAM2.0's area follows the size and not the ports (a dual-port macro has the one-port macro's area, where a real two-port bitcell is larger: the dual-port areas are a lower bound); its timing and power follow neither (constants in its model), so the area is the one figure of a macro this measures. The script corrects the Verilog models for simulation and leaves the liberty and the LEF alone: the dual-port model reads through a registered address (`dout_a <= mem[addr_a_reg]`), a read two cycles after its address where the liberty and the flop model have one, and is rewritten to read the address it samples; the one-port model of the standalone FakeRAM2.0 repository ORs a store into the old word (`mem[addr_in] <= (wd_in) | (mem[addr_in])`) and is rewritten to overwrite. A model with neither the line to correct nor the corrected one stops the script. Checked under Verilator: the corrected dual-port model reads a word the cycle after its address and serves a load and a store in one cycle (old word at the same address); FakeRAM2.0's own returns every read a cycle late. The OR-ing store reads back `0xff` from two stores of `0xF0` and `0x0F`; the corrected one `0x0f`.

A macro powers up with whatever its bitcells hold, and the view is given to a memory whose declared content is all zeros. A program that uses a word it never stored relies on that zero, which the flop model's reset (`RAM_RESET_CONTENT`) gives and a macro does not: MPEG-4 texture's 832 x 13 RAM in the inverse AC prediction actor loads seven words before any store reaches them, and with the macros' contents random at power-up (Verilator's `--x-initial unique`, three seeds) the texture failed (119 to 128 mismatches) where the flop model under the same randomization passes. So every view keeps a bit a word beside the macro, in flip-flops: cleared by the reset, set by a store to the word, read by a load at the edge that samples its address, as the macro reads the word; `loadData` is the macro's word when the bit was set and zero when it was not. `size` flip-flops and a `size`-way mux, no cycle. With it the texture passes under the same three seeds, its cycles the flop model's.

A program may promise that no bit of a word it has not stored since reset reaches what it does: an output, a guard, a branch or select condition, a loop bound, a load or store address, or data stored to state that any of these later reads (streamblocks' `handshake.ram_stored_before_load` on the `handshake.ram`, from CalPy's `@memory(name, kind="ram", stored_before_load=True)`). Such a word may be loaded, and its bits may pass through intermediate values, if each is shifted or masked away before it reaches one of those, as when a reader fetches a fixed window reaching past the last stored word, inside the memory; storing a value that still carries such bits does not make them stored. Then nothing uses the declared zeros, and the bits are spent for nothing: AV1's entropy actor has 1,279,267 of them on its three largest memories (1,048,576, 147,456 and 83,235 words), and its ASAP7 synthesis stalled in yosys. `HandshakeToHW` makes the attribute the RAM's `STORED_BEFORE_LOAD` parameter, 1, and sets nothing on a memory that does not say it; the generator reads it as `stored_before_load` from the unit's parameters file (`use-json-config`, which carries `INITIAL_VALUES` too) rather than from its command line, because it prints the parameters it was given at the head of each file it writes, and a parameter on the command line would change the files of every RAM, those that do not say it included. The view of such a memory has no bits and no mux: `loadData` is the macro's read data (the tiled view keeps its row register and the AND-OR of its rows). The flop model is unchanged and keeps its reset (`RAM_RESET_CONTENT`). Nothing checks the promise: a load that breaks it reads what the macro holds, random bits at power-up and after a later reset the word from before it, where the flop model reads zero. Simulate the macros with 2-state randomized contents (Verilator's `--x-initial unique`): in a 4-state simulation an X reaches an add or a compare before the mask and shows X where the promise holds. Tested in `test/unit-generators/vhdl/ram-sram-stored-before-load.mlir` and `test/Conversion/HandshakeToHW/ram-stored-before-load.mlir`.

### Arithmetic Units with IP cores

For arithmetic units which have IP cores, the beta backend does not handle the IP cores themselves: these are generated offline, and imported into the synthesis or simulation library unconditonally.


However, the beta backend does generate the following wrapper, which is mostly IP agnostic:

<img alt="IP core wrapper" src="./Figures/BetaBackend/ip_wrapper.png" width="300" />

To generate the wrapper, the beta backend needs 2 pieces of information: 1) which ip core to use, and 2) how many slots to place in the valid propagation buffer.

Our IP selection system is both relatively new and imperfect: currently the beta backend may combine several parameters to select an IP core. In future, this should be changed so the entire IP core name is simply passed to the beta backend.
