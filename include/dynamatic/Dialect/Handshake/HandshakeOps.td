//===- HandshakeOps.td - Handshake operation definitions ---*- tablegen -*-===//
//
// Part of the LLVM Project, under the Apache License v2.0 with LLVM Exceptions.
// See https://llvm.org/LICENSE.txt for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
//===----------------------------------------------------------------------===//
//
// This file originates from the CIRCT project (https://github.com/llvm/circt).
// It includes modifications made as part of Dynamatic.
//
//===----------------------------------------------------------------------===//
//
// This file define Handshake operations in tablegen.
//
//===----------------------------------------------------------------------===//

#ifndef DYNAMATIC_DIALECT_HANDSHAKE_HANDSHAKE_OPS_TD
#define DYNAMATIC_DIALECT_HANDSHAKE_HANDSHAKE_OPS_TD

include "mlir/IR/EnumAttr.td"
include "mlir/IR/OpAsmInterface.td"
include "mlir/IR/BuiltinTypes.td"
include "mlir/IR/BuiltinAttributeInterfaces.td"
include "mlir/IR/BuiltinAttributes.td"
include "mlir/Interfaces/InferTypeOpInterface.td"
include "dynamatic/Dialect/Handshake/HandshakeAttributes.td"
include "dynamatic/Dialect/Handshake/HandshakeTypes.td"
include "BanbaConfig.td"

/// Base class for Handshake dialect operations.
class Handshake_Op<string mnemonic, list<Trait> traits = []>
    : Op<Handshake_Dialect, mnemonic,
         traits #[HasParent<"handshake::FuncOp">,
         DeclareOpInterfaceMethods<ControlInterface>,
         DeclareOpInterfaceMethods<RTLAttrInterface>,
         DeclareOpInterfaceMethods<BLIFImplInterface>,
         NamedIOUtilities]> {
}

// This is almost exactly like a standard FuncOp, except that it has some
// extra verification conditions.  In particular, each Value must
// only have a single use.  Also, it defines a Dominance-Free Scope
def FuncOp : Op<Handshake_Dialect, "func", [
   IsolatedFromAbove,
   FunctionOpInterface,
   // Newer LLVMs also need the traits SymbolName and SymbolVisibility here
   Symbol,
   RegionKindInterface,
   DeclareOpInterfaceMethods<OpAsmOpInterface, ["getAsmBlockArgumentNames"]>,
   HasClock,
  // The IOs of a FuncOp have custom names,
  // defined here in the Tablegen
  // as part of the FuncOp declaration
   NamedIOInterface
]> {
  let summary = "Handshake dialect function.";
  let description = [{
    The func operation represents a handshaked function.
    This is almost exactly like a standard FuncOp, except that it has
    some extra verification conditions. In particular, each Value must
    only have a single use.
  }];

  let arguments = (ins
    SymbolNameAttr:$sym_name,
    OptionalAttr<StrAttr>:$sym_visibility,
    TypeAttrOf<FunctionType>:$function_type,
    OptionalAttr<DictArrayAttr>:$arg_attrs,
    OptionalAttr<DictArrayAttr>:$res_attrs
  );
  let results = (outs);
  let regions = (region AnyRegion : $body);

  let skipDefaultBuilders = 1;

  let builders =
       [OpBuilder<(ins "StringRef":$name, "FunctionType":$type,
                      CArg<"ArrayRef<NamedAttribute>", "{}">:$attrs)>];

  let extraClassDeclaration = [{
    /// Implement RegionKindInterface.
    static RegionKind getRegionKind(unsigned index) { return RegionKind::Graph; }

    /// Returns the region on the current operation that is callable.
    ::mlir::Region *getCallableRegion() {
      return &getBody();
    }

    /// Returns the argument types of this function.
    ArrayRef<Type> getArgumentTypes() { return getFunctionType().getInputs(); }

    /// Returns the result types of this function.
    ArrayRef<Type> getResultTypes() { return getFunctionType().getResults(); }

    /// Returns the names of the arguments to this function.
    ArrayAttr getArgNames() {
      return (*this)->getAttrOfType<ArrayAttr>("argNames");
    }

    /// Returns the names of the results from this function.
    ArrayAttr getResNames() {
      return (*this)->getAttrOfType<ArrayAttr>("resNames");
    }

    /// Returns the argument name at the given index.
    StringAttr getArgName(unsigned idx) {
      auto names = getArgNames();
      if (idx >= names.size())
        llvm::report_fatal_error("argument index too high");
      return cast<StringAttr>(names[idx]);
    }

    /// Returns the result name at the given index.
    StringAttr getResName(unsigned idx) {
      auto names = getResNames();
      if (idx >= names.size())
        llvm::report_fatal_error("result index too high");
      return cast<StringAttr>(names[idx]);
    }

    /// Hook for FunctionOpInterface, called after verifying that the 'type'
    /// attribute is present and checks if it holds a function type.  Ensures
    /// getType, getNumFuncArguments, and getNumFuncResults can be called
    /// safely.
    LogicalResult verifyType() {
      auto type = getFunctionTypeAttr().getValue();
      if (!isa<FunctionType>(type))
        return emitOpError(
            "requires '" + getFunctionTypeAttrName().getValue() +
            "' attribute of function type");
      return success();
    }

    /// Returns the body block of the function.
    Block* getBodyBlock() {
      return &getBody().front();
    }

    //===------------------------------------------------------------------===//
    // OpAsmOpInterface Methods
    //===------------------------------------------------------------------===//

    static ::llvm::StringRef getDefaultDialect() {
      return "handshake";
    }

    //===------------------------------------------------------------------===//
    // NamedIOInterface Methods
    //===------------------------------------------------------------------===//

    std::string getOperandName(unsigned idx){
      return getArgName(idx).str();
    }

    std::string getResultName(unsigned idx){
      return getResName(idx).str();
    }
  }];

  let hasVerifier = 1;
  let hasCustomAssemblyFormat = 1;
}

// InstanceOp
def InstanceOp : Handshake_Op<"instance", [
    CallOpInterface,
    HasClock,
    DeclareOpInterfaceMethods<SymbolUserOpInterface>,
    DeclareOpInterfaceMethods<NamedIOInterface>
]> {
  let summary = "module instantiate operation";
  let description = [{
    The `instance` operation represents the instantiation of a module.  This
    is similar to a function call, except that different instances of the
    same module are guaranteed to have their own distinct state.
    The instantiated module is encoded as a symbol reference attribute named
    "module". An instance operation takes a control input as its last argument
    and returns a control output as its last result.

    Example:

    ```mlir
    %2:2 = handshake.instance @my_add(%0, %1, %ctrl) : (f32, f32, !handshake.control) -> (f32, !handshake.control)
    ```
  }];

  let arguments = (ins FlatSymbolRefAttr:$module, Variadic<AnyType>:$opOperands,
                       OptionalAttr<DictArrayAttr>:$arg_attrs,
                       OptionalAttr<DictArrayAttr>:$res_attrs);
  let results = (outs Variadic<AnyType>);
  let skipDefaultBuilders = 1;
  let builders = [OpBuilder<
    (ins "FuncOp":$module, CArg<"ValueRange", "{}">:$operands), [{
      $_state.addOperands(operands);
      $_state.addAttribute("module", SymbolRefAttr::get(module));
      $_state.addTypes(module.getResultTypes());
  }]>, OpBuilder<
    (ins "SymbolRefAttr":$module, "TypeRange":$results,
     CArg<"ValueRange", "{}">:$operands), [{
      $_state.addOperands(operands);
      $_state.addAttribute("module", module);
      $_state.addTypes(results);
  }]>, OpBuilder<
    (ins "StringRef":$module, "TypeRange":$results,
     CArg<"ValueRange", "{}">:$operands), [{
       build($_builder, $_state,
             SymbolRefAttr::get($_builder.getContext(), module), results,
             operands);
  }]>];

  let extraClassDeclaration = [{
    FunctionType getModuleType();

    /// Get the argument operands to the called function.
    operand_range getArgOperands() {
      return {arg_operand_begin(), arg_operand_end()};
    }

    operand_iterator arg_operand_begin() { return operand_begin(); }
    operand_iterator arg_operand_end() { return operand_end(); }

    /// Return the module of this operation.
    CallInterfaceCallable getCallableForCallee() {
      return (*this)->getAttrOfType<SymbolRefAttr>("module");
    }

    /// Set the callee for this operation.
    void setCalleeFromCallable(mlir::CallInterfaceCallable callee) {
      (*this)->setAttr(getModuleAttrName(), cast<mlir::SymbolRefAttr>(callee));
    }

    /// Get the control operand of this instance op
    Value getControl() {
      return getOperands().back();
    }

    MutableOperandRange getArgOperandsMutable() {
      return getOpOperandsMutable();
    }

  }];

  let assemblyFormat = [{
    $module `(` $opOperands `)` attr-dict `:` functional-type($opOperands, results)
  }];

  let extraClassDefinition = [{
    ::mlir::FailureOr<::llvm::SmallVector<::mlir::NamedAttribute>>
    InstanceOp::getRTLParameters() {
      return ::llvm::SmallVector<::mlir::NamedAttribute>{
      };
    }
  }];
}

def QueueOp : Handshake_Op<"queue", [
  HasClock,
  SimpleNamedIO
]> {
  let summary = "elastic FIFO whose occupancy is observable";
  let description = [{
    A FIFO of declared depth that publishes how full it is: `size` on its
    output channel says how many tokens are queued, `space` on its input
    channel how many more it can take. Both are extra signals, so a consumer
    reads one with `handshake.unbundle` like any other.

    **Distinct from `handshake.buffer`, deliberately.** A buffer's slot count
    is an optimization: buffer placement inserts and resizes buffers to hit a
    throughput target, and is free to change it. A queue's depth is part of
    what the program means -- it is the channel between two dataflow actors,
    and a rate of `k` tokens per firing is only satisfiable if the channel can
    hold `k`. Expressing both with one op would let a throughput pass silently
    alter a semantic quantity.

    **Why occupancy has to be published at all.** Every channel operation
    consumes its data operands, so the bare protocol can answer "is there a
    token?" and nothing more -- a `valid` is one bit. Asking whether `k` are
    available, without consuming any, is not expressible over data/valid/ready.
    That is not a gap in the dialect so much as Kahn determinism showing
    through: a network that cannot test for presence is determinate, and
    testing for presence is exactly what an actor's firing rule needs. Reading
    a count published by the FIFO is how that question gets an answer.

    Both signals come off a **register** that counts up on a write and down on
    a read, rather than being derived combinationally from the head and tail
    pointers -- which are in any case ambiguous between empty and full at equal
    values. That registration matters beyond tidiness: a consumer that steers
    on `space` would otherwise close a combinational loop, its decision driving
    the `valid` that the `ready` behind `space` is answering.

    The signals are optional. A queue nobody queries is a FIFO, and carries no
    occupancy wires.

    **A queue may hold tokens at reset** (`initialTokens`): a channel of a
    dataflow network that starts with tokens on it, an SDF delay, which is
    what lets a feedback loop fire at all. The first element is the first
    token out. They are the queue's own contents, counted like any other:
    `size` is their number and `space` the slots left from reset, and there
    may be at most `numSlots` of them. Each is an integer or float attribute
    of the channel's data type exactly; the RTL resets the FIFO's memory to
    them.

    ```mlir
    %out = handshake.queue %in {numSlots = 4 : i64}
      : <i32, [space: i3 (U)]> to <i32, [size: i3]>
    %fb = handshake.queue %nx {numSlots = 2 : i64,
                               initialTokens = [-3 : i16, 7 : i16]}
      : <i16> to <i16, [size: i2]>
    ```
  }];

  let arguments = (ins ChannelType:$ins,
                       ConfinedAttr<I64Attr, [IntMinValue<1>]>:$numSlots,
                       OptionalAttr<ArrayAttr>:$initialTokens);
  let results = (outs ChannelType:$outs);

  // A queue that starts empty, as before `initialTokens` existed.
  let builders = [
    OpBuilder<(ins "::mlir::Type":$outs, "::mlir::Value":$ins,
                   "uint64_t":$numSlots), [{
      build($_builder, $_state, outs, ins, numSlots, ::mlir::ArrayAttr());
    }]>
  ];

  let assemblyFormat = [{
    $ins attr-dict `:` qualified(type($ins)) `to` qualified(type($outs))
  }];
  let hasVerifier = 1;

  let extraClassDeclaration = [{
    /// Bits needed to count 0..numSlots inclusive; both occupancy signals are
    /// this wide because both range over the same span.
    unsigned getOccupancyWidth() {
      return ::llvm::Log2_64_Ceil((uint64_t)getNumSlots() + 1);
    }

    /// The `size` extra signal on the output channel, or nullopt.
    ::std::optional<::dynamatic::handshake::ExtraSignal> getSizeSignal();
    /// The `space` extra signal on the input channel, or nullopt.
    ::std::optional<::dynamatic::handshake::ExtraSignal> getSpaceSignal();

    /// The names this op reserves on its channels.
    static constexpr ::llvm::StringLiteral kSizeName = "size";
    static constexpr ::llvm::StringLiteral kSpaceName = "space";
  }];

  let extraClassDefinition = [{
    ::mlir::FailureOr<::llvm::SmallVector<::mlir::NamedAttribute>>
    QueueOp::getRTLParameters() {
      ::mlir::MLIRContext *ctx = (*this)->getContext();
      ::mlir::Type ui32 = ::mlir::IntegerType::get(ctx, 32, ::mlir::IntegerType::Unsigned);
      return ::llvm::SmallVector<::mlir::NamedAttribute>{
        {::mlir::StringAttr::get(ctx, "NUM_SLOTS"),
         ::mlir::IntegerAttr::get(ui32, (unsigned)getNumSlots())}
      };
    }
  }];
}

def ViewQueueOp : Handshake_Op<"view_queue", [
  HasClock,
  AttrSizedOperandSegments,
  AttrSizedResultSegments,
  NamedIOInterface
]> {
  let summary = "the queue an elastic round takes from";
  let description = [{
    A FIFO of `numSlots` slots whose every side is a handshake channel: the
    queue in front of an actor's elastic round, written by another actor or
    by the outside. The round asks it a question and gets the answer as a
    token, takes by request, and every take is acknowledged. Nothing in it
    is a raw wire, so a slot placed on any of its channels changes the
    cycles and never what a round decides; `handshake.queue`'s `size` and
    `space` are raw wires, and a slot on one can.

    THE READERS are the round's: one reader per kind of firing that takes
    from the queue, `rates` giving each reader's tokens a take (each from 1
    to `numSlots`). Reader i's take request on `takes[i]`, a control, is
    answered with its tokens on `outs[i]`, oldest first, and acknowledged on
    `took[i]` once they have left. A take request waits in the queue until
    its tokens are there, so a round that needs no answer about the port
    waits there instead of asking. A reader at a rate above one gets its
    tokens in one transfer, `outs[i]` holding them side by side (token 0 in
    the low bits), or, when it is listed in `serial`, one token a transfer
    on a channel of the token's type: the request transfers with the first
    token, the queue owes the others and delivers them one a cycle, and it
    acknowledges the take with the last. A serial reader listed in
    `waitWhole` waits until its whole rate is in the queue before the first
    token transfers (the rule of a firing: it starts once all its tokens are
    there); without it the take starts at the first token, for a round that
    read the count before it took. Takes are granted lowest reader first,
    and none while a serial take is owed tokens.

    THE ASK, where a decision needs an answer: an ask on `ask` is answered
    on `view` with the count of tokens no take has been promised (the count
    less the tokens still owed) in the low bits, and above it the first
    `peek` of those tokens, token 0 first.

    THE WRITER is plain: the pushes on `ins`, accepted while there is room.
    A round's firings push elastically: a push waits at `ins`, under its
    handshake, until there is a slot. Nothing answers the room and nothing
    reserves it: a round chooses its firing from its inputs and its state
    alone, and the firing's pushes wait for their slots. A queue with no
    reader that takes is a plain FIFO, a `handshake.queue`, and the
    verifier refuses it.

    Every answer is taken from the queue's registers in the cycle its ask
    arrives, passed on in that cycle when it is taken then and held in a
    register until it is taken otherwise; every acknowledgment is valid in
    the cycle of its transfer and held until taken, and the reader it
    acknowledges takes nothing new meanwhile. So no valid the queue raises
    falls before its transfer, and no data changes under it. An answer can
    be older than the queue by the time a round uses it, and that is safe:
    only the reading actor takes from the queue, so between a round's takes
    the count can only grow. An answer is a lower bound, the queue under a
    timing where the writer was slower.

    WITH NO SLOT (`numSlots = 0`) the op is the view of a channel fed from
    outside the network, which has no queue there: a port the network gives
    no queue, where a slot would add a cycle. The token stays on `ins` until
    a take passes it on, in the cycle the take is granted (the take's tokens
    are `ins`'s, and `ins` is ready when a take is); `took[i]` acknowledges
    it as above. The answer to an ask says whether a token is on `ins` in
    the ask's cycle, a count of 0 or 1 in one bit, then the token itself
    when `peek` is 1, and is held in a register when it is not taken in that
    cycle. Every reader takes one token a take, none serially, and the view
    shows at most the token on `ins`: the verifier refuses rates above one,
    serial or wait-whole readers and a peek above one.

    The types follow from `ins`'s type and the attributes, so the assembly
    format writes `ins`'s type alone: `outs[i]` of a serial or rate-one
    reader is a channel of the token's type; `outs[i]` of a reader taking
    several tokens at once, an integer of their bits; `view` an integer of
    the count's bits and `peek` tokens'. The count's bits are the fewest
    that hold 0 to `numSlots`, and one with no slot (0 or 1 token). No
    channel carries an extra signal.

    Example, an actor's input port that two actions take one token from,
    whose guards read the count and the head:

    ```mlir
    %o:2, %k:2, %v = handshake.view_queue %in take(%t0, %t1) ask(%a)
        {numSlots = 2 : i64, peek = 1 : i64, rates = array<i64: 1, 1>} : <i8>
    ```
  }];

  let arguments = (ins ChannelType:$ins,
                       Variadic<ControlType>:$takes,
                       Optional<ControlType>:$ask,
                       ConfinedAttr<I64Attr, [IntMinValue<0>]>:$numSlots,
                       DefaultValuedAttr<DenseI64ArrayAttr, "{}">:$rates,
                       DefaultValuedAttr<DenseI64ArrayAttr, "{}">:$serial,
                       DefaultValuedAttr<DenseI64ArrayAttr, "{}">:$waitWhole,
                       DefaultValuedAttr<ConfinedAttr<I64Attr,
                                         [IntMinValue<0>]>, "0">:$peek);
  let results = (outs Variadic<ChannelType>:$outs,
                      Variadic<ControlType>:$took,
                      Optional<ChannelType>:$view);

  // Builds the op with the result types its attributes give.
  let builders = [
    OpBuilder<(ins "::mlir::Value":$ins, "::mlir::ValueRange":$takes,
                   "::mlir::Value":$ask, "int64_t":$numSlots,
                   "::llvm::ArrayRef<int64_t>":$rates,
                   "::llvm::ArrayRef<int64_t>":$serial,
                   "::llvm::ArrayRef<int64_t>":$waitWhole, "int64_t":$peek)>
  ];

  let hasCustomAssemblyFormat = 1;
  let hasVerifier = 1;

  let extraClassDeclaration = [{
    /// The RTL's port names, which are the prototype's (vq_gen.py): `ins`,
    /// `take<i>`, `cask`; `outs<i>`, `took<i>`, `cview`. No `_` before an
    /// index: the exporter would read the port as an array.
    std::string getOperandName(unsigned idx);
    std::string getResultName(unsigned idx);

    /// Bits of a count from 0 to numSlots inclusive: the view's count. With
    /// no slot the count is 0 or 1, the token on `ins` or none: one bit.
    unsigned getCountWidth() { return countWidth(getNumSlots()); }
    static unsigned countWidth(int64_t numSlots) {
      return ::llvm::Log2_64_Ceil(
          (uint64_t)std::max<int64_t>(numSlots, 1) + 1);
    }

    /// Whether reader `reader` takes one token a transfer, and whether its
    /// take waits for the whole rate.
    bool takesSerially(unsigned reader);
    bool waitsForWholeRate(unsigned reader);

    /// The readers as the RTL generator reads them, `READERS`: each
    /// reader's rate followed by `s` when it takes serially and `w`
    /// when that take waits for the whole rate, separated by ',' ("1,1",
    /// "64sw").
    std::string getReadersEncoding();

    /// The result types and the result segments the attributes give for a
    /// token of type `tokenType`, in the order of the results.
    static void inferResults(::mlir::Type tokenType, int64_t numSlots,
                             ::llvm::ArrayRef<int64_t> rates,
                             ::llvm::ArrayRef<int64_t> serial, int64_t peek,
                             bool view,
                             ::llvm::SmallVectorImpl<::mlir::Type> &types,
                             ::llvm::SmallVectorImpl<int32_t> &segments);
  }];

  let extraClassDefinition = [{
    ::mlir::FailureOr<::llvm::SmallVector<::mlir::NamedAttribute>>
    ViewQueueOp::getRTLParameters() {
      ::mlir::MLIRContext *ctx = (*this)->getContext();
      ::mlir::Type ui32 = ::mlir::IntegerType::get(ctx, 32, ::mlir::IntegerType::Unsigned);
      auto num = [&](uint64_t v) { return ::mlir::IntegerAttr::get(ui32, v); };
      return ::llvm::SmallVector<::mlir::NamedAttribute>{
        {::mlir::StringAttr::get(ctx, "NUM_SLOTS"), num(getNumSlots())},
        {::mlir::StringAttr::get(ctx, "READERS"),
         ::mlir::StringAttr::get(ctx, getReadersEncoding())},
        {::mlir::StringAttr::get(ctx, "PEEK"), num(getPeek())},
        {::mlir::StringAttr::get(ctx, "VIEW"), num(getAsk() ? 1 : 0)}
      };
    }
  }];
}

def StateStoreOp : Handshake_Op<"state_store", [
  HasClock,
  AttrSizedOperandSegments,
  AttrSizedResultSegments,
  NamedIOInterface
]> {
  let summary = "an actor's state, read by asking, written by acknowledged ports";
  let description = [{
    An actor's state variables, each one register bank that never moves: the
    state an elastic round carries between firings. A firing reads the state
    by asking and writes it through an acknowledged write port. Every port is
    a handshake channel, so the state travels as no token and a slot placed
    on any of its channels changes only the cycles.

    THE FIELDS. `fieldWidths` gives each field's (state variable's) width and
    `fieldInits` its value at reset, an `IntegerAttr` of type `i<width>` (a
    field may be wider than 64 bits). A FLOAT FIELD's init is a `FloatAttr`
    of a float type as wide as the field (`5.000000e-01 : f32` for a field
    of 32 bits), and the field travels as that type: it is answered alone,
    by a read port of its own whose `vals` is a channel of the float type,
    and written whole, by a float set (below). (A float side by side with
    other fields in one integer word would be a cast, and no unit of the
    dialect makes one.) A field is a scalar, or an element of
    a register array: `fieldArray` gives per field -1 for a scalar or the id
    of the array it is an element of, `fieldElem` its index within that
    array (both empty: every field a scalar). `fsmField` is the field the
    `next` channels write, the schedule's state (-1: none). A float field
    is a scalar and not the schedule's state.

    THE READ PORTS. Read port i answers the fields `readFields[i]`: an ask
    on `asks[i]`, a control, is answered on `vals[i]` with those fields side
    by side, the first in the low bits. The answer is given in the cycle of
    the ask and is not held: `vals[i]` is valid while `asks[i]` is, its data
    are the registers, and `asks[i]` is ready when `vals[i]` is.

    THE WRITE PORTS. Write port p has these channels, at least one:
    `sets[writeSet[p]]`, the integer values it writes; its FLOAT SETS, one
    per float field it writes; `nexts[writeNext[p]]`, the schedule's next
    state, written to `fsmField`; and `gos[writeGo[p]]`, a control that
    says when (an elastic round's: the firing's pushes have left). An entry
    -1 says the port has no such channel. `writeFloats[p]` gives the port's
    float sets as a flat list of pairs `(set, field)`: `sets[set]`, a
    channel of the field's float type, is the value of float field `field`
    (`writeFloats` left out: no port has one). The port takes when all of
    its channels are valid and its previous acknowledgment has left: one
    take for everything a firing writes. `acks[p]` is valid in the cycle of
    the take and held until taken, and the registers hold the written
    values from the next cycle on.
    `writeItems[p]` describes the port's integer `set` (`writeSet`) as a
    flat list of quadruples
    `(offset, width, kind, target)`: kind 0, field `target` takes bits
    `[offset, offset+width)`; kinds 1, 2 and 3, the enable, the index and
    the value of register array `target`'s write, under which the element
    whose `fieldElem` is the index takes the value when the enable is 1.
    Every element of an array takes the array's write value, each under its
    own enable. An item of kind 0 may also name an element of an array: a
    direct write of that element beside the array's port (a firing that
    writes several elements at once, which one port's single index cannot
    say); a write port writes an array one way, through its port or its
    elements directly, never both.

    THE WRITERS ARE EXCLUSIVE: an actor's firings never overlap, so no two
    write ports take in one cycle, and a field's next value is the OR of
    each writer's slice, gated by its take. At reset every field loads its
    `fieldInits`.

    THE CONTRACT ITS USER KEEPS. An answer's data come straight from the
    registers, so NO WRITE MAY BE TAKEN WHILE AN ANSWER IS PENDING (asked
    and not yet taken): a write landing then changes the data under a raised
    valid. An elastic round keeps this by construction. Its decision's
    answer: where a firing writes a field the decision reads, the decision
    ends in one slot whose ready is a register (ONE_SLOT_BREAK_R), which
    takes it whole in the cycle it is made, before any firing it chooses
    starts (the chosen firing's start alone is not enough: a slot on
    another branch's way, or the start leaving before the branch's other
    copies, leaves the answer pending while the firing writes). A firing's
    own answers: a write port takes its channels together, its sets (the
    integer one and a float set a float field) being all of the firing's
    state results and its `go` the departure of every push,
    so when it takes every result of the firing's body has left, and a body
    consumes its arguments (its read answers among them) no later than its
    last result leaves. The store cannot enforce it itself: a firing's read
    is released by its write being taken, so a store that refused a write
    while an answer is pending would close a logic loop through the
    firing.

    The result types follow from the attributes: `vals[i]` an integer of the
    widths of `readFields[i]` added (the float type of the one float field
    it answers), one `acks` control a write port. The
    assembly format writes each `set` and `next` with its type and groups
    the operands after their keywords; no channel carries an extra signal.

    Example: a state of two fields, a counter of 32 bits (reset to 5) and
    the schedule's state of 2 bits; a decision that reads the schedule's
    state, a firing that reads the counter and writes it back with its next
    state when its pushes have left, and a firing that only moves the
    schedule:

    ```mlir
    %vals:2, %acks:2 = handshake.state_store ask(%aD, %a0)
        set(%s0 : <i32>) next(%n0 : <i2>, %n1 : <i2>) go(%g0)
        {fieldWidths = array<i64: 32, 2>, fieldInits = [5 : i32, 0 : i2],
         fsmField = 1 : i64,
         readFields = [array<i64: 1>, array<i64: 0>],
         writeSet = array<i64: 0, -1>, writeNext = array<i64: 0, 1>,
         writeGo = array<i64: 0, -1>,
         writeItems = [array<i64: 0, 32, 0, 0>, array<i64>]}
    ```
  }];

  let arguments = (ins Variadic<ControlType>:$asks,
                       Variadic<ChannelType>:$sets,
                       Variadic<ChannelType>:$nexts,
                       Variadic<ControlType>:$gos,
                       DenseI64ArrayAttr:$fieldWidths,
                       ArrayAttr:$fieldInits,
                       DefaultValuedAttr<I64Attr, "-1">:$fsmField,
                       DefaultValuedAttr<DenseI64ArrayAttr, "{}">:$fieldArray,
                       DefaultValuedAttr<DenseI64ArrayAttr, "{}">:$fieldElem,
                       ArrayAttr:$readFields,
                       DenseI64ArrayAttr:$writeSet,
                       DenseI64ArrayAttr:$writeNext,
                       DenseI64ArrayAttr:$writeGo,
                       ArrayAttr:$writeItems,
                       DefaultValuedAttr<ArrayAttr, "{}">:$writeFloats);
  let results = (outs Variadic<ChannelType>:$vals,
                      Variadic<ControlType>:$acks);

  // Builds the op with the result types its attributes give. Each init is
  // the field's value at its own width (the verifier refuses another).
  let builders = [
    OpBuilder<(ins "::mlir::ValueRange":$asks, "::mlir::ValueRange":$sets,
                   "::mlir::ValueRange":$nexts, "::mlir::ValueRange":$gos,
                   "::llvm::ArrayRef<int64_t>":$fieldWidths,
                   "::llvm::ArrayRef<::llvm::APInt>":$fieldInits,
                   "int64_t":$fsmField,
                   "::llvm::ArrayRef<int64_t>":$fieldArray,
                   "::llvm::ArrayRef<int64_t>":$fieldElem,
                   "::llvm::ArrayRef<::llvm::SmallVector<int64_t>>":$readFields,
                   "::llvm::ArrayRef<int64_t>":$writeSet,
                   "::llvm::ArrayRef<int64_t>":$writeNext,
                   "::llvm::ArrayRef<int64_t>":$writeGo,
                   "::llvm::ArrayRef<::llvm::SmallVector<int64_t>>":$writeItems)>,
    // The same with each init as its attribute (an `IntegerAttr` of
    // `i<width>`, or a `FloatAttr` of a float type of that width for a
    // float field) and each write port's float sets (pairs of a set and a
    // field; empty: no port has one).
    OpBuilder<(ins "::mlir::ValueRange":$asks, "::mlir::ValueRange":$sets,
                   "::mlir::ValueRange":$nexts, "::mlir::ValueRange":$gos,
                   "::llvm::ArrayRef<int64_t>":$fieldWidths,
                   "::llvm::ArrayRef<::mlir::Attribute>":$fieldInits,
                   "int64_t":$fsmField,
                   "::llvm::ArrayRef<int64_t>":$fieldArray,
                   "::llvm::ArrayRef<int64_t>":$fieldElem,
                   "::llvm::ArrayRef<::llvm::SmallVector<int64_t>>":$readFields,
                   "::llvm::ArrayRef<int64_t>":$writeSet,
                   "::llvm::ArrayRef<int64_t>":$writeNext,
                   "::llvm::ArrayRef<int64_t>":$writeGo,
                   "::llvm::ArrayRef<::llvm::SmallVector<int64_t>>":$writeItems,
                   "::llvm::ArrayRef<::llvm::SmallVector<int64_t>>":$writeFloats)>
  ];

  let hasCustomAssemblyFormat = 1;
  let hasVerifier = 1;

  let extraClassDeclaration = [{
    /// The RTL's port names: `ask<i>`, `set<j>`, `next<k>`, `go<l>`;
    /// `val<i>`, `ack<p>`. No `_` before an index: the exporter would read
    /// the port as an array.
    std::string getOperandName(unsigned idx);
    std::string getResultName(unsigned idx);

    /// The number of write ports (the entries of `writeSet`).
    unsigned getNumWritePorts() { return getWriteSet().size(); }

    /// The kinds of a write item.
    enum ItemKind : int64_t {
      kField = 0, kArrayEnable = 1, kArrayIndex = 2, kArrayValue = 3
    };

    /// The float type of the field whose init is `init`; null for an
    /// integer field (and for an init that is neither: the verifier's).
    static ::mlir::Type floatFieldType(::mlir::Attribute init) {
      auto real = ::llvm::dyn_cast_or_null<::mlir::FloatAttr>(init);
      return real ? real.getType() : ::mlir::Type();
    }

    /// The float type of field `field`; null for an integer field.
    ::mlir::Type getFloatFieldType(unsigned field) {
      ::mlir::ArrayAttr inits = getFieldInits();
      return field < inits.size() ? floatFieldType(inits[field])
                                  : ::mlir::Type();
    }

    /// The result types and the result segments the attributes give, in the
    /// order of the results: one answer of `fieldWidths` added over each
    /// entry of `readFields` (a field out of range counts one bit, and the
    /// verifier refuses it), or of the float type of the one float field it
    /// answers (`fieldInits` says which fields are floats; null: none),
    /// then `numWritePorts` acknowledgments.
    static void inferResults(::mlir::MLIRContext *ctx,
                             ::llvm::ArrayRef<int64_t> fieldWidths,
                             ::mlir::ArrayAttr fieldInits,
                             ::mlir::ArrayAttr readFields,
                             unsigned numWritePorts,
                             ::llvm::SmallVectorImpl<::mlir::Type> &types,
                             ::llvm::SmallVectorImpl<int32_t> &segments);
  }];

  let extraClassDefinition = [{
    ::mlir::FailureOr<::llvm::SmallVector<::mlir::NamedAttribute>>
    StateStoreOp::getRTLParameters() {
      // Each parameter a Python literal the generator reads as it is: a
      // list, a list of lists, or an integer. The inits are each field's
      // bits as an unsigned decimal, so a field wider than 64 bits passes
      // (a float field's: the bits of its value; the RTL knows no float).
      ::mlir::MLIRContext *ctx = (*this)->getContext();
      auto list = [](auto values) {
        std::string text = "[";
        for (auto [pos, value] : ::llvm::enumerate(values))
          text += (pos ? "," : "") + std::to_string(value);
        return text + "]";
      };
      auto lists = [&](::mlir::ArrayAttr attr) {
        std::string text = "[";
        for (auto [pos, entry] : ::llvm::enumerate(attr))
          text += (pos ? "," : "") +
                  list(::llvm::cast<::mlir::DenseI64ArrayAttr>(entry)
                           .asArrayRef());
        return text + "]";
      };
      std::string inits = "[";
      for (auto [pos, init] : ::llvm::enumerate(getFieldInits())) {
        auto real = ::llvm::dyn_cast<::mlir::FloatAttr>(init);
        ::llvm::APInt bits =
            real ? real.getValue().bitcastToAPInt()
                 : ::llvm::cast<::mlir::IntegerAttr>(init).getValue();
        inits += (pos ? "," : "") +
                 ::llvm::toString(bits, /*Radix=*/10, /*Signed=*/false);
      }
      inits += "]";
      ::llvm::SmallVector<int64_t> setWidths;
      for (::mlir::Value set : getSets())
        setWidths.push_back(
            ::llvm::cast<ChannelType>(set.getType()).getDataBitWidth());
      auto str = [&](::llvm::StringRef name, const std::string &value) {
        return ::mlir::NamedAttribute(::mlir::StringAttr::get(ctx, name),
                                      ::mlir::StringAttr::get(ctx, value));
      };
      return ::llvm::SmallVector<::mlir::NamedAttribute>{
        str("FIELD_WIDTHS", list(getFieldWidths())),
        str("FIELD_INITS", inits),
        str("FSM_FIELD",
            std::to_string(static_cast<int64_t>(getFsmField()))),
        str("FIELD_ARRAY", list(getFieldArray())),
        str("FIELD_ELEM", list(getFieldElem())),
        str("READ_FIELDS", lists(getReadFields())),
        str("SET_WIDTHS", list(setWidths)),
        str("WRITE_SET", list(getWriteSet())),
        str("WRITE_NEXT", list(getWriteNext())),
        str("WRITE_GO", list(getWriteGo())),
        str("WRITE_ITEMS", lists(getWriteItems())),
        str("WRITE_FLOATS", lists(getWriteFloats()))
      };
    }
  }];
}

def WatchedMergeOp : Handshake_Op<"watched_merge", [
  HasClock,
  NamedIOInterface
]> {
  let summary = "a merge that tells each writer when its token has left";
  let description = [{
    The port several exclusive writers push to and each writer's watch of
    its own push, in one unit: `n` inputs of one type, one output of that
    type, and one control `left<i>` an input.

    Input i's token passes to the output and a token leaves on `left<i>` in
    ONE cycle: the transfers happen together or not at all. That is what a
    lazy fork on each input in front of a merge gives while no channel
    separates the two, and it is why they are one unit here. Built of the
    two ops, the fork's copy travels to the merge on a channel; a slot
    placed on that channel lets the fork say "left" while the token is
    still in the slot, and a later token on a lower input then passes it:
    the port's order is lost. Here there is no such channel. A slot on an
    input, on the output or on a `left<i>` changes the cycles and never the
    order.

    THE HANDSHAKE. Input i offers when it is valid and its `left<i>` can be
    taken. The lowest input that offers is selected, as a merge selects its
    lowest valid input (exclusive writers leave the selection nothing to
    decide). The output is valid when an input offers, with the selected
    input's data. The selected input is ready, and its `left<i>` valid,
    when the output is ready. So the output's valid reads the `left`
    readies and a `left<i>`'s valid reads the output's ready, a lazy fork's
    two rules; and a `left<i>`'s valid reads its own ready, as a merge's
    input ready reads its valid: a consumer of `left<i>` whose ready reads
    its valid would close a loop through the unit.

    `leftSlots`: each `left<i>` leaves through a transparent slot of the
    unit, a `ONE_SLOT_BREAK_R` buffer inside it. The slot holds the control
    until it is taken, so input i's token passes to the output whether or
    not `left<i>` is taken in that cycle, and a `left<i>`'s ready reaches
    nothing but the slot's register. An elastic round whose firing pushes
    to several ports needs it: the firing joins its `left`s, and without
    the slots its pushes could only leave together.

    The inputs, all of the output's type, carry no extra signal.

    Example:

    ```mlir
    %out, %lefts:2 = watched_merge %a, %b : <i32>
    %out, %lefts:3 = watched_merge %a, %b, %c {leftSlots} : <i32>
    ```
  }];

  let arguments = (ins Variadic<HandshakeType>:$dataOperands,
                       UnitAttr:$leftSlots);
  let results = (outs HandshakeType:$out,
                      Variadic<ControlType>:$lefts);

  // Builds the op with its result types: the inputs' type, and a control
  // an input.
  let builders = [
    OpBuilder<(ins "::mlir::ValueRange":$dataOperands,
                   CArg<"bool", "false">:$leftSlots)>
  ];

  let hasCustomAssemblyFormat = 1;
  let hasVerifier = 1;

  let extraClassDeclaration = [{
    /// The RTL's port names: `ins_<i>` (an array, as a merge's inputs),
    /// `outs`, and `left<i>` (no `_` before the index: each its own port).
    std::string getOperandName(unsigned idx);
    std::string getResultName(unsigned idx);
  }];

  let extraClassDefinition = [{
    ::mlir::FailureOr<::llvm::SmallVector<::mlir::NamedAttribute>>
    WatchedMergeOp::getRTLParameters() {
      // The inputs and whether each `left` has its slot. The token's width
      // reaches the generator as BITWIDTH, read from the first input at
      // export.
      ::mlir::MLIRContext *ctx = (*this)->getContext();
      ::mlir::Type ui32 = ::mlir::IntegerType::get(ctx, 32, ::mlir::IntegerType::Unsigned);
      auto num = [&](uint64_t v) { return ::mlir::IntegerAttr::get(ui32, v); };
      return ::llvm::SmallVector<::mlir::NamedAttribute>{
        {::mlir::StringAttr::get(ctx, "SIZE"), num((*this)->getNumOperands())},
        {::mlir::StringAttr::get(ctx, "LEFT_SLOTS"), num(getLeftSlots() ? 1 : 0)}
      };
    }
  }];
}

def BufferOp : Handshake_Op<"buffer", [
  HasClock,
  SameOperandsAndResultType,
  SimpleNamedIO,
  DeclareOpInterfaceMethods<BufferLikeOpInterface, []>
]> {
  let summary = "buffer operation";
  let description = [{
    Represents an arbitrary buffer whose properties (e.g., type, latency, and number of
    slots) are dictated by HW parameters.
  }];

  let arguments = (ins HandshakeType:$operand,
                       Handshake_BufferTypeAttr:$bufferType,
                       ConfinedAttr<I64Attr, [IntMinValue<1>]>:$numSlots,
                       ConfinedAttr<I64Attr, [IntMinValue<0>]>:$dvLatency);

  let results = (outs HandshakeType:$result);

  let extraClassDeclaration = [{
    // can a data token bypass the buffer
    bool isBypassDV(){
      switch (getBufferType()) {
        case BufferType::ONE_SLOT_BREAK_DV:
        case BufferType::FIFO_BREAK_DV:
        case BufferType::SHIFT_REG_BREAK_DV:
        case BufferType::ONE_SLOT_BREAK_DVR:
        case BufferType::COUNTER_BUFFER:
          return false;
        case BufferType::ONE_SLOT_BREAK_R:
        case BufferType::FIFO_BREAK_NONE:
          return true;
      }
      llvm_unreachable("Unknown BufferType in isBypassDV()");
    }

    int64_t getLatencyDV() {
      return (*this)->getAttrOfType<IntegerAttr>("dvLatency").getInt();
    }
  }];


  let builders = [
    OpBuilder<(
      ins
        "Value":$operand,
        "int":$numSlots,
        "::dynamatic::handshake::BufferType":$bufferType,
        CArg<"std::optional<int64_t>", "std::nullopt">:$dvLatency
    ), [{
      int64_t resolvedDvLatency = 0;
      switch (bufferType) {
        case BufferType::ONE_SLOT_BREAK_R:
        case BufferType::FIFO_BREAK_NONE:
          resolvedDvLatency = 0;
          break;
        case BufferType::ONE_SLOT_BREAK_DV:
        case BufferType::FIFO_BREAK_DV:
        case BufferType::ONE_SLOT_BREAK_DVR:
          resolvedDvLatency = 1;
          break;
        case BufferType::SHIFT_REG_BREAK_DV:
          resolvedDvLatency = numSlots;
          break;
        case BufferType::COUNTER_BUFFER:
          // Legality of (bufferType, dvLatency) checked by BufferOp::verify()
          resolvedDvLatency = dvLatency.value_or(0);
          break;
      }

      $_state.addOperands(operand);
      $_state.addTypes(operand.getType());
      $_state.addAttribute("bufferType", ::dynamatic::handshake::BufferTypeAttr::get($_builder.getContext(), bufferType));
      $_state.addAttribute("numSlots", $_builder.getI64IntegerAttr(numSlots));
      $_state.addAttribute("dvLatency",
                           $_builder.getI64IntegerAttr(resolvedDvLatency));
    }]>
  ];


  let assemblyFormat = [{
    $operand `,` `bufferType` `=` $bufferType `,` `numSlots` `=` $numSlots `,` `dvLatency` `=` $dvLatency attr-dict `:` custom<HandshakeType>(type($operand))
  }];

  let hasVerifier = 1;

  let extraClassDefinition = [{
    ::mlir::FailureOr<::llvm::SmallVector<::mlir::NamedAttribute>>
    BufferOp::getRTLParameters() {
      ::mlir::MLIRContext *ctx = (*this)->getContext();
      ::mlir::Type ui32 = ::mlir::IntegerType::get(ctx, 32, ::mlir::IntegerType::Unsigned);
      ::llvm::SmallVector<::mlir::NamedAttribute> params;
      params.push_back({::mlir::StringAttr::get(ctx, "BITWIDTH"),
                        ::mlir::TypeAttr::get(getOperand().getType())});
      params.push_back({::mlir::StringAttr::get(ctx, "NUM_SLOTS"),
                        ::mlir::IntegerAttr::get(ui32, (unsigned)getNumSlots())});
      if (getBufferType() == ::dynamatic::handshake::BufferType::COUNTER_BUFFER)
        params.push_back({::mlir::StringAttr::get(ctx, "DV_LATENCY"),
                          ::mlir::IntegerAttr::get(ui32, (unsigned)getLatencyDV())});
      params.push_back({::mlir::StringAttr::get(ctx, "BUFFER_TYPE"),
                        ::mlir::StringAttr::get(ctx, stringifyEnum(getBufferType()))});
      return params;
    }
  }];
}

def InitOp : Handshake_Op<"init", [
  HasClock,
  SameOperandsAndResultType,
  SimpleNamedIO
]> {
  let summary = "init operation";
  let description = [{
    A single-slot buffer which contains a token in its reset state.
    Similar to a buffer, its timing behavior is configurable.
  }];

  let arguments = (ins HandshakeType:$operand);
  let results = (outs HandshakeType:$result);


  let assemblyFormat = [{
    $operand attr-dict `:` custom<HandshakeType>(type($operand))
  }];

  let extraClassDefinition = [{
    ::mlir::FailureOr<::llvm::SmallVector<::mlir::NamedAttribute>>
    InitOp::getRTLParameters() {
      return ::llvm::SmallVector<::mlir::NamedAttribute>{
      };
    }
  }];
}

def NDWireOp : Handshake_Op<"ndwire", [
  HasClock,
  SameOperandsAndResultType,
  SimpleNamedIO
]> {
  let summary = "non-deterministic wire operation";
  let description = [{
    Represents a wire that non-determinastically stalls the propagation of a signal.
  }];

  let arguments = (ins HandshakeType:$operand);
  let results = (outs HandshakeType:$result);

  let assemblyFormat = [{
    $operand attr-dict `:` custom<HandshakeType>(type($operand))
  }];

  let extraClassDefinition = [{
    ::mlir::FailureOr<::llvm::SmallVector<::mlir::NamedAttribute>>
    NDWireOp::getRTLParameters() {
      ::mlir::MLIRContext *ctx = (*this)->getContext();
      return ::llvm::SmallVector<::mlir::NamedAttribute>{
        {::mlir::StringAttr::get(ctx, "BITWIDTH"),
         ::mlir::TypeAttr::get(getOperand().getType())}
      };
    }
  }];
}

class Handshake_ForkOp<string mnemonic, list<Trait> traits = []> :
  Handshake_Op<mnemonic, traits # [
    Pure,
    HasClock,
    SameOperandsAndResultType,
    ArrayOutputsNamedIO
]> {
  let arguments = (ins HandshakeType:$operand);
  let results = (outs Variadic<HandshakeType>:$result);

  let builders = [OpBuilder<
    (ins "Value":$operand, "unsigned":$size), [{
      $_state.addOperands(operand);
      SmallVector<Type> resultTypes {size, operand.getType()};
      $_state.addTypes(resultTypes);
    }]>
  ];

  let assemblyFormat = [{
    custom<SingleTypedHandshakeOp>($operand, attr-dict,
                                   type($operand), type($result))
  }];

  let extraClassDefinition = [{
    ::mlir::FailureOr<::llvm::SmallVector<::mlir::NamedAttribute>>
    $cppClass::getRTLParameters() {
      ::mlir::MLIRContext *ctx = (*this)->getContext();
      ::mlir::Type ui32 = ::mlir::IntegerType::get(ctx, 32, ::mlir::IntegerType::Unsigned);
      return ::llvm::SmallVector<::mlir::NamedAttribute>{
        {::mlir::StringAttr::get(ctx, "SIZE"),
         ::mlir::IntegerAttr::get(ui32, (unsigned)(*this)->getNumResults())},
        {::mlir::StringAttr::get(ctx, "BITWIDTH"),
         ::mlir::TypeAttr::get(getOperand().getType())}
      };
    }
  }];
}

def ForkOp : Handshake_ForkOp<"fork", [
  DeclareOpInterfaceMethods<EagerForkLikeOpInterface, []>
]> {
  let summary = "eager fork operation";
  let description = [{
    A single input is replicated to N outputs and distributed to each
    output as soon as the corresponding successor is available.

    Example:

    ```mlir
    %1:2 = fork [2] %0 : !handshake.channel<i32>
    ```
  }];
}

def LazyForkOp : Handshake_ForkOp<"lazy_fork"> {
  let summary = "lazy fork operation";
  let description = [{
    A single input is replicated to N outputs and distributed to each
    output when all successors are available.

    Example:

    ```mlir
    %1:2 = lazy_fork [2] %0 : !handshake.channel<i32>
    ```
  }];
}

def FirstOp : Handshake_Op<"first", [
  Pure,
  SameOperandsAndResultType,
  VariadicHasElement<"dataOperands">,
  DeclareOpInterfaceMethods<MergeLikeOpInterface, ["getDataResult"]>,
  ArrayInputsNamedIO
]> {
  let summary = "first-wins merge with full consumption";
  let description = [{
    A merge that arbitrates by ARRIVAL and consumes every input.

    `merge` propagates one input and consumes ONE token per firing. `first`
    consumes exactly one token on EVERY input per round and emits one. The two
    are not interchangeable: lowering an N-input round through `merge` strands
    N-1 tokens, which reappear in the next round and shift every later decision
    by one.

    The emitted payload is the first non-zero one to ARRIVE. A payload of `0` is
    reserved for "nothing selected", so a winner is distinguishable from a
    loser, and if every input carries zero the output is zero. Inputs arriving
    in the same cycle are resolved by operand order, which is free to choose
    because operands of a `first` are incomparable by construction.

    This is what distinguishes it from a chain of `select`: the chain resolves
    in OPERAND order, so a slow input early in that order stalls the whole unit
    even when it carries nothing. `first` waits only for a winner.

    Each input gives one token a round and is then not ready until the round
    completes -- and is ready again in the cycle it completes, to give the
    next round's token at once. Whether the round completes this cycle is
    the other inputs' arrivals and the answer's transfer, so each input's
    `ready` reads the registers, the OTHER inputs' `valid` and the output's
    `ready`, as a join's does; never its own `valid`. The valid and the data
    out are combinational in the inputs (latency zero) and read no `ready`.
    A unit whose `valid` reads a `ready` (a lazy fork) upstream of two inputs
    of one `first` therefore closes a combinational loop through it,
    valid -> ready -> valid, even where the logic masks it: static timing,
    Verilator and NuSMV all see it.

    Example:

    ```mlir
    %0 = first %a, %b, %c : !handshake.channel<i2>
    ```
  }];

  let arguments = (ins Variadic<HandshakeType>:$dataOperands);
  let results = (outs HandshakeType:$result);

  let assemblyFormat = [{
    $dataOperands attr-dict `:` custom<HandshakeType>(type($result))
  }];

  let extraClassDefinition = [{
    ::mlir::FailureOr<::llvm::SmallVector<::mlir::NamedAttribute>>
    FirstOp::getRTLParameters() {
      ::mlir::MLIRContext *ctx = (*this)->getContext();
      ::mlir::Type ui32 = ::mlir::IntegerType::get(ctx, 32, ::mlir::IntegerType::Unsigned);
      return ::llvm::SmallVector<::mlir::NamedAttribute>{
        {::mlir::StringAttr::get(ctx, "SIZE"),
         ::mlir::IntegerAttr::get(ui32, (unsigned)(*this)->getNumOperands())},
        {::mlir::StringAttr::get(ctx, "BITWIDTH"),
         ::mlir::TypeAttr::get(getResult().getType())}
      };
    }
  }];
}

def PriorityOp : Handshake_Op<"priority", [
  Pure,
  AllTypesMatch<["hi", "lo", "result"]>,
  NamedIOInterface
]> {
  let summary = "priority merge that waits for its high input only";
  let description = [{
    `hi` when it carries something, `lo` otherwise -- decided the moment the
    tokens it holds determine the answer. A payload of `0` is the reserved
    "nothing selected", as for `first`.

    It consumes exactly one token on EACH input per round, each the cycle it
    arrives (a `seen` bit per input: an input that has given its token is
    not ready again until the round closes), and emits exactly one:

      - `hi`, the cycle a non-zero `hi` arrives, whether `lo` has arrived or
        not; a `lo` that arrives later is absorbed;
      - when `hi` arrives zero, `lo`, the cycle `lo` is there (it may have
        arrived first, and is then held).

    The round closes once both inputs are in and the answer has been taken,
    in either order.

    Why it is not built from the stock units: the step
    `hi | (lo & (hi == 0))` is made of joins, so it waits for `lo` even when
    `hi` already decides, and a slow `lo` holds up every answer. Why it is
    not `first`: `first` takes whichever non-zero arrives first, and a
    non-zero `lo` arriving before `hi` would win. Here `hi` is waited for,
    always -- declaring a priority is declaring that wait -- and `lo` never
    is when `hi` decides.

    An input that has given its token is ready again in the cycle the round
    completes, to give the next round's token at once; with the answer out
    earlier, a non-zero `hi` among those is answered in that same cycle.
    Whether the round completes this cycle is the other input's arrival and
    the answer's transfer, so each input's `ready` reads the registers, the
    OTHER input's `valid` and the output's `ready`, as a join's does; never
    its own `valid`. The valid and the data out are combinational in the
    inputs (latency zero) and read no `ready`. A unit whose `valid` reads a
    `ready` (a lazy fork) upstream of both inputs therefore closes a
    combinational loop through the unit, valid -> ready -> valid, even where
    the logic masks it (a lazy fork into `hi` and `lo` makes them arrive
    together): static timing, Verilator and NuSMV all see it. A dataless
    form would decide nothing (the payload is the answer), so the channels
    carry data and no extra signals.

    Example:

    ```mlir
    %0 = priority %hi, %lo : <i4>
    ```
  }];

  let arguments = (ins HandshakeType:$hi, HandshakeType:$lo);
  let results = (outs HandshakeType:$result);
  let hasVerifier = 1;

  let assemblyFormat = [{
    $hi `,` $lo attr-dict `:` custom<HandshakeType>(type($result))
  }];

  let extraClassDeclaration = [{
    // Operand 0 is `hi`, operand 1 `lo`; the result is `outs`, the name the
    // RTL generators give it.
    std::string getOperandName(unsigned idx) {
      assert(idx < 2 && "index too high");
      return idx == 0 ? "hi" : "lo";
    }
    std::string getResultName(unsigned idx) {
      assert(idx < 1 && "index too high");
      return "outs";
    }
  }];

  let extraClassDefinition = [{
    ::mlir::FailureOr<::llvm::SmallVector<::mlir::NamedAttribute>>
    PriorityOp::getRTLParameters() {
      ::mlir::MLIRContext *ctx = (*this)->getContext();
      return ::llvm::SmallVector<::mlir::NamedAttribute>{
        {::mlir::StringAttr::get(ctx, "BITWIDTH"),
         ::mlir::TypeAttr::get(getResult().getType())}
      };
    }
  }];
}

def RaceOp : Handshake_Op<"race", [
  Pure,
  AttrSizedOperandSegments,
  NamedIOInterface
]> {
  let summary = "a whole racing decision in one unit";
  let description = [{
    A decision among CANDIDATES, each answered the cycle the inputs that have
    arrived determine it -- a decision a nest of `first` and `priority` units
    over guards may make (how the two differ is below), in one unit whose
    depth is logarithmic where the nest's is the nest's. A payload of `0` is
    the reserved "nothing selected", as for `first` and `priority`.

    The inputs are `tokens`, channels of the result's type (a one-hot-or-zero
    decision computed elsewhere), and `flags`, one-bit channels. Each input
    gives ONE token a round, taken the cycle it arrives (a `seen` bit an
    input), and the unit emits ONE answer a round. A flag arrived 1 is TRUE,
    arrived 0 FALSE; a token arrived non-zero CARRIES, arrived zero is EMPTY.

    `candidates` is an array of dictionaries, one per candidate, in index
    order:

      - `payload` (an integer, non-zero, of at most the result's width): what
        the candidate answers; or `token` (an index into `tokens`): the
        candidate is that token, and answers its payload (several candidates
        may share an answer: ALTERNATIVES, below);
      - `flags`: flag inputs required TRUE; `unless`: flag inputs required
        FALSE (both `array<i64>`, optional);
      - `after`: the candidates that must be REFUSED before this one may win
        (`array<i64>`, optional) -- every candidate with priority over it,
        through any chain of priorities, so the list is transitively closed.

    A candidate is ENABLED when each of its flags arrived true, each of its
    unless flags arrived false and its token carries; REFUSED when one of
    its flags arrived false, one of its unless flags true, or its token
    empty. It WINS when it is enabled and every candidate of `after` is
    refused. The unit emits the payload of the lowest-index winner the first
    cycle one wins, and zero the first cycle every candidate is refused,
    whether or not every input has arrived. Two winners in one cycle are
    incomparable (one after the other cannot win together: its predecessor
    is enabled, not refused), so the index order is free to break the tie.
    Once every input has arrived some candidate has won or all are refused,
    so a round always answers.

    A list names a flag once, but a flag may be both among a candidate's
    `flags` and among its `unless` -- a guard over P and not P, which is
    what formation makes of an action with both predicates (it shares one
    flag between them). Such a candidate is never enabled and is refused the
    cycle that flag arrives: the nest's guard that can never pass.

    ALTERNATIVES. Several candidates may answer the same: one payload, or
    one token input (an input is read by every candidate that names it).
    Each is an ALTERNATIVE of that answer, which wins when any of them wins:
    the same candidate under other predecessors. Alternatives read the same
    flags (`flags` and `unless`, each compared as a set) and differ in
    `after` (a set too). Two of one answer over other flags would be two
    guards of one answer, which no nest makes, and are refused; two after
    the same candidates would be one alternative written twice, and are
    refused. They are what a SHARED subtree of a nest becomes in one race: esa
    synthesis shares a subnetwork between the decisions that read it (its
    W(y), through an `esa.fork`), and a race that takes such a subtree in
    once for each position that reads it gives each copy of its candidates
    that position's predecessors, so the same guard, or the same settled
    token, enters under two sets of dominators (F(P(h, S), P(k, S)): S's
    answer wins once h or k is refused). Nothing else changes: alternatives
    that win in one cycle carry the same payload, so the lowest-index
    winner answers what any of them would; a stalled answer is held as any;
    and every candidate refused, alternatives included, is still zero.

    That is what a nest of `esa.f` and `esa.p` over guards may answer: F adds
    no predecessor, P(hi, lo) puts every candidate of `hi` in the `after` of
    every candidate of `lo`; a guard over flags is a candidate with its flags,
    a negated flag one of its `unless`; a settled subnetwork, a token; a
    subtree read in several places, its candidates once a place. The
    race differs from the nest in two ways, both within the specification's
    freedom. It keeps ONE round for all its inputs, where each unit of a nest
    closes its own: no input gives round n+1's token before every input has
    given round n's, so without abort-losers a next round can wait for a
    late input of the previous one (P(a, P(b, c)) with c late: a nest's P
    answers the next round from a while the unit under its lo still waits
    for c; the race answers it once c is in). Under abort-losers, which has
    every late input in by the next round's start, the race is never later
    than the nest. And among candidates released in the same cycle it takes
    the lowest index, where a nest's F has kept the first to arrive
    (P(a, F(b, c)) with c before b, both released by a's refusal: the race
    answers b, the nest c). At full rate the two are the same cycle for
    cycle.

    Unlike `first`, a race is not MergeLike, on purpose: it merges no
    control-flow paths, and buffer placement gives a MergeLike unit a
    transparent and an opaque slot on its output and takes it for a
    backedge's destination, which a decision inside one round does not need.
    The chain of firsts it replaces gets both; the race is not to be made
    MergeLike for parity with it.

    The round, as `first`'s: an answer found while the output is stalled is
    held; once answered, the unit absorbs the late inputs. An input that has
    given its token is ready again in the cycle the round completes (every
    other input arrived, the answer taken or being taken), to give the next
    round's token at once; with the answer out earlier, a next round decided
    by those tokens alone -- a winner, or every candidate refused -- is
    answered in that same cycle. Each input's `ready` reads the registers,
    the OTHER inputs' `valid` and the output's `ready`, never its own
    `valid`; the valid and the data out are combinational in the inputs
    (latency zero) and read no `ready`. A unit whose `valid` reads a `ready`
    (a lazy fork) upstream of two inputs of one race therefore closes a
    combinational loop through it, as through a `first`.

    WITH `reopen_after_taken` an input that gave its token is ready again
    once every other input has arrived and the answer was taken in an
    EARLIER cycle, not in the cycle it is being taken: no input's `ready`
    reads the output's `ready` (they read the registers and the other
    inputs' `valid`), so the readers' ready back ends in the unit's
    registers instead of running on through its inputs into whatever
    produced them -- a guard's body and its argument latches. What it can
    cost is a cycle to a next round's token offered in the very cycle the
    round's answer is taken. It is therefore for a round where no input
    offers its next round's token in that cycle -- which the round's
    producer must argue input by input, since the answer's reader can lag
    the race (an eager fork between the two lets one branch transfer while
    another stalls, so the race need not fire in the cycle any one reader
    takes); StreamBlocks' `abort-losers` argues it of a round whose losers
    a `commit` stops. And even then the next answer comes in the same cycle,
    since such a token, taken in the answer's cycle, is decided from the
    registers the cycle after, and, left offered, is decided from the input
    in that cycle. The answer out earlier (`emitted`) reopens the inputs as
    before, in the round's completing cycle, and the early answer of the next
    round in that cycle is unchanged.

    Example: P(F(t, g(a, not b)), h(c)) -- the settled token t, guard g over
    the flags a and not b, and the guard h, after both:

    ```mlir
    %0 = race [%t] [%a, %b, %c] {candidates = [
           {token = 0 : i64},
           {payload = 2 : i3, flags = array<i64: 0>, unless = array<i64: 1>},
           {payload = 4 : i3, flags = array<i64: 2>, after = array<i64: 0, 1>}
         ]} : <i3>
    ```

    The RTL generators read the structure from `CANDIDATES` (see
    `getCandidatesEncoding`).
  }];

  let arguments = (ins Variadic<ChannelType>:$tokens,
                       Variadic<ChannelType>:$flags,
                       ArrayAttr:$candidates,
                       UnitAttr:$reopen_after_taken);
  let results = (outs ChannelType:$result);
  let hasVerifier = 1;

  let assemblyFormat = [{
    ` ` `[` $tokens `]` `[` $flags `]` attr-dict `:`
    custom<RaceType>(type($result), ref($tokens), ref($flags), type($tokens),
                     type($flags))
  }];

  let extraClassDeclaration = [{
    // Operands `tokens_<i>` then `flags_<i>`, indexed even when one: the
    // RTL's ports are arrays (`tokens`, `flags`). The result is `outs`.
    std::string getOperandName(unsigned idx) {
      unsigned numTokens = getTokens().size();
      assert(idx < getNumOperands() && "index too high");
      return idx < numTokens ? "tokens_" + std::to_string(idx)
                             : "flags_" + std::to_string(idx - numTokens);
    }
    std::string getResultName(unsigned idx) {
      assert(idx < 1 && "index too high");
      return "outs";
    }

    /// The candidates, decoded from the attribute (the verifier has checked
    /// them).
    ::llvm::SmallVector<RaceCandidate> getCandidateList();

    /// The candidates as the RTL generators read them, `CANDIDATES`: one
    /// candidate after the other, separated by '/', each a ':'-separated list
    /// of fields, a field a letter and a comma-separated list of numbers --
    /// `p<payload>` or `t<token>` first, then `f<flags>`, `u<unless>`,
    /// `a<after>` where not empty. P(F(t, g(a, not b)), h(c)) above is
    /// "t0/p2:f0:u1/p4:f2:a0,1". Digits, letters, ',', ':' and '/' only: it
    /// goes through a shell and Python's literal_eval unquoted by anything
    /// but the configuration's quotes.
    std::string getCandidatesEncoding();
  }];

  let extraClassDefinition = [{
    ::mlir::FailureOr<::llvm::SmallVector<::mlir::NamedAttribute>>
    RaceOp::getRTLParameters() {
      ::mlir::MLIRContext *ctx = (*this)->getContext();
      ::mlir::Type ui32 = ::mlir::IntegerType::get(ctx, 32, ::mlir::IntegerType::Unsigned);
      ::llvm::SmallVector<::mlir::NamedAttribute> params{
        {::mlir::StringAttr::get(ctx, "SIZE_TOKENS"),
         ::mlir::IntegerAttr::get(ui32, (unsigned)getTokens().size())},
        {::mlir::StringAttr::get(ctx, "SIZE_FLAGS"),
         ::mlir::IntegerAttr::get(ui32, (unsigned)getFlags().size())},
        {::mlir::StringAttr::get(ctx, "BITWIDTH"),
         ::mlir::TypeAttr::get(getResult().getType())},
        {::mlir::StringAttr::get(ctx, "CANDIDATES"),
         ::mlir::StringAttr::get(ctx, getCandidatesEncoding())}
      };
      // only where set: the plain race keeps its parameters
      if (getReopenAfterTaken())
        params.push_back({::mlir::StringAttr::get(ctx, "REOPEN_AFTER_TAKEN"),
                          ::mlir::IntegerAttr::get(ui32, 1)});
      return params;
    }
  }];
}

def CommitOp : Handshake_Op<"commit", [
  Pure,
  AllTypesMatch<["ins", "outs"]>,
  NamedIOInterface
]> {
  let summary = "a wire that says when its token has passed";
  let description = [{
    `outs` is `ins`, unchanged and with no register: valid, data and ready
    pass straight through, latency zero. `kill` is high the cycle the token
    transfers -- `ins` valid and `outs` ready -- and while the circuit is
    under reset.

    It is how a round stops what it no longer needs. Producers racing to a
    decision (`first`, `priority`) that write no state and push nothing hold
    nothing anyone outside them can see, so once the decision has gone
    through the commit, the ones still working can be reset and nobody can
    tell. Their units carry `handshake.kill_domain`, the commit's `domain`,
    and the hardware lowering gives each of them `kill` as its reset --
    synchronous, as every unit's is, so they are idle the cycle after the
    decision. A `load` with the attribute is not reset (its address side
    faces a memory controller, which cannot forget a granted request): it
    drops the words it still owes the units that were, at most three, which
    only a memory controller on its address bounds. A `stand_in` answers
    for a stopped producer in the round it was stopped. A unit of a domain
    holds nothing or is reset synchronously (a reset made by logic glitches);
    the lowering refuses any other kind in one, and a commit, a stand-in, a
    store, a memory interface or an end with the attribute.

    A domain may have several commits: decisions taken on different channels
    that stop the same units (the per-state decisions of an actor, each
    stopping the guard its states share). The domain's kill is the OR of
    their kills -- one gate, which the lowering adds -- so its units reset at
    the transfer of any of them. The OR is one kill: a cycle in which any of
    the domain's commits transfers ends one round of its units and of the
    stand-ins on those kills, and takes back whatever the units hold.

    So the rounds of a domain never overlap: a round of the domain starts (a
    token enters one of its units: a start, a latched argument, an address)
    only after the previous commit of the domain has transferred. Then no two
    of its commits transfer in one cycle, and a kill takes back only the work
    of the round it ends. Decisions merely exclusive in time are not enough.
    If state B's start enters the domain before state A's commit has
    transferred, A's kill wipes it with A's round; the stand-in ends one
    round, A's, and B's decision waits for ever for the domain's token. The
    circuit's producer keeps the promise (an actor's states are exclusive,
    and a sharing state's permit into the domain waits until the commit that
    ends the domain's previous round, whichever it is, has transferred). With
    `kill_at_valid` (below) the promise is about the KILL instead: a round of
    the domain starts only after the previous commit's kill, its token's
    first valid cycle. The lowering does not check it. The stand-in's VHDL
    and Verilog assert in simulation that no two of its kills are high in one
    cycle, and the SMV `kill_or` defines `many` (two or more of its inputs
    high) for an observer to state it.

    Every unit's domain has a commit, and every commit's domain has a unit or
    a stand-in: the lowering refuses the others.

    A commit names ONE domain. A decision that stops two domains goes through
    two commits in series, the second's `ins` the first's `outs`: a commit is
    a wire, so the two see the same transfer in the same cycle, each its kill
    at its own output, and stop their domains together. Two commits of one
    domain in series (directly or with other commits between) are refused:
    they see one transfer and end one round, so the second is redundant, and
    a stand-in on both would see two kills high in a cycle that ends one
    round.

    `kill` is a raw wire, as an `unbundle`'s signals are: no token, nothing
    waits for it.

    WITH `kill_at_valid` the kill comes when the token is FIRST OFFERED
    instead: `kill` is high in the first cycle `ins` is valid with a token,
    whether or not `outs` is ready, and not again for that token, its
    transfer included; the next token's first cycle is a kill again. One
    flip-flop holds "offered and not taken last cycle" (`killed`, reset
    low); the channel is still a wire, and `kill` is `rst or (ins_valid and
    not killed)`. It is for a decision HELD from the cycle it is first
    offered -- a `race`, a `first` or a `priority` keeps its answer, valid
    and payload, until taken, and so do the forks and joins between it and
    the commit, which pass that hold through (the commit need not read the
    deciding unit itself: in StreamBlocks' lowering it reads the decision
    through its fork and the round's room mask, an `andi`) -- whose losers
    are known then: they can be stopped then, and the kill reads no `ready`,
    so the readers' ready back through the dispatch is not on the reset's
    path to every unit of the domain.

    Most of what is above holds of the earlier kill, which comes at or
    before the transfer: one kill a token, so one round ended a token (a
    stand-in owes at most one zero), and the units of the domain are idle
    from the cycle after the kill, earlier. While the token waits, the
    stopped producers' zeros reach the decision, which has answered and
    absorbs them as late losers.

    The PROMISE moves with the kill. Under `kill_at_valid` the producer
    promises that a round of the domain starts only after the previous
    commit's KILL, the first valid cycle of its token -- which it may keep
    before that token's transfer (StreamBlocks' lowering does so, with
    convert-esa-to-handshake{commit-watch=false}, where every token that
    starts its next round comes out of a reader of the commit's `outs`, so no
    sooner than the cycle after the kill). The transfers then kill nothing,
    and two commits of one domain may transfer in the same cycle; their
    kills, one at each token's first valid cycle, still come one a cycle,
    which is what the domain's OR and its stand-ins need. A producer that
    keeps only the transfer-ordered promise keeps this one too.

    One obligation MOVES, and it is the producer's: every token of a round
    must enter the domain no later than the cycle the round's decision is
    first offered. Under the transfer's kill, a token entering between the
    decision's first valid cycle t and its transfer T is wiped at T+1 with
    the rest of its round; under `kill_at_valid` the domain was reset at
    t+1 already, so that token is not wiped -- the domain takes it for the
    next round's, and the round it belongs to is short of it. (StreamBlocks'
    lowering meets the obligation by what it lets into a domain: copies of
    the round's permit, raw wires sampled with one, and the domain's own
    loads' words, which the dropping load discards by count whenever they
    arrive.)

    A commit's `ins` must hold its token until taken, as every channel
    does: a token REPLACED under valid without a transfer would leave
    `killed` set and its successor unkilled, and one WITHDRAWN -- its valid
    falling -- and offered again would be killed twice, since `killed`
    (`ins_valid and not outs_ready`) clears when valid falls.

    Inside a domain the kill withdraws tokens, by design: a channel between
    two units of a domain (the latch to the guard's body, a load's word to
    the units it serves) may see `valid` fall at the kill edge with no
    transfer, and its reader, reset in the same edge, never sees it. A
    protocol monitor that checks every channel (`valid` held until `ready`,
    a formal property on each channel) must exempt the channels inside a
    kill domain. The channels out of one -- through a `stand_in`, or as a
    load's address -- keep the protocol.

    Example:

    ```mlir
    %decision, %kill = commit %choice {domain = 0 : ui32} : <i3>
    // a decision that stops domains 1 and 2, the second shared with
    // another decision's commit
    %d1, %kill1 = commit %choice2 {domain = 1 : ui32} : <i3>
    %d2, %kill2 = commit %d1 {domain = 2 : ui32} : <i3>
    // the kill in the cycle the decision is first offered
    %d3, %kill3 = commit %choice3 {domain = 3 : ui32, kill_at_valid} : <i3>
    ```
  }];

  let arguments = (ins HandshakeType:$ins,
                       DefaultValuedAttr<UI32Attr, "0">:$domain,
                       UnitAttr:$kill_at_valid);
  let results = (outs HandshakeType:$outs, I1:$kill);
  let hasVerifier = 1;

  let assemblyFormat = [{
    $ins attr-dict `:` custom<HandshakeType>(type($outs))
  }];

  let extraClassDeclaration = [{
    std::string getOperandName(unsigned idx) {
      assert(idx < 1 && "index too high");
      return "ins";
    }
    std::string getResultName(unsigned idx) {
      assert(idx < 2 && "index too high");
      return idx == 0 ? "outs" : "kill";
    }
  }];

  let extraClassDefinition = [{
    ::mlir::FailureOr<::llvm::SmallVector<::mlir::NamedAttribute>>
    CommitOp::getRTLParameters() {
      ::mlir::MLIRContext *ctx = (*this)->getContext();
      ::llvm::SmallVector<::mlir::NamedAttribute> params{
        {::mlir::StringAttr::get(ctx, "BITWIDTH"),
         ::mlir::TypeAttr::get(getOuts().getType())}
      };
      // only where set: the transfer's commit keeps its parameters
      if (getKillAtValid()) {
        ::mlir::Type ui32 = ::mlir::IntegerType::get(ctx, 32, ::mlir::IntegerType::Unsigned);
        params.push_back({::mlir::StringAttr::get(ctx, "KILL_AT_VALID"),
                          ::mlir::IntegerAttr::get(ui32, 1)});
      }
      return params;
    }
  }];
}

def StandInOp : Handshake_Op<"stand_in", [
  AllTypesMatch<["ins", "outs"]>,
  NamedIOInterface
]> {
  let summary = "answers zero for a producer a commit stopped";
  let description = [{
    `outs` is `ins` while the producer answers. On a kill (a `commit`'s), if
    this round's token has not passed, the unit owes one: a zero, offered
    the NEXT cycle; `ins` passes again once it has been taken. The units
    downstream receive exactly one token a round whether the producer
    answered or was stopped (`commit`).

    `kills` are the kills of the commits of one domain, the producer's (a
    domain may have several, `commit`), and the stand-in takes all of its
    domain's commits, each once. The lowering refuses one that leaves a
    commit out -- that commit's kill would reset the producer with no zero
    owed here, and the reader of the round it ends would wait for ever -- and
    one that takes a kill twice (two bits high for one round). They are OR'd
    inside: a cycle in which any of them is high ends ONE round, and the unit
    is otherwise the same whatever their number. That is sound because the
    rounds of a domain never overlap (`commit`): a round of the domain starts
    only after the previous commit of the domain has killed -- at its
    transfer, or, with `kill_at_valid`, in its token's first valid cycle --
    so at most one of the kills is high in a cycle and it ends the round this
    stand-in is in. (A round started before the previous commit's kill is
    wiped by that kill, and its reader waits for ever for this unit's token.)
    The VHDL and Verilog forms assert in simulation that no two kills are
    high in one cycle outside reset.

    Two bits: the round's token has passed (a kill ends the round), a zero
    is owed. The zero is registered because a zero offered in the kill cycle
    would make `outs`'s valid depend on the decision's transfer, which
    depends on the readies of the units this token feeds: a combinational
    loop. While the zero is owed, `ins` is not ready (its producer has just
    been reset and offers nothing).

    A decision unit takes the zero for a late loser: a false flag reaching
    a `first` of negated flags, a `priority` or a `select` after the answer
    is absorbed like any late token, and changes nothing. The payload is an
    integer, so that there is a zero; no extra signals.

    The precondition: no kill while a token is offered at `outs` and not
    taken. Not an owed zero -- two bits hold one, so a kill while it waits
    would end two rounds with one zero, and the decision downstream would
    wait for ever for the second -- and not the producer's own token, which
    the reset would turn into a zero under `valid`, the data changing before
    the transfer. "Exactly one token a round" holds only under it. So the
    stand-in's one reader must take a token the cycle it arrives, or before
    the next kill of its domain -- as a decision unit takes a token of the
    round it is in on arrival, and a token of the next round offered while it
    still finishes this one in the cycle it reopens, which no kill of that
    next round precedes (a transfer in the kill's own cycle counts as passed)
    -- with nothing between them that can hold it back past that kill (an
    eager fork whose other reader stalls, a join waiting for another input).
    The VHDL and Verilog forms assert it in simulation; the hardware does not
    check it.

    Example:

    ```mlir
    %flag = stand_in %raw, %kill : <i1>
    %shared = stand_in %raw2, %kill1, %kill2 : <i1>
    ```
  }];

  let arguments = (ins HandshakeType:$ins, Variadic<I1>:$kills);
  let results = (outs HandshakeType:$outs);
  let hasVerifier = 1;

  let assemblyFormat = [{
    $ins `,` $kills attr-dict `:` custom<HandshakeType>(type($outs))
  }];

  let extraClassDeclaration = [{
    // The kills are one port of the RTL, `kill`, one bit a kill: `kill_0`,
    // `kill_1`, ... whatever their number.
    std::string getOperandName(unsigned idx) {
      assert(idx < getNumOperands() && "index too high");
      return idx == 0 ? "ins" : "kill_" + std::to_string(idx - 1);
    }
    std::string getResultName(unsigned idx) {
      assert(idx < 1 && "index too high");
      return "outs";
    }
    // The kill of a stand-in that takes one, null for one that takes
    // several: what a reader that expects one commit compares.
    ::mlir::Value getKill() {
      return getKills().size() == 1 ? getKills().front() : ::mlir::Value();
    }
  }];

  let extraClassDefinition = [{
    ::mlir::FailureOr<::llvm::SmallVector<::mlir::NamedAttribute>>
    StandInOp::getRTLParameters() {
      ::mlir::MLIRContext *ctx = (*this)->getContext();
      ::mlir::Type ui32 = ::mlir::IntegerType::get(ctx, 32, ::mlir::IntegerType::Unsigned);
      return ::llvm::SmallVector<::mlir::NamedAttribute>{
        {::mlir::StringAttr::get(ctx, "SIZE"),
         ::mlir::IntegerAttr::get(ui32, (unsigned)getKills().size())},
        {::mlir::StringAttr::get(ctx, "BITWIDTH"),
         ::mlir::TypeAttr::get(getOuts().getType())}
      };
    }
  }];
}

def MergeOp : Handshake_Op<"merge", [
  Pure,
  // SameOperandsAndResultsType is a built-in variant of AllTypesMatch with useful
  // builder behavior, supporting variadic operands.
  // MergeOp imposes this constraint to enforce that all the data types and
  // extra signals of operands and results match, while MuxOp and CMergeOp only
  // require that the data types match.
  SameOperandsAndResultType,
  VariadicHasElement<"dataOperands">,
  DeclareOpInterfaceMethods<MergeLikeOpInterface, ["getDataResult"]>,
  ArrayInputsNamedIO
]> {
  let summary = "merge operation";
  let description = [{
    The merge operation represents a (nondeterministic) merge operation. Any
    input is propagated to the single output. The number of inputs corresponds
    to the number of predecessor blocks.

    Example:

    ```mlir
    %0 = merge %a, %b, %c : !handshake.channel<i32>
    ```
  }];

  let arguments = (ins Variadic<HandshakeType>:$dataOperands);
  let results = (outs HandshakeType:$result);

  let assemblyFormat = [{
    $dataOperands attr-dict `:` custom<HandshakeType>(type($result))
  }];

  let extraClassDefinition = [{
    ::mlir::FailureOr<::llvm::SmallVector<::mlir::NamedAttribute>>
    MergeOp::getRTLParameters() {
      ::mlir::MLIRContext *ctx = (*this)->getContext();
      ::mlir::Type ui32 = ::mlir::IntegerType::get(ctx, 32, ::mlir::IntegerType::Unsigned);
      return ::llvm::SmallVector<::mlir::NamedAttribute>{
        {::mlir::StringAttr::get(ctx, "SIZE"),
         ::mlir::IntegerAttr::get(ui32, (unsigned)(*this)->getNumOperands())},
        {::mlir::StringAttr::get(ctx, "BITWIDTH"),
         ::mlir::TypeAttr::get(getResult().getType())}
      };
    }
  }];
}

def MuxOp : Handshake_Op<"mux", [
  Pure,
  VariadicHasElement<"dataOperands">,
  AllDataTypesMatchWithVariadic<"dataOperands", ["result"]>,
  AllExtraSignalsMatchWithVariadic<"dataOperands", ["result", "selectOperand"]>,
  // Interface declarations
  DeclareOpInterfaceMethods<MergeLikeOpInterface, ["getDataResult"]>,
  DeclareOpInterfaceMethods<ControlInterface, ["isControl"]>,
  // The IOs of a MuxOp have custom names,
  // defined here in the Tablegen
  // as part of the MuxOp declaration
  NamedIOInterface
]> {
  let summary = "mux operation";
  let description = [{
    The mux operation represents a(deterministic) merge operation.
    Operands: select, data0, data1, data2, ...

    The 'select' operand is received from ControlMerge of the same
    block and it represents the index of the data operand that the mux
    should propagate to its single output.  The number of data inputs
    corresponds to the number of predecessor blocks.

    The mux operation is intended solely for control+dataflow selection.
    For purely dataflow selection, use the 'select' operation instead.

    Example:

    ```mlir
    %res = mux %select [%data0, %data1, %data2] :
      !handshake.channel<i32>, !handshake.channel<i32>
    ```
  }];
  let arguments = (ins ChannelType:$selectOperand,
                       Variadic<HandshakeType>:$dataOperands);
  let results = (outs HandshakeType:$result);

  let extraClassDeclaration = [{
    //===------------------------------------------------------------------===//
    // NamedIOInterface Methods
    //===------------------------------------------------------------------===//

    /// Operand 0 is named "index"
    /// Operands 1 to N are named "ins_0" to "ins_<N-1>", indexed even when
    /// there is one: the data inputs are an array in the unit's RTL
    std::string getOperandName(unsigned idx) {
      validateOperandIdx(idx);
      return idx == 0 ? "index" : "ins_" + std::to_string(idx - 1);
    }

    /// Result 0 is named "outs"
    /// simpleResultName handles validation
    std::string getResultName(unsigned idx) {
      return simpleResultName(idx);
    }
  }];



  let hasCustomAssemblyFormat = 1;
  let hasVerifier = 1;

  let extraClassDefinition = [{
    ::mlir::FailureOr<::llvm::SmallVector<::mlir::NamedAttribute>>
    MuxOp::getRTLParameters() {
      ::mlir::MLIRContext *ctx = (*this)->getContext();
      ::mlir::Type ui32 = ::mlir::IntegerType::get(ctx, 32, ::mlir::IntegerType::Unsigned);
      return ::llvm::SmallVector<::mlir::NamedAttribute>{
        {::mlir::StringAttr::get(ctx, "SIZE"),
         ::mlir::IntegerAttr::get(ui32, (unsigned)getDataOperands().size())},
        {::mlir::StringAttr::get(ctx, "DATA_BITWIDTH"),
         ::mlir::TypeAttr::get(getResult().getType())},
        {::mlir::StringAttr::get(ctx, "INDEX_BITWIDTH"),
         ::mlir::TypeAttr::get(getSelectOperand().getType())}
      };
    }
  }];
}

def ControlMergeOp : Handshake_Op<"control_merge", [
  Pure, HasClock,
  VariadicHasElement<"dataOperands">,
  AllDataTypesMatchWithVariadic<"dataOperands", ["result"]>,
  AllExtraSignalsMatchWithVariadic<"dataOperands", ["result", "index"]>,
  // Interface declarations
  DeclareOpInterfaceMethods<BufferLikeOpInterface, []>,
  DeclareOpInterfaceMethods<EagerForkLikeOpInterface, []>,
  DeclareOpInterfaceMethods<MergeLikeOpInterface, ["getDataResult"]>,
  // The IOs of a CMergeOP have custom names,
  // defined here in the Tablegen
  // as part of the CMergeOP declaration
  NamedIOInterface
]> {
  let summary = "control merge operation";
  let description = [{
    The control_merge operation represents a
    (nondeterministic) control merge.  Any input is propagated to the
    first output and the index of the propagated input is sent to the
    second output.  The number of inputs corresponds to the number of
    predecessor blocks.

    Example:
    ```
    %res, %idx = control_merge %a, %b, %c :
      !handshake.channel<i32>, !handshake.channel<i32>
    ```
  }];

  let arguments = (ins Variadic<HandshakeType>:$dataOperands);
  let results = (outs HandshakeType:$result, ChannelType:$index);

  let builders = [OpBuilder<
    (ins "ValueRange":$operands), [{
      assert(!operands.empty() && "cmerge needs at least one operand");
      $_state.addOperands(operands);

      // Optimize the size of the index result based on the number of operands
      auto dataType = ::dynamatic::handshake::getOptimizedIndexValType(
          $_builder, operands.size());
      auto idxType = ::dynamatic::handshake::ChannelType::get(dataType);
      $_state.addTypes({operands[0].getType(), idxType});
  }]>];

  let extraClassDeclaration = [{
    //===------------------------------------------------------------------===//
    // NamedIOInterface Methods
    //===------------------------------------------------------------------===//

    /// Operands 0 to N are named "ins_0" to "ins_<N>", indexed even when
    /// there is one: the inputs are an array in the unit's RTL
    std::string getOperandName(unsigned idx) {
      validateOperandIdx(idx);
      return "ins_" + std::to_string(idx);
    }

    /// Result 0 is named outs
    /// Result 1 is named index
    std::string getResultName(unsigned idx) {
      validateResultIdx(idx);
      return idx == 0 ? "outs" : "index";
    }
  }];

  let hasCustomAssemblyFormat = 1;
  let hasVerifier = 1;

  let extraClassDefinition = [{
    ::mlir::FailureOr<::llvm::SmallVector<::mlir::NamedAttribute>>
    ControlMergeOp::getRTLParameters() {
      ::mlir::MLIRContext *ctx = (*this)->getContext();
      ::mlir::Type ui32 = ::mlir::IntegerType::get(ctx, 32, ::mlir::IntegerType::Unsigned);
      return ::llvm::SmallVector<::mlir::NamedAttribute>{
        {::mlir::StringAttr::get(ctx, "SIZE"),
         ::mlir::IntegerAttr::get(ui32, (unsigned)getDataOperands().size())},
        {::mlir::StringAttr::get(ctx, "DATA_BITWIDTH"),
         ::mlir::TypeAttr::get(getResult().getType())},
        {::mlir::StringAttr::get(ctx, "INDEX_BITWIDTH"),
         ::mlir::TypeAttr::get(getIndex().getType())}
      };
    }
  }];
}

def BranchOp : Handshake_Op<"br", [
  Pure,
  SameOperandsAndResultType,
  SimpleNamedIO
]> {
  let summary = "branch operation";
  let description = [{
    The branch operation represents an unconditional
    branch.  The single data input is propagated to the single
    successor.  The input must be triggered by some predecessor to
    avoid continous triggering of a successor block.

    Example:

    ```mlir
    %1 = br %0 : !handshake.channel<i32>
    ```
  }];
  let arguments = (ins HandshakeType:$operand);
  let results = (outs HandshakeType:$result);

  let assemblyFormat = [{
    $operand attr-dict `:` custom<HandshakeType>(type($result))
  }];

  let extraClassDefinition = [{
    ::mlir::FailureOr<::llvm::SmallVector<::mlir::NamedAttribute>>
    BranchOp::getRTLParameters() {
      ::mlir::MLIRContext *ctx = (*this)->getContext();
      return ::llvm::SmallVector<::mlir::NamedAttribute>{
        {::mlir::StringAttr::get(ctx, "BITWIDTH"),
         ::mlir::TypeAttr::get(getOperand().getType())}
      };
    }
  }];
}

def ConditionalBranchOp : Handshake_Op<"cond_br", [
  JoinLikeOpInterface,
  AllTypesMatch<["dataOperand", "trueResult", "falseResult"]>,
  AllExtraSignalsMatch<["conditionOperand", "dataOperand", "trueResult", "falseResult"]>,
  IsIntSizedChannel<1, "conditionOperand">,
  DeclareOpInterfaceMethods<InferTypeOpInterface, ["inferReturnTypes"]>,
  DeclareOpInterfaceMethods<ControlInterface, ["isControl"]>,
  // The IOs of a ConditionalBranch have custom names,
  // defined here in the Tablegen
  // as part of the ConditionalBranch declaration
  NamedIOInterface
]> {
  let summary = "conditional branch operation";
  let description = [{
    The cbranch operation represents a conditional
    branch.  The data input is propagated to one of the two outputs
    based on the condition input.

    Example:

    ```mlir
    %true, %false = cond_br %cond, %data : !handshake.channel<i1>,
      !handshake.channel<i32>
    ```
  }];

  let arguments = (ins ChannelType:$conditionOperand,
                       HandshakeType:$dataOperand);
  let results = (outs HandshakeType:$trueResult,
                      HandshakeType:$falseResult);

  let assemblyFormat = [{
    $conditionOperand `,` $dataOperand attr-dict
      `:` type($conditionOperand) `,` custom<HandshakeType>(type($dataOperand))
  }];

  let extraClassDeclaration = [{
    //===------------------------------------------------------------------===//
    // NamedIOInterface Methods
    //===------------------------------------------------------------------===//

    // These are the indices into the dests list.
    enum { trueIndex = 0, falseIndex = 1 };

    /// Operand 0 is named condition
    /// Operand 1 is named data
    std::string getOperandName(unsigned idx) {
      validateOperandIdx(idx);
      return idx == 0 ? "condition" : "data";
    }

    /// Operand 0 is named trueOut
    /// Operand 1 is named falseOut
    std::string getResultName(unsigned idx) {
      validateResultIdx(idx);
      return idx == trueIndex ? "trueOut" : "falseOut";
    }
  }];

  let extraClassDefinition = [{
    ::mlir::FailureOr<::llvm::SmallVector<::mlir::NamedAttribute>>
    ConditionalBranchOp::getRTLParameters() {
      ::mlir::MLIRContext *ctx = (*this)->getContext();
      return ::llvm::SmallVector<::mlir::NamedAttribute>{
        {::mlir::StringAttr::get(ctx, "BITWIDTH"),
         ::mlir::TypeAttr::get(getDataOperand().getType())}
      };
    }
  }];
}

def SinkOp : Handshake_Op<"sink", [
  SimpleNamedIO
]> {
  let summary = "sink operation";
  let description = [{
    The sink operation discards any data that arrives at its
    input. The sink has no successors and it can continuously consume data.

    Example:

    ```mlir
    sink %data : !handshake.channel<i32>
    ```
  }];

  let arguments = (ins HandshakeType:$operand);
  let assemblyFormat = [{
    $operand attr-dict `:` custom<HandshakeType>(type($operand))
  }];

  let extraClassDefinition = [{
    ::mlir::FailureOr<::llvm::SmallVector<::mlir::NamedAttribute>>
    SinkOp::getRTLParameters() {
      ::mlir::MLIRContext *ctx = (*this)->getContext();
      return ::llvm::SmallVector<::mlir::NamedAttribute>{
        {::mlir::StringAttr::get(ctx, "BITWIDTH"),
         ::mlir::TypeAttr::get(getOperand().getType())}
      };
    }
  }];
}

def DeadBufferOp : Handshake_Op<"formal.dead_buffer", [
  DeclareOpInterfaceMethods<BufferLikeOpInterface, []>,
  SimpleNamedIO
 ]> {
  let summary = "buffer operation without successor";
  let description = [{
    The dead buffer operation stores a single incoming token
    in its slot, and then stops accepting tokens. It is not
    supposed to be used anywhere other than formal verification.

    Example:

    ```mlir
    formal.dead_buffer %data : !handshake.channel<i32>
    ```
  }];

  let arguments = (ins HandshakeType:$operand);
  let assemblyFormat = [{
    $operand attr-dict `:` custom<HandshakeType>(type($operand))
  }];

  let extraClassDefinition = [{
    ::mlir::FailureOr<::llvm::SmallVector<::mlir::NamedAttribute>>
    DeadBufferOp::getRTLParameters() {
      ::mlir::MLIRContext *ctx = (*this)->getContext();
      return ::llvm::SmallVector<::mlir::NamedAttribute>{
        {::mlir::StringAttr::get(ctx, "BITWIDTH"),
         ::mlir::TypeAttr::get(getOperand().getType())}
      };
    }
  }];
}

def SourceOp : Handshake_Op<"source", [
  Pure,
  SimpleNamedIO
]> {
  let summary = "source operation";
  let description = [{
    The source operation represents a continuous control-only-token source. The
    source continously sets a 'valid' signal which the successor can consume at
    any point in time.

    Example:

    ```mlir
    %ctrl = source
    ```
  }];

  let results = (outs ControlType:$result);

  let builders = [
    // Unless otherwise specified, output type doesn't have any extra signals.
    OpBuilder<(ins), [{
      $_state.addTypes(ControlType::get($_builder.getContext(), /*extraSignals=*/{}));
    }]>
  ];

  let assemblyFormat = "attr-dict `:` type($result)";

  let extraClassDefinition = [{
    ::mlir::FailureOr<::llvm::SmallVector<::mlir::NamedAttribute>>
    SourceOp::getRTLParameters() {
      return ::llvm::SmallVector<::mlir::NamedAttribute>{
      };
    }
  }];
}

def JoinOp : Handshake_Op<"join", [
  SameOperandsAndResultType,
  DeclareOpInterfaceMethods<ControlInterface, ["isControl"]>,
  ArrayInputsNamedIO
]> {
  let summary = "join operation";
  let description = [{
    A control-only synchronizer.  Produces a valid output when all
    inputs become available.

    Example:

    ```mlir
    %0 = join %a, %b, %c : !handshake.control
    ```
  }];

  let arguments = (ins Variadic<ControlType>:$data);
  let results = (outs ControlType:$result);
  let assemblyFormat = "$data attr-dict `:` type($result)";

  let extraClassDefinition = [{
    ::mlir::FailureOr<::llvm::SmallVector<::mlir::NamedAttribute>>
    JoinOp::getRTLParameters() {
      ::mlir::MLIRContext *ctx = (*this)->getContext();
      ::mlir::Type ui32 = ::mlir::IntegerType::get(ctx, 32, ::mlir::IntegerType::Unsigned);
      return ::llvm::SmallVector<::mlir::NamedAttribute>{
        {::mlir::StringAttr::get(ctx, "SIZE"),
         ::mlir::IntegerAttr::get(ui32, (unsigned)(*this)->getNumOperands())}
      };
    }
  }];
}

// TODO: Split the input into two parts and explicitly mark the forwarded input,
// once the backend supports variadic channels with zero or one item correctly.
def BlockerOp : Handshake_Op<"blocker", [
  SameOperandsAndResultType,
  ArrayInputsNamedIO
]> {
  let summary = "blocker operation";
  let description = [{
    A data synchronizer. Blocks handshakes until all inputs are valid,
    then forwards the first input.

    Example:

    ```mlir
    %0 = blocker %a, %b, %c : !handshake.channel<i32>
    ```
  }];

  let arguments = (ins Variadic<ChannelType>:$data);
  let results = (outs ChannelType:$result);
  let assemblyFormat = "$data attr-dict `:` type($result)";

  let extraClassDefinition = [{
    ::mlir::FailureOr<::llvm::SmallVector<::mlir::NamedAttribute>>
    BlockerOp::getRTLParameters() {
      ::mlir::MLIRContext *ctx = (*this)->getContext();
      ::mlir::Type ui32 = ::mlir::IntegerType::get(ctx, 32, ::mlir::IntegerType::Unsigned);
      return ::llvm::SmallVector<::mlir::NamedAttribute>{
        {::mlir::StringAttr::get(ctx, "SIZE"),
         ::mlir::IntegerAttr::get(ui32, (unsigned)(*this)->getNumOperands())},
        {::mlir::StringAttr::get(ctx, "BITWIDTH"),
         ::mlir::TypeAttr::get(getResult().getType())}
      };
    }
  }];
}

def NotIOp : Handshake_Op<"noti", [
  Pure,
  SameOperandsAndResultType,
  SimpleNamedIO,
  IsIntChannel<"operand">,
  IsIntChannel<"result">
]> {
  let summary = "Logical negation";
  let description = [{
    Bitwise logical negation.

    Example:

    ```mlir
    %neg = noti %value : !handshake.channel<i32>
    ```
  }];
  let arguments = (ins ChannelType:$operand);
  let results = (outs ChannelType:$result);
  let assemblyFormat = "$operand attr-dict `:` type($result)";

  let extraClassDefinition = [{
    ::mlir::FailureOr<::llvm::SmallVector<::mlir::NamedAttribute>>
    NotIOp::getRTLParameters() {
      ::mlir::MLIRContext *ctx = (*this)->getContext();
      return ::llvm::SmallVector<::mlir::NamedAttribute>{
        {::mlir::StringAttr::get(ctx, "BITWIDTH"),
         ::mlir::TypeAttr::get(getOperand().getType())}
      };
    }
  }];
}

def SplitOp : Handshake_Op<"split", [
  Pure,
  HasClock,
  NamedIOInterface
]> {
  let summary = "an eager fork whose outputs are windows of its token's bits";
  let description = [{
    An eager fork whose output k carries bits [offsets[k], offsets[k] + w)
    of the token, w the width of output k, where a fork's every output
    carries the whole token. The windows may lie anywhere in the token and
    may overlap; a bit of the token that no window holds goes nowhere.

    Each output is a channel of its own: it is valid while the token is and
    it has not taken it yet, and the token is taken once every output has
    (Dynamatic's eager fork, one register an output). The data of an output
    are wires to the token's, so they are stable while the token's are, and
    an output's valid falls only after its transfer. With one output the op
    is the window alone: no register, valid and ready straight through.

    It reads the fields of a value that holds several side by side (an
    elastic round's state answer) without a copy of the whole value, a
    shift and a truncation a field.

    Example:

    ```mlir
    %lo, %hi = split %x {offsets = array<i64: 0, 32>} : <i64> to <i32>, <i32>
    ```
  }];

  let arguments = (ins ChannelType:$ins, DenseI64ArrayAttr:$offsets);
  let results = (outs Variadic<ChannelType>:$outs);
  let assemblyFormat = [{
    $ins attr-dict `:` custom<HandshakeType>(type($ins)) `to`
    custom<HandshakeTypes>(type($outs))
  }];
  let hasVerifier = 1;

  let extraClassDeclaration = [{
    /// The RTL's port names: `ins`; `outs<k>` (no `_` before an index: the
    /// exporter would read the port as an array, and the outputs' widths
    /// differ).
    std::string getOperandName(unsigned idx);
    std::string getResultName(unsigned idx);
  }];

  let extraClassDefinition = [{
    ::mlir::FailureOr<::llvm::SmallVector<::mlir::NamedAttribute>>
    SplitOp::getRTLParameters() {
      // The outputs' first bits and widths as Python lists, which the
      // generator reads as they are.
      ::mlir::MLIRContext *ctx = (*this)->getContext();
      ::mlir::Type ui32 = ::mlir::IntegerType::get(ctx, 32, ::mlir::IntegerType::Unsigned);
      std::string offsets = "[", widths = "[";
      for (auto [k, out] : ::llvm::enumerate(getOuts())) {
        offsets += (k ? "," : "") + std::to_string(getOffsets()[k]);
        widths += (k ? "," : "") +
                  std::to_string(::llvm::cast<ChannelType>(out.getType())
                                     .getDataBitWidth());
      }
      offsets += "]";
      widths += "]";
      return ::llvm::SmallVector<::mlir::NamedAttribute>{
        {::mlir::StringAttr::get(ctx, "SIZE"),
         ::mlir::IntegerAttr::get(ui32, (unsigned)getOuts().size())},
        {::mlir::StringAttr::get(ctx, "INPUT_WIDTH"),
         ::mlir::IntegerAttr::get(
             ui32, ::llvm::cast<ChannelType>(getIns().getType())
                       .getDataBitWidth())},
        {::mlir::StringAttr::get(ctx, "OFFSETS"),
         ::mlir::StringAttr::get(ctx, offsets)},
        {::mlir::StringAttr::get(ctx, "WIDTHS"),
         ::mlir::StringAttr::get(ctx, widths)}
      };
    }
  }];
}

def ConcatOp : Handshake_Op<"concat", [
  Pure,
  NamedIOInterface
]> {
  let summary = "a join whose token is its inputs' bits side by side";
  let description = [{
    A join of its inputs whose token is their data side by side, the first
    input in the low bits: the result's width is the sum of the inputs'.
    The result is valid when every input is, and an input is ready when the
    result is ready and every other input is valid (Dynamatic's join). The
    data are wires.

    It writes several fields of one value (an elastic round's `state_next`)
    without an extension, a shift and an OR a field.

    Example:

    ```mlir
    %x = concat %lo, %hi : <i32>, <i32> to <i64>
    ```
  }];

  let arguments = (ins Variadic<ChannelType>:$ins);
  let results = (outs ChannelType:$outs);
  let assemblyFormat = [{
    $ins attr-dict `:` custom<HandshakeTypes>(type($ins)) `to`
    custom<HandshakeType>(type($outs))
  }];
  let hasVerifier = 1;

  let builders = [OpBuilder<(ins "::mlir::ValueRange":$ins)>];

  let extraClassDeclaration = [{
    /// The RTL's port names: `ins<k>` (no `_` before an index, as a split's
    /// outputs), `outs`.
    std::string getOperandName(unsigned idx);
    std::string getResultName(unsigned idx);
  }];

  let extraClassDefinition = [{
    ::mlir::FailureOr<::llvm::SmallVector<::mlir::NamedAttribute>>
    ConcatOp::getRTLParameters() {
      ::mlir::MLIRContext *ctx = (*this)->getContext();
      ::mlir::Type ui32 = ::mlir::IntegerType::get(ctx, 32, ::mlir::IntegerType::Unsigned);
      std::string widths = "[";
      for (auto [k, in] : ::llvm::enumerate(getIns()))
        widths += (k ? "," : "") +
                  std::to_string(::llvm::cast<ChannelType>(in.getType())
                                     .getDataBitWidth());
      widths += "]";
      return ::llvm::SmallVector<::mlir::NamedAttribute>{
        {::mlir::StringAttr::get(ctx, "SIZE"),
         ::mlir::IntegerAttr::get(ui32, (unsigned)getIns().size())},
        {::mlir::StringAttr::get(ctx, "WIDTHS"),
         ::mlir::StringAttr::get(ctx, widths)}
      };
    }
  }];
}

//===----------------------------------------------------------------------===//
// Memory interfaces
//===----------------------------------------------------------------------===//

def MemoryControllerOp : Handshake_Op<"mem_controller", [
  AttrSizedOperandSegments,
  AttrSizedResultSegments,
  // The memory controller does not accept ControlTypes with extra signals.
  // Handling extra signals is the responsibility of MemPortOps (Load/Store).
  // See the issue #214.
  IsSimpleHandshake<"memStart">,
  IsSimpleHandshake<"ctrlEnd">,
  IsSimpleHandshake<"memEnd">,
  IsSimpleHandshakeVariadic<"ctrl">,
  IsSimpleHandshakeVariadic<"ldAddr">,
  IsSimpleHandshakeVariadic<"stAddr">,
  IsSimpleHandshakeVariadic<"stData">,
  IsSimpleHandshakeVariadic<"ldData">,
  DeclareOpInterfaceMethods<MemoryOpInterface>,
  // The IOs of a MemoryControllerOp have custom names,
  // As they are complex, they are declared here,
  // but defined in HandshakeOps.cpp
  NamedIOInterface
]> {
  let summary = "memory controller (dynamatic)";
  let description = [{
    Each `MemoryControllerOp` represents an interface to an externally defined
    unidimensional memory (i.e., it interfaces a memref input to a Handshake
    function). It receives load (address) and store (address and data)
    accesses, grouped by basic block, and returns a data value for each load as
    well as a control signal indicating completion to the enclosing function's
    end operation. Each basic block that stores to the memory feeds a control
    signal indicating the number of stores it makes. Optionally, the memory
    controller forwards the accesses of an LSQ to the memory.

    The ports are grouped by kind (`ctrl`, `ldAddr`, `stAddr`, `stData`, and
    the `ldData` results), and the `groups` attribute describes the basic
    blocks: their control port (if they store) and their accesses in program
    order. The n-th load over all groups is the n-th operand of `ldAddr` (and
    the n-th result of `ldData`), the n-th store the n-th operand of `stAddr`
    and `stData`. For example:

    ```mlir
    %ldData, %memEnd = mem_controller[%mem : memref<4xi32>] start(%memStart)
        groups(bb0: [load(%la0)], bb1 %c0: [store(%sa0, %sd0)]) end(%ctrlEnd)
        : <i2>, <i32>
    ```
  }];

  let arguments = (ins AnyMemRef:$memRef, ControlType:$memStart,
                       Variadic<ChannelType>:$ctrl,
                       Variadic<ChannelType>:$ldAddr,
                       Variadic<ChannelType>:$stAddr,
                       Variadic<ChannelType>:$stData,
                       Optional<ChannelType>:$lsqLdAddr,
                       Optional<ChannelType>:$lsqStAddr,
                       Optional<ChannelType>:$lsqStData,
                       ControlType:$ctrlEnd,
                       MemGroupArrayAttr:$groups);
  let results = (outs Variadic<ChannelType>:$ldData,
                      Optional<ChannelType>:$lsqLdData,
                      ControlType:$memEnd);

  // Derives the result types from the memref and the groups. The ports to an
  // LSQ are null if there is no LSQ.
  let builders = [OpBuilder<(ins "Value":$memRef, "Value":$memStart,
                                 "ValueRange":$ctrl, "ValueRange":$ldAddr,
                                 "ValueRange":$stAddr, "ValueRange":$stData,
                                 "Value":$lsqLdAddr, "Value":$lsqStAddr,
                                 "Value":$lsqStData, "Value":$ctrlEnd,
                                 "ArrayAttr":$groups)>];

  let hasVerifier = 1;

  let assemblyFormat = [{
    `[` $memRef `:` type($memRef) `]` `start` `(` $memStart `)`
    `groups` `(` custom<MemGroups>($ctrl, $ldAddr, $stAddr, $stData, $groups) `)`
    (`lsq` `(` $lsqLdAddr^ `,` $lsqStAddr `,` $lsqStData `)`)?
    `end` `(` $ctrlEnd `)` attr-dict `:`
    custom<MemTypes>(ref($groups), ref($lsqLdAddr), type($ctrl), type($ldAddr),
                     type($stAddr), type($stData), type($ldData),
                     type($lsqLdAddr), type($lsqStAddr), type($lsqStData),
                     type($lsqLdData))
    custom<SimpleControl>(type($memStart)) custom<SimpleControl>(type($ctrlEnd))
    custom<SimpleControl>(type($memEnd))
  }];

  let extraClassDeclaration = [{
    /// Returns the list of basic block IDs the MC is connected to.
    mlir::SmallVector<unsigned> getMCBlocks() {
      mlir::SmallVector<unsigned> blocks;
      for (auto group : getGroups().getAsRange<MemGroupAttr>())
        blocks.push_back(*group.getBlock());
      return blocks;
    }

    /// Returns a convenient data-structure to go over the controls and memory
    /// accesses that are connected to the memory controller.
    dynamatic::MCPorts getPorts();


    //===------------------------------------------------------------------===//
    // NamedIOInterface Methods
    //===------------------------------------------------------------------===//

    std::string getOperandName(unsigned idx);
    std::string getResultName(unsigned idx);

    size_t getNumLoadPorts();
    std::optional<LoadPort> getLoadPort(size_t index);
    MemoryControllerSlotNamer getLoadPortSlotNamer(size_t index);
  }];

  let extraClassDefinition = [{
    ::mlir::FailureOr<::llvm::SmallVector<::mlir::NamedAttribute>>
    MemoryControllerOp::getRTLParameters() {
      return ::llvm::SmallVector<::mlir::NamedAttribute>{
      };
    }
  }];
}

def LSQOp : Handshake_Op<"lsq", [
  AttrSizedOperandSegments,
  AttrSizedResultSegments,
  IsSimpleHandshakeVariadic<"ctrl">,
  IsSimpleHandshakeVariadic<"ldAddr">,
  IsSimpleHandshakeVariadic<"stAddr">,
  IsSimpleHandshakeVariadic<"stData">,
  IsSimpleHandshakeVariadic<"ldData">,
  DeclareOpInterfaceMethods<MemoryOpInterface>,
  // The IOs of a MemoryControllerOp have custom names,
  // As they are complex, they are declared here,
  // but defined in HandshakeOps.cpp
  NamedIOInterface
]> {
  let summary = "load-store queue  (dynamatic)";
  let description = [{
    Each `LSQOp` represents an interface to an externally defined unidimensional
    memory. In terms of circuit connectivity and semantics it is quite similar
    to the `MemoryControllerOp` operation (see the latter's documentation), with
    some important differences outlined below.
    - LSQs work on a group basis instead of on a block basis. Basic blocks can
      be considered groups but the opposite is not generally true (i.e., groups
      are more general than blocks). A group must satisfy a "linear dominance"
      constraint, meaning that all the memory accesses it contains must be
      clearly program-orderable, and stored in the group in that order.
      Additionally, two groups connected to the same LSQ cannot share the same
      control signal, which are determined by the program location of the first
      memory access of each group).
    - Control signals are not fed through a constant and are instead data-less
      signals simply indicating that a new group has started. Every group has
      one.

    In the absence of an MC on the same memory region, the LSQ talks directly to
    the external memory: it has its own memref, start, and end signals. In the
    presence of an MC on the same memory region, all load/store requests to the
    LSQ are forwarded to the MC (which talks to the external memory), through
    the `ldAddrToMC`, `stAddrToMC`, and `stDataToMC` results, and the loaded
    data comes back through the `ldDataFromMC` operand.

    The ports are grouped by kind (`ctrl`, `ldAddr`, `stAddr`, `stData`, and
    the `ldData` results), and the `groups` attribute describes the groups:
    their accesses in program order. The n-th load over all groups is the n-th
    operand of `ldAddr` (and the n-th result of `ldData`), the n-th store the
    n-th operand of `stAddr` and `stData`.

    The `loadQueueDepth` and `storeQueueDepth` attributes are the numbers of
    entries of the load and store queues. A queue must hold every access of a
    group plus one, and at least two entries (the LSQ generators reject smaller
    queues). For example:

    ```mlir
    %ldData, %memEnd = lsq[%mem : memref<4xi32>] start(%memStart)
        groups(%g0: [store(%sa0, %sd0), load(%la0)]) end(%ctrlEnd)
        {loadQueueDepth = 16 : ui32, storeQueueDepth = 16 : ui32}
        : <i2>, <i32>
    ```
  }];

  let arguments = (ins Optional<AnyMemRef>:$ownMemRef,
                       Optional<ControlType>:$ownMemStart,
                       Variadic<ControlType>:$ctrl,
                       Variadic<ChannelType>:$ldAddr,
                       Variadic<ChannelType>:$stAddr,
                       Variadic<ChannelType>:$stData,
                       Optional<ChannelType>:$ldDataFromMC,
                       Optional<ControlType>:$ownCtrlEnd,
                       MemGroupArrayAttr:$groups,
                       UI32Attr:$loadQueueDepth,
                       UI32Attr:$storeQueueDepth,
                       OptionalAttr<BanbaConfig_ArchConfigAttr>:$banbaArchConfig);
  let results = (outs Variadic<ChannelType>:$ldData,
                      Optional<ChannelType>:$ldAddrToMC,
                      Optional<ChannelType>:$stAddrToMC,
                      Optional<ChannelType>:$stDataToMC,
                      Optional<ControlType>:$ownMemEnd);

  // The first builder creates an LSQ that talks to the memory, the second one
  // an LSQ that forwards its accesses to an MC. Both derive the result types
  // from the memref and the groups, and default the queue depths to 16.
  let builders = [
    OpBuilder<(ins "Value":$memref, "Value":$memStart, "ValueRange":$ctrl,
                   "ValueRange":$ldAddr, "ValueRange":$stAddr,
                   "ValueRange":$stData, "Value":$ctrlEnd,
                   "ArrayAttr":$groups,
                   CArg<"unsigned", "16">:$loadQueueDepth,
                   CArg<"unsigned", "16">:$storeQueueDepth)>,
    OpBuilder<(ins "::dynamatic::handshake::MemoryControllerOp":$mcOp,
                   "ValueRange":$ctrl, "ValueRange":$ldAddr,
                   "ValueRange":$stAddr, "ValueRange":$stData,
                   "ArrayAttr":$groups,
                   CArg<"unsigned", "16">:$loadQueueDepth,
                   CArg<"unsigned", "16">:$storeQueueDepth)>,
  ];
  let hasVerifier = 1;

  let assemblyFormat = [{
    `[` custom<LSQMemory>($ownMemRef, type($ownMemRef)) `]`
    (`start` `(` $ownMemStart^ `)`)?
    `groups` `(` custom<MemGroups>($ctrl, $ldAddr, $stAddr, $stData, $groups) `)`
    (`mc` `(` $ldDataFromMC^ `)`)?
    (`end` `(` $ownCtrlEnd^ `)`)? attr-dict `:`
    custom<LSQTypes>(ref($groups), ref($ownMemRef), type($ctrl), type($ldAddr),
                     type($stAddr), type($stData), type($ldData),
                     type($ownMemStart), type($ldDataFromMC), type($ownCtrlEnd),
                     type($ldAddrToMC), type($stAddrToMC), type($stDataToMC),
                     type($ownMemEnd))
  }];

  let extraClassDeclaration = [{
    /// Returns the list of sizes (numbers of accesses) of all LSQ groups.
    mlir::SmallVector<unsigned> getLSQGroupSizes() {
      mlir::SmallVector<unsigned> sizes;
      for (auto group : getGroups().getAsRange<MemGroupAttr>())
        sizes.push_back(group.getAccesses().size());
      return sizes;
    }

    /// Returns the number of accesses of the given kind in each group.
    mlir::SmallVector<unsigned>
    getNumAccessesPerGroup(::dynamatic::handshake::MemAccessKind kind);

    /// Returns, for each group, the port indices of its accesses of the given
    /// kind (their indices among all accesses of that kind), in program order.
    mlir::SmallVector<mlir::SmallVector<unsigned>>
    getPortIndicesPerGroup(::dynamatic::handshake::MemAccessKind kind);

    /// Returns, for each group, the position of its first access of the given
    /// kind in the group, or none if the group has no access of that kind.
    mlir::SmallVector<std::optional<unsigned>>
    getFirstAccessPositions(::dynamatic::handshake::MemAccessKind kind);

    /// Returns, for each group, the number of stores of the group that precede
    /// each of its loads, in program order.
    mlir::SmallVector<mlir::SmallVector<unsigned>> getNumStoresBeforeLoads();

    /// Returns the smallest load queue depth the LSQ generators accept: the
    /// maximum number of loads in a group plus one, and at least two.
    unsigned getMinLoadQueueDepth();

    /// Returns the smallest store queue depth the LSQ generators accept: the
    /// maximum number of stores in a group plus one, and at least two.
    unsigned getMinStoreQueueDepth();

    /// Build the Banba kernel attribute from the LSQ op
    /// The name of the RTL unit for this LSQ is provided by HandshakeToHW
    banba_config::KernelConfigAttr
    buildBanbaKernelConfig(StringRef rtlUnitName);

    /// Returns a convenient data-structure to go over the controls and memory
    /// accesses that are connected to the LSQ.
    dynamatic::LSQPorts getPorts(); 

    /// Determines whether the LSQ is connected to an MC.
    bool isConnectedToMC() { return !getOwnMemRef(); }

    /// Returns the MC connected to the LSQ, if it exists.
    handshake::MemoryControllerOp getConnectedMC();

    /// Returns the slots of the queue of the load port that `loadOp` is
    /// connected to in the SMV model of the LSQ, from the address input to the
    /// data output.
    std::vector<BufferSlotFullNamer>
    getLoadPortSlotNamers(handshake::LoadOp loadOp);

    /// Identifies the subset of the control operation's results that are part
    /// of the control path to the LSQ interface. The control operations'
    /// results that are not of type `handshake::ControlType` are ignored and
    /// will never be part of the returned vector. Typically, one would call
    /// this function on a (lazy-)fork directly providing a group allocation
    /// signal to the LSQ to inquire about other fork results that would trigger
    /// other group allocations. As such the method assumed that the IR is
    /// materialized when called. The returned values are guaranteed to be in
    /// the same order as the control operation's results.
    SmallVector<Value> getControlPaths(Operation *ctrlOp);

    //===------------------------------------------------------------------===//
    // NamedIOInterface Methods
    //===------------------------------------------------------------------===//

    std::string getOperandName(unsigned idx);
    std::string getResultName(unsigned idx);
  }];

  let extraClassDefinition = [{
    ::mlir::FailureOr<::llvm::SmallVector<::mlir::NamedAttribute>>
    LSQOp::getRTLParameters() {
      return ::llvm::SmallVector<::mlir::NamedAttribute>{
      };
    }
  }];
}

//===----------------------------------------------------------------------===//
// Memory ports
//===----------------------------------------------------------------------===//

class Handshake_MemPortOp<
    string mnemonic, list<Trait> customTraits, list<OpBuilder> customBuilders> :
  Handshake_Op<mnemonic, customTraits # [
    MemPortOpInterface,
    AllDataTypesMatch<["address", "addressResult"]>,
    AllDataTypesMatch<["data", "dataResult"]>,
    IsIntChannel<"address">,
    IsIntChannel<"addressResult">
  ]
> {
  let arguments = (ins ChannelType:$address, ChannelType:$data);
  let results = (outs ChannelType:$addressResult, ChannelType:$dataResult);

  let builders = customBuilders # [
    // Unless otherwise specified, addressResult/dataResult type is the same as
    // address/data type.
    OpBuilder<(ins "::mlir::Value":$address, "::mlir::Value":$data), [{
      $_state.addOperands({address, data});
      // Specify {addressResult type, dataResult type}
      $_state.addTypes({address.getType(), data.getType()});
    }]>,
  ];

  let assemblyFormat = [{
    `[` $address `]` $data attr-dict `:` type($address)`,` type($data) `,`
    type($addressResult) `,` type($dataResult)
  }];
}

def LoadOp : Handshake_MemPortOp<"load", [
  AllExtraSignalsMatch<["address", "dataResult"]>,
  // In LoadOp, addressResult and data are connected to a memory controller.
  IsSimpleHandshake<"addressResult">,
  IsSimpleHandshake<"data">,
  // The IOs of a LoadOp have custom names,
  // defined here in the Tablegen
  // as part of the LoadOp declaration
  NamedIOInterface,
  DeclareOpInterfaceMethods<BufferLikeOpInterface, []>
], [
  // TODO: Please add comments on why this builder is necessary
  OpBuilder<(ins "MemRefType":$memrefType, "Value":$address), [{
    // Address (data operand needs to be added later)
    // TODO: Please describe to us when and where the data operand is added
    $_state.addOperands(address);

    // Data and address results
    $_state.types.push_back(address.getType());
    $_state.types.push_back(::dynamatic::handshake::ChannelType::get(
      memrefType.getElementType()));
  }]>
]> {
  let summary = "load port for memory interface";
  let description = [{
    Represents a load memory port which sends load requests to a memory
    interface. It receives an address from a dataflow predecessor and a data
    value from the memory interface that eventually holds the loaded data. It
    returns an address that is sent to the memory interface as well as a data
    value that is sent to its dataflow successor.

    The order of operands is
    1. address (from predecessor)
    2. data value (from memory interface)

    The order of results is
    1. address (to memory interface).
    2. data value (to successor)

    This operation contains a slot for the incoming address, and also a
    slot for the data value. These slots are identified by the literals
    `ADDR_SLOT_LIT` and `DATA_SLOT_LIT`. The slots can be accessed
    through the `BufferLikeOpInterface`

    Example:

    ```mlir
    %addrOut, %dataOut = load [%addrIn] %dataFromMem : <i32>, <i32>
    ```
  }];

  let extraClassDeclaration = [{
    static constexpr ::llvm::StringLiteral ADDR_SLOT_LIT = "addr";
    static constexpr ::llvm::StringLiteral DATA_SLOT_LIT = "data";

    //===------------------------------------------------------------------===//
    // NamedIOInterface Methods
    //===------------------------------------------------------------------===//

    /// Operand 0 is named addrIn
    /// Operand 1 is named dataFromMem
    std::string getOperandName(unsigned idx) {
      validateOperandIdx(idx);
      return (idx == 0) ? "addrIn" : "dataFromMem";
    }

    /// Result 0 is named addrOut
    /// Result 1 is named dataOut
    std::string getResultName(unsigned idx) {
      validateResultIdx(idx);
      return (idx == 0) ? "addrOut" : "dataOut";
    }
  }];

  let extraClassDefinition = [{
    ::mlir::FailureOr<::llvm::SmallVector<::mlir::NamedAttribute>>
    LoadOp::getRTLParameters() {
      ::mlir::MLIRContext *ctx = (*this)->getContext();
      return ::llvm::SmallVector<::mlir::NamedAttribute>{
        {::mlir::StringAttr::get(ctx, "DATA_BITWIDTH"),
         ::mlir::TypeAttr::get(getData().getType())},
        {::mlir::StringAttr::get(ctx, "ADDR_BITWIDTH"),
         ::mlir::TypeAttr::get(getAddress().getType())}
      };
    }
  }];
}

def StoreOp : Handshake_MemPortOp<"store", [
  AllExtraSignalsMatch<["address", "data"]>,
  // In StoreOp, addressResult and dataResult are connected to a memory controller.
  IsSimpleHandshake<"addressResult">,
  IsSimpleHandshake<"dataResult">,
  // The IOs of a StoreOp have custom names,
  // defined here in the Tablegen
  // as part of the StoreOp declaration
  NamedIOInterface
], []> {
  let summary = "store operation for memory controller (MC)";
  let description = [{
    Represents a store memory port which sends store requests to a memory
    interface. It receives an address and a data value to store in memory from
    its dataflow predecessors. It returns the value to store and an address,
    both of which are sent to the memory interface.

    The order of operands is
    1. address (from predecessor)
    2. data value (from predecessor)

    The order of results is
    1. address (to memory interface).
    2. data value (to memory interface)

    Example:

    ```mlir
    %addrOut, %dataToMem = store [%addrIn] %dataIn : <i32>, <i32>
    ```
  }];

  let extraClassDeclaration = [{
    //===------------------------------------------------------------------===//
    // NamedIOInterface Methods
    //===------------------------------------------------------------------===//

    /// Operand 0 is named addrIn
    /// Operand 1 is named dataIn
    std::string getOperandName(unsigned idx) {
      validateOperandIdx(idx);
      return (idx == 0) ? "addrIn" : "dataIn";
    }

    /// Result 0 is named addrOut
    /// Result 1 is named dataToMem
    std::string getResultName(unsigned idx) {
      validateResultIdx(idx);
      return (idx == 0) ? "addrOut" : "dataToMem";
    }
  }];

  let extraClassDefinition = [{
    ::mlir::FailureOr<::llvm::SmallVector<::mlir::NamedAttribute>>
    StoreOp::getRTLParameters() {
      ::mlir::MLIRContext *ctx = (*this)->getContext();
      return ::llvm::SmallVector<::mlir::NamedAttribute>{
        {::mlir::StringAttr::get(ctx, "DATA_BITWIDTH"),
         ::mlir::TypeAttr::get(getData().getType())},
        {::mlir::StringAttr::get(ctx, "ADDR_BITWIDTH"),
         ::mlir::TypeAttr::get(getAddress().getType())}
      };
    }
  }];
}

//===----------------------------------------------------------------------===//
// Memory hierarchy
//===----------------------------------------------------------------------===//

def RAMOp : Handshake_Op<"ram", [NamedIOInterface]>  {
  let arguments = (ins ElementsAttr:$initialValue);
  let results = (outs AnyStaticShapeMemRef:$result);

  let description = [{
    A placeholder operation for an RAM or ROM instantiated inside the handshake
    function. It holds the shape and the type of the stored elements and also
    has an "ElementsAttr" attribute that stores the initial (reset) content of
    the memory.

    This operation is converted from get_global ops or alloca ops in the
    built-in memref dialect (see "CfToHandshake" pass).

    Assumptions:
    - Currently, if the global op does not have an initial value, we initialize
      the RAM content with all zeros (and 0.0 if the elements are FPs).

    Limitations:
    - Currently this RAMOp always gets mapped into a RAM with 1 read port and 1
      write port. 

    TODO: 
    - Enum attribute to indicate the architecture of the memory op.
    - ROM support.
    - Multiple (at most 2) reads and writes within the same clock cycle.
    - Map ROM to BRAM or wide MUX.

    Example: MLIR format

    ```mlir
    %1 = handshake.ram() {handshake.name = "ram0", initialValue = ...} : () -> memref<100xi32>
    ```

    Example: Using handshake.RAMOp in the C++ API.
    ```c++
    // Building a new RAMOp
    handshake::RAMOp::create(builder, type, elementAttr);

    // Access its initialValue
    std::optional<ElementsAttr> initialValue = ramOp.getInitialValue();
    ```
  }];

  let extraClassDeclaration = [{
    //===------------------------------------------------------------------===//
    // NamedIOInterface Methods
    //===------------------------------------------------------------------===//

    std::string getOperandName(unsigned idx) {
      llvm_unreachable("RAMOp has no operands");
    }

    // As a memory interface representation, this output is an abstraction
    // we replace later, and so this string value is not currently used.
    std::string getResultName(unsigned idx) {
      validateResultIdx(idx);
      return "memref";
    }
  }];

  let extraClassDefinition = [{
    ::mlir::FailureOr<::llvm::SmallVector<::mlir::NamedAttribute>>
    RAMOp::getRTLParameters() {
      return ::llvm::SmallVector<::mlir::NamedAttribute>{
      };
    }
  }];
}

//===----------------------------------------------------------------------===//
// Terminator
//===----------------------------------------------------------------------===//

def EndOp : Handshake_Op<"end", [
  Terminator,
  SimpleNamedIO
]> {
  let summary = "function endpoint (dynamatic)";
  let description = [{
    Terminator of every Handshake function. Its operands represent the parent
    Handshake function's results and must thefore match their types.

    Example:

    ```mlir
    end %res1, %res2, %res3 : <i32>, <i64>, <>
    ```
  }];

  let arguments = (ins Variadic<HandshakeType>:$inputs);

  let assemblyFormat = [{
    attr-dict ($inputs^ `:` custom<HandshakeTypes>(type($inputs)))?
  }];

  let hasVerifier = 1;
  let extraClassDefinition = [{
    ::mlir::FailureOr<::llvm::SmallVector<::mlir::NamedAttribute>>
    EndOp::getRTLParameters() {
      return ::llvm::SmallVector<::mlir::NamedAttribute>{
      };
    }
  }];
}

//===----------------------------------------------------------------------===//
// Speculation
//===----------------------------------------------------------------------===//

def SpeculatorOp : Handshake_Op<"speculator", [
  // Expect a spec tag for dataIn, since Speculator is used in a loop.
  HasValidSpecTag<"dataIn">,
  HasValidSpecTag<"dataOut">,
  AllTypesMatch<["dataIn", "dataOut"]>,
  IsSimpleHandshake<"issueCtrl">,
  IsIntSizedChannel<2, "issueCtrl">,
  IsSimpleHandshake<"historyCtrl">,
  IsIntSizedChannel<2, "historyCtrl">,
  IsSimpleHandshake<"commitCtrl">,
  IsIntSizedChannel<1, "commitCtrl">,
  // The IOs of the SpeculatorOp have custom names
  // defined here in the Tablegen
  // as part of the SpeculatorOp declaration
  NamedIOInterface,
  DeclareOpInterfaceMethods<RetimingPathsOpInterface>
]> {
  let summary = "Central control unit of the speculative circuit.";
  let description = [{
    The speculator produces speculative tokens when real data has
    not yet arrived. The speculator is also responsible for deciding
    the correctness of its speculation.

    It exposes three control outputs.
    Two unconditionally go to the save-commits 
    $issueCtrl (which affects when tokens are issued by the save-commit)
    and $historyCtrl (which affects what the save-commit does with its
    internal token history)
    One to the commit units: $commitCtrl
    which conditionally connects to the commit units, routing through 
    the speculative region's branches to reach the correct commits).

    Example:

    ```mlir
    %dataOut, %issueCtrl, %historyCtrl, %commitCtrl
      = speculator[trigger] %dataIn : <[spec: i1]>, <i1, [spec: i1]>,
        <i1>, <i1>, <i1>
    ```
  }];

  let arguments = (ins ChannelType:$dataIn,
                       ControlType:$trigger,
                       UI32Attr:$fifoDepth);
  let results = (outs ChannelType:$dataOut,
                      ChannelType:$issueCtrl,
                      ChannelType:$historyCtrl,
                      ChannelType:$commitCtrl);

  let assemblyFormat = [{
    `[` $trigger `]` $dataIn attr-dict `:` type($trigger) `,` type($dataIn) `,`
    type($dataOut) `,` type($issueCtrl) `,` type($historyCtrl) `,`
    type($commitCtrl)
  }];

  // Infer the type of the control signals
  let builders = [OpBuilder<(ins "Type":$dataOutType, "Value":$dataIn, "Value":$trigger, "unsigned":$fifoDepth), [{
    $_state.addOperands({dataIn, trigger});
    $_state.addAttribute("fifoDepth", $_builder.getUI32IntegerAttr(fifoDepth));

    ChannelType issueResolveType = ChannelType::get($_builder.getIntegerType(2));
    ChannelType commitType = ChannelType::get($_builder.getIntegerType(1));

    $_state.addTypes({dataOutType, issueResolveType, issueResolveType, commitType});
  }]>];

  let extraClassDeclaration = [{
    //===------------------------------------------------------------------===//
    // NamedIOInterface Methods
    //===------------------------------------------------------------------===//

    /// Operand 0 is named ins
    /// Operand 1 is named trigger
    std::string getOperandName(unsigned idx) {
      validateOperandIdx(idx);
      return idx == 0 ? "ins" : "trigger";
    }

    /// Result 0 is named outs
    /// Result 1 is named ctrl_save
    /// Result 2 is named ctrl_commit
    /// Result 3 is named ctrl_sc_save
    /// Result 4 is named ctrl_sc_commit
    /// Result 5 is named ctrl_sc_branch
    std::string getResultName(unsigned idx) {
      validateResultIdx(idx);
      switch (idx) {
      case 0:
        return "outs";
      case 1:
        return "ctrl_issue";
      case 2:
        return "ctrl_history";
      default:
        return "ctrl_commit";
      }
    }
  }];

  let extraClassDefinition = [{
    ::mlir::FailureOr<::llvm::SmallVector<::mlir::NamedAttribute>>
    SpeculatorOp::getRTLParameters() {
      ::mlir::MLIRContext *ctx = (*this)->getContext();
      return ::llvm::SmallVector<::mlir::NamedAttribute>{
        {::mlir::StringAttr::get(ctx, "BITWIDTH"),
         ::mlir::TypeAttr::get(getDataOut().getType())},
        {::mlir::StringAttr::get(ctx, "FIFO_DEPTH"),
         ::mlir::IntegerAttr::get(::mlir::IntegerType::get(ctx, 32), getFifoDepth())}
      };
    }
  }];
}

def SpecSaveOp : Handshake_Op<"spec_save", [
  AllDataTypesMatch<["dataIn", "dataOut"]>,
  AllExtraSignalsMatchExcept<"spec", ["dataIn", "dataOut"]>,
  LacksSpecTag<"dataIn">,
  HasValidSpecTag<"dataOut">,
  IsSimpleHandshake<"ctrl">,
  IsIntSizedChannel<1, "ctrl">,
  // The IOs of a SpecSaveOp have custom names,
  // defined here in the Tablegen
  // as part of the SpecSaveOp declaration
  NamedIOInterface
]> {
  let summary = "Saves data tokens that interact in the speculative region.";
  let description = [{
    Save units are used to mark the beginning of the speculation region.
    Whenever a speculative token can interact with a non-speculative token,
    the non-speculative token needs to be saved. In case of correct speculation
    or no speculation, the saved token can be dropped.

    On the other hand, if the speculation was incorrect, the saved tokens
    need to be reinserted into the circuit to repeat the previously
    miscalculated computations.

    Example:

    ```mlir
    %dataOut = spec_save[%ctrl] %dataIn : !handshake.channel<i32>, !handshake.channel<i32, [spec: i1]>, !handshake.channel<i1>
    ```
  }];

  let arguments = (ins HandshakeType:$dataIn, ChannelType:$ctrl);
  let results = (outs HandshakeType:$dataOut);
  let assemblyFormat = [{
    `[` $ctrl `]` $dataIn attr-dict `:` type($dataIn) `,` type($dataOut) `,` type($ctrl)
  }];

  let extraClassDeclaration = [{
    //===------------------------------------------------------------------===//
    // NamedIOInterface Methods
    //===------------------------------------------------------------------===//

    /// Operand 0 is named ins
    /// Operand 1 is named ctrl
    std::string getOperandName(unsigned idx) {
      validateOperandIdx(idx);
      return idx == 0 ? "ins" : "ctrl";
    }

    /// Result 0 is named outs
    std::string getResultName(unsigned idx) {
      validateResultIdx(idx);
      return "outs";
    }
  }];

  let extraClassDefinition = [{
    ::mlir::FailureOr<::llvm::SmallVector<::mlir::NamedAttribute>>
    SpecSaveOp::getRTLParameters() {
      ::mlir::MLIRContext *ctx = (*this)->getContext();
      return ::llvm::SmallVector<::mlir::NamedAttribute>{
        {::mlir::StringAttr::get(ctx, "BITWIDTH"),
         ::mlir::TypeAttr::get(getResult().getType())}
      };
    }
  }];
}

def SpecCommitOp : Handshake_Op<"spec_commit", [
  AllDataTypesMatch<["dataIn", "dataOut"]>,
  AllExtraSignalsMatchExcept<"spec", ["dataIn", "dataOut"]>,
  HasValidSpecTag<"dataIn">,
  LacksSpecTag<"dataOut">,
  IsSimpleHandshake<"ctrl">,
  IsIntSizedChannel<1, "ctrl">,
  // The IOs of a SpecCommitOp have custom names,
  // defined here in the Tablegen
  // as part of the SpecCommitOp declaration
  NamedIOInterface
]> {
  let summary = "Stall speculative data tokens until they are resolved.";
  let description = [{
    Commit units are used to mark the end of the speculation region.
    Commit units are used to stall speculative tokens until they receive
    the decision from the speculator. In case the speculation is correct,
    the speculative tokens are converted into non-speculative tokens and
    passed on to the rest of the circuit.
    Otherwise, the speculative tokens are discarded.

    Any non-speculative token can pass through the commit units
    without any stall.

    Example:

    ```mlir
    %dataOut = spec_commit[%ctrl] %dataIn : !handshake.channel<i32, [spec: i1]>, !handshake.channel<i32>, !handshake.channel<i1>
    ```
  }];

  let arguments = (ins HandshakeType:$dataIn, ChannelType:$ctrl);
  let results = (outs HandshakeType:$dataOut);

  let assemblyFormat = [{
    `[` $ctrl `]` $dataIn attr-dict `:` type($dataIn) `,` type($dataOut) `,` type($ctrl)
  }];

  let extraClassDeclaration = [{
    //===------------------------------------------------------------------===//
    // NamedIOInterface Methods
    //===------------------------------------------------------------------===//

    /// Operand 0 is named ins
    /// Operand 1 is named ctrl
    std::string getOperandName(unsigned idx) {
      validateOperandIdx(idx);
      return idx == 0 ? "ins" : "ctrl";
    }

    /// Result 0 is named result
    std::string getResultName(unsigned idx) {
      validateResultIdx(idx);
      return "outs";
    }
  }];

  let extraClassDefinition = [{
    ::mlir::FailureOr<::llvm::SmallVector<::mlir::NamedAttribute>>
    SpecCommitOp::getRTLParameters() {
      ::mlir::MLIRContext *ctx = (*this)->getContext();
      return ::llvm::SmallVector<::mlir::NamedAttribute>{
        {::mlir::StringAttr::get(ctx, "BITWIDTH"),
         ::mlir::TypeAttr::get(getResult().getType())}
      };
    }
  }];
}

def SpecSaveCommitOp : Handshake_Op<"spec_save_commit", [
  HasValidSpecTag<"dataIn">,
  HasValidSpecTag<"dataOut">,
  AllTypesMatch<["dataIn", "dataOut"]>,
  IsSimpleHandshake<"issueCtrl">,
  IsIntSizedChannel<2, "issueCtrl">,
  IsSimpleHandshake<"historyCtrl">,
  IsIntSizedChannel<2, "historyCtrl">,
  // The IOs of a SpecSaveCommitOp have custom names,
  // defined here in the Tablegen
  // as part of the SpecCommitOp declaration
  NamedIOInterface,
  DeclareOpInterfaceMethods<RetimingPathsOpInterface>
]> {
  let summary = "Lets all tokens pass and saves a copy of them.";
  let description = [{
    Save-Commits are used when speculation occurs in a loop.
    To increase loop parallelism, the save-commit unit will let both
    speculative and non-speculative tokens pass as well as save
    a copy of them.

    Two control inputs broadcast from the speculator:
    $issueCtrl affects how tokens are issued
    $historyCtrl affects how the internalt token history is updated

    Example:

    ```mlir
    %dataOut = spec_save_commit[%issueCtrl, %historyCtrl] %dataIn : i11
    ```
  }];
  let arguments = (ins HandshakeType:$dataIn,
                       ChannelType:$issueCtrl,
                       ChannelType:$historyCtrl,
                       UI32Attr:$fifoDepth);
  let results = (outs HandshakeType:$dataOut);
  let assemblyFormat = [{
    `[` $issueCtrl `,` $historyCtrl `]` $dataIn attr-dict `:` type($dataIn) `,` type($issueCtrl) `,` type($historyCtrl)
  }];

  let extraClassDeclaration = [{
    //===------------------------------------------------------------------===//
    // NamedIOInterface Methods
    //===------------------------------------------------------------------===//

    /// Operand 0 is named ins
    /// Operand 1 is named ctrl_issue
    /// Operand 2 is named ctrl_history
    std::string getOperandName(unsigned idx) {
      validateOperandIdx(idx);
      switch (idx) {
      case 0: return "ins";
      case 1: return "ctrl_issue";
      default: return "ctrl_history";
      }
    }

    /// Result 0 is named outs
    std::string getResultName(unsigned idx) {
      validateResultIdx(idx);
      return "outs";
    }
  }];

  let extraClassDefinition = [{
    ::mlir::FailureOr<::llvm::SmallVector<::mlir::NamedAttribute>>
    SpecSaveCommitOp::getRTLParameters() {
      ::mlir::MLIRContext *ctx = (*this)->getContext();
      return ::llvm::SmallVector<::mlir::NamedAttribute>{
        {::mlir::StringAttr::get(ctx, "BITWIDTH"),
         ::mlir::TypeAttr::get(getResult().getType())},
        {::mlir::StringAttr::get(ctx, "FIFO_DEPTH"),
         ::mlir::IntegerAttr::get(::mlir::IntegerType::get(ctx, 32), getFifoDepth())}
      };
    }
  }];
}

def SpeculatingBranchOp : Handshake_Op<"speculating_branch", [
  AllDataTypesMatch<["dataOperand", "trueResult", "falseResult"]>,
  AllExtraSignalsMatchExcept<"spec", ["tagFromOperand", "dataOperand", "trueResult", "falseResult"]>,
  HasValidSpecTag<"tagFromOperand">,
  HasValidSpecTag<"dataOperand">,
  LacksSpecTag<"trueResult">,
  LacksSpecTag<"falseResult">,
  // The IOs of a SpeculatingBranchOp have custom names,
  // defined here in the Tablegen
  // as part of the SpeculatingBranchOp declaration
  NamedIOInterface
]> {
  let summary = "speculating branch operation";
  let description = [{
    The speculating branch operation represents a conditional
    branch that decides the condition based on if a token Value is
    speculative or not.

    The $tagFromOperand field is the condition. Depending on wether the data
    is speculative or not, $dataOperand will be send to $trueResult or
    $falseResult. The speculative tag is a fictious attribute.

    Example:
    ```mlir
    %trueResult, %falseResult = speculating_branch[%tagFromOperand]
      %dataOperand : !handshake.channel<i32, [spec: i1]>, !handshake.channel<i32, [spec: i1]>,
      !handshake.channel<i32>, !handshake.channel<i32>
    ```
  }];

  let arguments = (ins HandshakeType:$tagFromOperand, HandshakeType:$dataOperand);
  let results = (outs HandshakeType:$trueResult, HandshakeType:$falseResult);
  let assemblyFormat = [{
    `[` $tagFromOperand `]` $dataOperand attr-dict `:`
      type($tagFromOperand) `,` type($dataOperand) `,`
      type($trueResult) `,` type($falseResult)
  }];


  let extraClassDeclaration = [{
    //===------------------------------------------------------------------===//
    // NamedIOInterface Methods
    //===------------------------------------------------------------------===//

    /// Operand 0 is named spec_tag_data
    /// Operand 1 is named data
    std::string getOperandName(unsigned idx) {
      validateOperandIdx(idx);
      return idx == 0 ? "spec_tag_data" : "data";
    }

    /// Result 0 is named trueOut
    /// Result 1 is named falseOut
    std::string getResultName(unsigned idx) {
      validateResultIdx(idx);
      return idx == 0 ? "trueOut" : "falseOut";
    }
  }];

  let extraClassDefinition = [{
    ::mlir::FailureOr<::llvm::SmallVector<::mlir::NamedAttribute>>
    SpeculatingBranchOp::getRTLParameters() {
      ::mlir::MLIRContext *ctx = (*this)->getContext();
      return ::llvm::SmallVector<::mlir::NamedAttribute>{
        {::mlir::StringAttr::get(ctx, "DATA_BITWIDTH"),
         ::mlir::TypeAttr::get(getTrueResult().getType())},
        {::mlir::StringAttr::get(ctx, "SPEC_TAG_BITWIDTH"),
         ::mlir::TypeAttr::get(getTagFromOperand().getType())}
      };
    }
  }];
}

def NonSpecOp : Handshake_Op<"non_spec", [
  AllDataTypesMatch<["dataIn", "dataOut"]>,
  AllExtraSignalsMatchExcept<"spec", ["dataIn", "dataOut"]>,
  LacksSpecTag<"dataIn">,
  HasValidSpecTag<"dataOut">,
  // The IOs of a NonSpecOp have custom names,
  // defined here in the Tablegen
  // as part of the NonSpecOp declaration
  NamedIOInterface
]> {
  let summary = "Adds a non-speculative spec bit.";
  let description = [{
    The non-spec operation has an input channel without a spec bit and an output
    channel with a spec bit. Tokens on the output channel are marked as non-spec.
    It's typically used before a MuxOp or CMergeOp to satisfy their type
    requirements and to indicate the beginning of a speculative region.

    Example:

    ```mlir
    %dataOut = non_spec %dataIn : !handshake.channel<i32> to !handshake.channel<i32, [spec: i1]>
    ```
  }];

  let arguments = (ins HandshakeType:$dataIn);
  let results = (outs HandshakeType:$dataOut);
  let assemblyFormat = [{
    $dataIn attr-dict `:` type($dataIn) `to` type($dataOut)
  }];


  let extraClassDeclaration = [{
    //===------------------------------------------------------------------===//
    // NamedIOInterface Methods
    //===------------------------------------------------------------------===//

    /// Operand 0 is named dataIn
    std::string getOperandName(unsigned idx) {
      validateOperandIdx(idx);
      return "dataIn";
    }

    /// Result 0 is named dataOut
    std::string getResultName(unsigned idx) {
      validateResultIdx(idx);
      return "dataOut";
    }
  }];

  let extraClassDefinition = [{
    ::mlir::FailureOr<::llvm::SmallVector<::mlir::NamedAttribute>>
    NonSpecOp::getRTLParameters() {
      ::mlir::MLIRContext *ctx = (*this)->getContext();
      return ::llvm::SmallVector<::mlir::NamedAttribute>{
        {::mlir::StringAttr::get(ctx, "BITWIDTH"),
         ::mlir::TypeAttr::get(getOperand().getType())}
      };
    }
  }];
}

//===----------------------------------------------------------------------===//
// Resource sharing
//===----------------------------------------------------------------------===//

def SharingWrapperOp : Handshake_Op<"sharing_wrapper", [
  SameOperandsAndResultType,
  // The IOs of a SharingWrapperOp have custom names,
  // defined here in the Tablegen
  // as part of the SharingWrapperOp declaration
  NamedIOInterface
]> {

  let summary = "sharing wrapper operation";
  let description = [{
    The sharing_wrapper operation represents the selecting & distributing logic
    that manages access to a shared unit.

    The sharing wrapper interfaces with the shared unit and the rest of the
    circuit.

    Attributes:
    - $credits: an array of integers that indicates, each integer indicates the
      maximum number of in-flight accesses in the shared resource of one
      operation that share the unit.
    - $numSharedOperands: the number of operands of the shared unit.
    - $latency: the execution latency of the shared unit.

    The convention for the input operands:
    - the first "numSharedOperands * len(credits)" operands are the operands
      from the circuit
    - the last operand is the result computed by the shared unit

    The convention for the output results:
    - the first "len(credits)" results are results dispatched to the rest of the
      circuit
    - the last "numSharedOperands" result is the selected operands that will be
      delivered to the shared unit.

    Future improvement:
    - Add the number of operations that share the unit (now it is assumed to be
      the size of the DenseI64ArrayAttr credits).
    - More verbose separations between the operands/results that interface with
      the rest of the circuit or interface with the shared unit (i.e., add a
      custom interface printing for different operand/result types).
    }];

  let arguments = (ins Variadic<ChannelType> : $dataOperands,
    ChannelType : $sharedOpResult,
    DefaultValuedAttr<DenseI64ArrayAttr, "{}">:$credits,
    ConfinedAttr<I32Attr, [IntMinValue<2>]>:$numSharedOperations,
    ConfinedAttr<I32Attr, [IntMinValue<1>]>:$numSharedOperands,
    ConfinedAttr<I32Attr, [IntMinValue<1>]>:$latency);
  let results = (outs Variadic<ChannelType> : $dataOut);

  let extraClassDeclaration = [{
    //===------------------------------------------------------------------===//
    // NamedIOInterface Methods
    //===------------------------------------------------------------------===//

    /// The first set of operands are named op_<i>_in_<j>
    /// The last operand is named fromSharedUnitOut0
    std::string getOperandName(unsigned idx) {
      validateOperandIdx(idx);
      if (idx < getNumSharedOperands() * getNumSharedOperations()) {
        return "op" + std::to_string(idx / getNumSharedOperands()) + "in" +
              std::to_string(idx % getNumSharedOperands());
      }
      return "fromSharedUnitOut0";
    }

    /// The first set of results are named op_<i>_out_0
    /// The last set of results are named toSharedUnitIn_<j>
    std::string getResultName(unsigned idx) {
      validateResultIdx(idx);
      if (idx < getNumSharedOperations())
        return "op" + std::to_string(idx) + "out0";
      return "toSharedUnitIn" + std::to_string(idx - getNumSharedOperations());
    }
  }];

  let assemblyFormat = [{
    `[` $dataOperands `]` `,` `[` $sharedOpResult `]` attr-dict `:`
      functional-type(operands, results)
  }];

  let extraClassDefinition = [{
    ::mlir::FailureOr<::llvm::SmallVector<::mlir::NamedAttribute>>
    SharingWrapperOp::getRTLParameters() {
      ::mlir::MLIRContext *ctx = (*this)->getContext();
      ::mlir::Type ui32 = ::mlir::IntegerType::get(ctx, 32, ::mlir::IntegerType::Unsigned);
      return ::llvm::SmallVector<::mlir::NamedAttribute>{
        {::mlir::StringAttr::get(ctx, "BITWIDTH"),
         ::mlir::TypeAttr::get(getOperand(0).getType())},
        {::mlir::StringAttr::get(ctx, "LATENCY"),
        ::mlir::IntegerAttr::get(ui32, (unsigned)getLatency())},
        {::mlir::StringAttr::get(ctx, "NUM_SHARED_OPERANDS"),
        ::mlir::IntegerAttr::get(ui32, (unsigned)getNumSharedOperands())},
        {::mlir::StringAttr::get(ctx, "CREDITS"),
        ::mlir::DenseI64ArrayAttr::get(ctx, getCredits())}
      };
    }
  }];
}

//===----------------------------------------------------------------------===//
// Type manipulation
//===----------------------------------------------------------------------===//

def BundleOp : Handshake_Op<"bundle", [Pure, NamedIOInterface]> {
  let summary = [{
    Bundles individual signals into a `handshake::ChannelType` or
    `handshake::ControlType`.
  }];
  let description = [{
    Combines individual signals into a channel-like value, producing upstream
    signals as results and taking downstream signals as arguments. Note
    that combining individual signals into a `handshake::ChannelType` is a
    two-step process.
    1. First, bundle a `i1` value, which produces a `!handshake.control` and
       `i1` (representing the upstream ready signal) as results.
    2. Then, bundle the `!handshake.control` along with a value representing the
       data signal (of a compatible signal type e.g., `i32`), which produces
       a `!handshake.channel<i32>`.

    Example:

    ```mlir
    // Bundling into a channel with a downstream extra signal
    %channel = bundle %ctrl, %data, %extra : _ to <i32, [extra: i1]>

    // -----

    // Bundling into a channel with an upstream extra signal
    %channel, %extra = bundle %ctrl, %data : _ to <i32, [extra: i1 (U)]>

    // -----

    // Bundling into a control-only channel
    %ctrl, %ready = unbundle %valid : (i1) -> _ to <>
    ```
  }];

  let arguments = (ins Variadic<AnyType>:$signals);
  let results = (outs HandshakeType:$channelLike,
                      Variadic<SignalType>: $upstreams);

  let skipDefaultBuilders = 1;
  let builders = [
    // Builder for bundling ControlType
    OpBuilder<(ins "::mlir::Value":$valid), [{
      mlir::Type validReadyType = $_builder.getIntegerType(1);
      assert(valid.getType() == validReadyType && "incorrect valid signal");

      $_state.addOperands(valid);
      $_state.addTypes({
        ::dynamatic::handshake::ControlType::get($_builder.getContext()),
        validReadyType
      });
    }]>,
    // Builder for bundling ChannelType
    OpBuilder<(ins "::mlir::Value":$ctrl, "::mlir::Value":$data,
                   "::mlir::ValueRange":$downstreams,
                   "::dynamatic::handshake::ChannelType":$channelType)
    >
  ];

  let hasCustomAssemblyFormat = 1;
  let hasVerifier = 1;
  let extraClassDefinition = [{
    ::mlir::FailureOr<::llvm::SmallVector<::mlir::NamedAttribute>>
    BundleOp::getRTLParameters() {
      return ::llvm::SmallVector<::mlir::NamedAttribute>{
      };
    }
  }];

  let extraClassDeclaration = [{
    //===------------------------------------------------------------------===//
    // NamedIOInterface Methods
    //===------------------------------------------------------------------===//

    /// Ports are named individually rather than through SimpleNamedIO. That
    /// trait numbers them `ins_0`, `ins_1`, ... and the netlist printer reads
    /// the suffix as 2D vector packing, which only makes sense when every port
    /// has the same type. These deliberately do not -- a control sits next to a
    /// bare data signal -- so they take names the printer leaves alone.
    ///
    /// The form is decided by the first result: a channel means signals are
    /// being joined into one; a control means a valid is being turned into a
    /// control plus the ready that comes back.
    bool bundlesChannel() {
      return ::mlir::isa<ChannelType>(getResult(0).getType());
    }

    /// The mirror of UnbundleOp: downstream extras are consumed as operands,
    /// upstream ones handed back as results.
    ::llvm::SmallVector<::dynamatic::handshake::ExtraSignal>
    extraSignalsByDirection(bool downstream) {
      ::llvm::SmallVector<::dynamatic::handshake::ExtraSignal> picked;
      auto iface = ::mlir::cast<ExtraSignalsTypeInterface>(
          getChannelLike().getType());
      for (const auto &extra : iface.getExtraSignals())
        if (extra.downstream == downstream)
          picked.push_back(extra);
      return picked;
    }

    std::string getOperandName(unsigned idx) {
      assert(idx < getNumOperands() && "index too high");
      if (!bundlesChannel())
        return "valid";
      if (idx == 0)
        return "ctrl";
      if (idx == 1)
        return "data";
      auto downs = extraSignalsByDirection(/*downstream=*/true);
      unsigned pos = idx - 2;
      return pos < downs.size() ? downs[pos].name.str()
                                : ("ins_" + std::to_string(idx));
    }

    std::string getResultName(unsigned idx) {
      assert(idx < getNumResults() && "index too high");
      if (idx == 0)
        return bundlesChannel() ? "outs" : "ctrl";
      unsigned firstExtra = bundlesChannel() ? 1 : 2;
      if (!bundlesChannel() && idx == 1)
        return "ready";
      auto ups = extraSignalsByDirection(/*downstream=*/false);
      unsigned pos = idx - firstExtra;
      return pos < ups.size() ? ups[pos].name.str()
                              : ("outs_" + std::to_string(idx));
    }
  }];
}

def UnbundleOp : Handshake_Op<"unbundle", [
  Pure, NamedIOInterface,
  DeclareOpInterfaceMethods<InferTypeOpInterface, ["inferReturnTypes"]>
]> {
  let summary = [{
    Unbundles a `handshake::ChannelType` or `handshake::ControlType` into
    individual signals.
  }];
  let description = [{
    Splits a channel-like value into its individual signals, producing
    downstream signals as results and taking upstream signals as arguments. Note
    that getting the individual valid and ready signals from a
    `handshake::ChannelType` is a two-step process.
    1. First, unbundle the `!handshake.channel`, which produces a
       `!handshake.control` as result (i.e., the control is considered a
       "downstream bundle").
    2. Then, unbundle the `!handshake.control` along with an `i1` value
       representing the ready signal, which produces an `i1` result representing
       the valid signal.

    Example:

    ```mlir
    // Unbundling a channel with a downstream extra signal
    %ctrl, %data, %extra = unbundle %channel : <i32, [extra: i2]> to _

    // -----

    // Unbundling a channel with an upstream extra signal
    %ctrl, %data = unbundle %channel [%extra] : <i32, [extra: i2 (U)]> to _

    // -----

    // Unbundling a control-only channel
    %valid = unbundle %ctrl [%ready] : <> to _
    ```
  }];

  let arguments = (ins ChannelOrSimpleControl:$channelLike,
                       Variadic<SignalType>: $upstreams);
  let results = (outs Variadic<AnyType>:$signals);

  let builders = [
    OpBuilder<(ins "::mlir::Value":$channel), [{
      $_state.addOperands(channel);

      // Infer return types
      ::llvm::SmallVector<::mlir::Type, 2> inferredReturnTypes;
      if (::mlir::succeeded(UnbundleOp::inferReturnTypes($_builder.getContext(),
                    $_state.location, $_state.operands,
                    $_state.attributes.getDictionary($_state.getContext()),
                    $_state.getRawProperties(),
                    $_state.regions, inferredReturnTypes)))
        $_state.addTypes(inferredReturnTypes);
      else
        ::llvm::report_fatal_error("Failed to infer result type(s).");
    }]>
  ];

  let hasCustomAssemblyFormat = 1;
  let hasVerifier = 1;
  let extraClassDefinition = [{
    ::mlir::FailureOr<::llvm::SmallVector<::mlir::NamedAttribute>>
    UnbundleOp::getRTLParameters() {
      return ::llvm::SmallVector<::mlir::NamedAttribute>{
      };
    }
  }];

  let extraClassDeclaration = [{
    //===------------------------------------------------------------------===//
    // NamedIOInterface Methods
    //===------------------------------------------------------------------===//

    /// See BundleOp for why these are named by hand. The form is decided by the
    /// operand: a channel is being split into a control and its data; a control
    /// is being split into the valid it carries, given the ready to drive back.
    bool unbundlesChannel() {
      return ::mlir::isa<ChannelType>(getChannelLike().getType());
    }

    /// Extra signals split out individually, each keeping its own name, so a
    /// circuit can read one by name rather than unpacking a concatenation.
    /// Upstream extras are driven INTO the unbundle (they travel against the
    /// data), so they are operands; downstream ones come out as results.
    ::llvm::SmallVector<::dynamatic::handshake::ExtraSignal>
    extraSignalsByDirection(bool downstream) {
      ::llvm::SmallVector<::dynamatic::handshake::ExtraSignal> picked;
      auto iface = ::mlir::cast<ExtraSignalsTypeInterface>(
          getChannelLike().getType());
      for (const auto &extra : iface.getExtraSignals())
        if (extra.downstream == downstream)
          picked.push_back(extra);
      return picked;
    }

    std::string getOperandName(unsigned idx) {
      assert(idx < getNumOperands() && "index too high");
      if (idx == 0)
        return "ins";
      // A control being split takes the ready to drive back as operand 1.
      unsigned firstExtra = unbundlesChannel() ? 1 : 2;
      if (idx < firstExtra)
        return "ready";
      auto ups = extraSignalsByDirection(/*downstream=*/false);
      unsigned pos = idx - firstExtra;
      return pos < ups.size() ? ups[pos].name.str()
                              : ("ins_" + std::to_string(idx));
    }

    std::string getResultName(unsigned idx) {
      assert(idx < getNumResults() && "index too high");
      unsigned firstExtra = unbundlesChannel() ? 2 : 1;
      if (idx == 0)
        return unbundlesChannel() ? "ctrl" : "valid";
      if (idx == 1 && unbundlesChannel())
        return "data";
      auto downs = extraSignalsByDirection(/*downstream=*/true);
      unsigned pos = idx - firstExtra;
      return pos < downs.size() ? downs[pos].name.str()
                                : ("outs_" + std::to_string(idx));
    }
  }];
}

def ReadyRemoverOp : Handshake_Op<"ready_remover",[
  SameOperandsAndResultType,
  SimpleNamedIO
]> {
  let summary = [{
    Rigidifies a channel to simplify the handshake logic.
  }];
  let description = [{
    Rigidifies a channel by setting the output ready signal to 1 and input ready
    signal to a open. This allows the simplification of redundant handshake logic.
  }];

  let arguments = (ins HandshakeType:$channelIn);
  let results = (outs HandshakeType:$channelOut);

  let assemblyFormat = [{
    $channelIn attr-dict `:` custom<HandshakeType>(type($channelIn))
  }];

  let extraClassDefinition = [{
    ::mlir::FailureOr<::llvm::SmallVector<::mlir::NamedAttribute>>
    ReadyRemoverOp::getRTLParameters() {
      ::mlir::MLIRContext *ctx = (*this)->getContext();
      return ::llvm::SmallVector<::mlir::NamedAttribute>{
        {::mlir::StringAttr::get(ctx, "BITWIDTH"),
         ::mlir::TypeAttr::get(getOperand().getType())}
      };
    }
  }];
}

def ValidMergerOp : Handshake_Op<"valid_merger",[
  AllTypesMatch<["lhsIn", "lhsOut"]>,
  AllTypesMatch<["rhsIn", "rhsOut"]>,
  // The IOs of a ValidMergerOp have custom names,
  // defined here in the Tablegen
  // as part of the ValidMergerOp declaration
  NamedIOInterface
]> {
  let summary = [{
    Merges the valid signals of two channels.
  }];
  let description = [{
    Merges the valid signal of two channels by propagating only one input
    valid signal to both output valid signals. In this way the valid generation
    of the second input signal can be simplified.
  }];

  let arguments = (ins HandshakeType:$lhsIn, HandshakeType:$rhsIn);
  let results = (outs HandshakeType:$lhsOut, HandshakeType:$rhsOut);

  let assemblyFormat = [{
    $lhsIn `,` $rhsIn attr-dict `:` custom<HandshakeType>(type($lhsIn)) `,` custom<HandshakeType>(type($rhsIn))
  }];

  let extraClassDeclaration = [{
    //===------------------------------------------------------------------===//
    // NamedIOInterface Methods
    //===------------------------------------------------------------------===//

    /// Operand 0 is named lhs_ins
    /// Operand 1 is named rhs_ins
    std::string getOperandName(unsigned idx) {
      validateOperandIdx(idx);
      return (idx == 0) ? "lhs_ins" : "rhs_ins";
    }

    /// Result 0 is named lhs_outs
    /// Result 1 is named rhs_outs
    std::string getResultName(unsigned idx) {
      validateResultIdx(idx);
      return (idx == 0) ? "lhs_outs" : "rhs_outs";
    }
  }];

  let extraClassDefinition = [{
    ::mlir::FailureOr<::llvm::SmallVector<::mlir::NamedAttribute>>
    ValidMergerOp::getRTLParameters() {
      ::mlir::MLIRContext *ctx = (*this)->getContext();
      return ::llvm::SmallVector<::mlir::NamedAttribute>{
        {::mlir::StringAttr::get(ctx, "LEFT_BITWIDTH"),
         ::mlir::TypeAttr::get(getLhsIn().getType())},
        {::mlir::StringAttr::get(ctx, "RIGHT_BITWIDTH"),
         ::mlir::TypeAttr::get(getRhsIn().getType())}
      };
    }
  }];
}


#endif // DYNAMATIC_DIALECT_HANDSHAKE_HANDSHAKE_OPS_TD
