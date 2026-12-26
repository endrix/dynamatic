//===- HandshakeToHW.cpp - Convert Handshake to HW --------------*- C++ -*-===//
//
// Dynamatic is under the Apache License v2.0 with LLVM Exceptions.
// See https://llvm.org/LICENSE.txt for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
//===----------------------------------------------------------------------===//
//
// Converts Handshake constructs into equivalent HW constructs.
//
//===----------------------------------------------------------------------===//

#include "dynamatic/Analysis/ControlNetworkAnalysis.h"
#include "dynamatic/Analysis/NameAnalysis.h"
#include "dynamatic/Dialect/HW/HWOpInterfaces.h"
#include "dynamatic/Dialect/HW/HWOps.h"
#include "dynamatic/Dialect/HW/HWTypes.h"
#include "dynamatic/Dialect/HW/PortImplementation.h"
#include "dynamatic/Dialect/Handshake/HandshakeDialect.h"
#include "dynamatic/Dialect/Handshake/HandshakeInterfaces.h"
#include "dynamatic/Dialect/Handshake/HandshakeOps.h"
#include "dynamatic/Dialect/Handshake/HandshakeTypes.h"
#include "dynamatic/Dialect/Handshake/MemoryInterfaces.h"
#include "dynamatic/Support/Attribute.h"
#include "dynamatic/Support/Backedge.h"
#include "dynamatic/Support/CFG.h"
#include "dynamatic/Support/RTL/RTL.h"
#include "dynamatic/Support/Utils/Utils.h"
#include "dynamatic/Transforms/HandshakeMaterialize.h"
#include "mlir/Dialect/Arith/IR/Arith.h"
#include "mlir/Dialect/MemRef/IR/MemRef.h"
#include "mlir/IR/Attributes.h"
#include "mlir/IR/Builders.h"
#include "mlir/IR/BuiltinAttributes.h"
#include "mlir/IR/BuiltinOps.h"
#include "mlir/IR/BuiltinTypes.h"
#include "mlir/IR/Diagnostics.h"
#include "mlir/IR/MLIRContext.h"
#include "mlir/IR/PatternMatch.h"
#include "mlir/IR/Value.h"
#include "mlir/Support/LogicalResult.h"
#include "mlir/Transforms/DialectConversion.h"
#include "llvm/ADT/ArrayRef.h"
#include "llvm/ADT/STLExtras.h"
#include "llvm/ADT/SmallVector.h"
#include "llvm/ADT/StringExtras.h"
#include "llvm/ADT/StringMap.h"
#include "llvm/ADT/StringRef.h"
#include "llvm/ADT/StringSet.h"
#include "llvm/ADT/TypeSwitch.h"
#include "llvm/Support/ErrorHandling.h"
#include <algorithm>
#include <bitset>
#include <cctype>
#include <cstdint>
#include <deque>
#include <iterator>
#include <string>
#include <utility>

// [START Boilerplate code for the MLIR pass]
#include "dynamatic/Conversion/Passes.h" // IWYU pragma: keep
namespace dynamatic {
#define GEN_PASS_DEF_HANDSHAKETOHW
#include "dynamatic/Conversion/Passes.h.inc"
} // namespace dynamatic
// [END Boilerplate code for the MLIR pass]

using namespace mlir;
using namespace dynamatic;
using namespace dynamatic::handshake;

#define DEBUG_TYPE "handshake-to-hw"

/// Converts all ExtraSignal types to signless integer.
static SmallVector<ExtraSignal>
lowerExtraSignals(ArrayRef<ExtraSignal> extraSignals) {
  SmallVector<ExtraSignal> newExtraSignals;
  for (const ExtraSignal &extra : extraSignals) {
    unsigned extraWidth = extra.type.getIntOrFloatBitWidth();

    // Convert to integer with the same bit width
    Type newType = IntegerType::get(extra.type.getContext(), extraWidth);

    newExtraSignals.emplace_back(extra.name, newType, extra.downstream);
  }
  return newExtraSignals;
}

/// Makes all (nested) types signless IntegerType's of the same width as the
/// original type. At the HW/RTL level we treat everything as opaque bitvectors,
/// so we no longer want to differentiate types of the same width w.r.t. their
/// intended interpretation.
static Type lowerType(Type type) {
  return TypeSwitch<Type, Type>(type)
      .Case<handshake::ChannelType>([&](handshake::ChannelType channelType) {
        // Make sure the data type is signless IntegerType
        unsigned width = channelType.getDataBitWidth();
        Type dataType = IntegerType::get(type.getContext(), width);

        // Convert all ExtraSignals to signless integer
        SmallVector<ExtraSignal> extraSignals =
            lowerExtraSignals(channelType.getExtraSignals());
        return handshake::ChannelType::get(dataType, extraSignals);
      })
      .Case<FloatType, IntegerType>([](auto type) {
        unsigned width = type.getIntOrFloatBitWidth();
        return IntegerType::get(type.getContext(), width);
      })
      .Case<handshake::ControlType>([](handshake::ControlType type) {
        // Convert all ExtraSignals to signless integer
        SmallVector<ExtraSignal> extraSignals =
            lowerExtraSignals(type.getExtraSignals());
        return handshake::ControlType::get(type.getContext(), extraSignals);
      })
      .Default([](auto type) { return nullptr; });
}

namespace {

/// Helper class to build HW modules progressively by adding inputs/outputs
/// one at time.
class ModuleBuilder {
public:
  /// The MLIR context is used to create string attributes for port names
  /// and types for the clock and reset ports, should they be added.
  ModuleBuilder(MLIRContext *ctx) : ctx(ctx) {};

  /// Builds the module port information from the current list of inputs and
  /// outputs.
  hw::ModulePortInfo getPortInfo();

  /// Returns the current number of inputs.
  unsigned getNumInputs() { return inputs.size(); }

  /// Returns the current number of outputs.
  unsigned getNumOutputs() { return outputs.size(); }

  /// Adds an input port with the given name and type at the end of the
  /// existing list of input ports.
  void addInput(const Twine &name, Type type) {
    inputs.push_back(hw::ModulePort{StringAttr::get(ctx, name), type,
                                    hw::ModulePort::Direction::Input});
  }

  /// Adds an output port with the given name and type at the end of the
  /// existing list of output ports.
  void addOutput(const Twine &name, Type type) {
    outputs.push_back(hw::ModulePort{StringAttr::get(ctx, name), type,
                                     hw::ModulePort::Direction::Output});
  }

  /// Adds clock and reset ports at the end of the existing list of input
  /// ports.
  void addClkAndRst() {
    Type i1Type = IntegerType::get(ctx, 1);
    addInput(CLK_PORT, i1Type);
    addInput(RST_PORT, i1Type);
  }

  /// Returns the MLIR context used by the builder.
  MLIRContext *getContext() { return ctx; }

private:
  /// MLIR context for type/attribute creation.
  MLIRContext *ctx;
  /// List of module inputs.
  SmallVector<hw::ModulePort> inputs;
  /// List of module outputs.
  SmallVector<hw::ModulePort> outputs;
};

} // namespace

namespace {
/// Aggregates information to convert a Handshake memory interface into a
/// `hw::InstanceOp`. This must be created during conversion of the Handsahke
/// function containing the interface.
struct MemLoweringState {
  /// Memory region's name.
  std::string name;
  /// Data type.
  Type dataType = nullptr;
  /// Cache memory port information before modifying the interface, which can
  /// make them impossible to query.
  FuncMemoryPorts ports;

  /// Backedges to the containing module's `hw::OutputOp` operation, which
  /// must be set, in order, with the memory interface's results that connect
  /// to the top-level module IO.
  SmallVector<Backedge> backedges;

  /// Index of first module input corresponding to the interface's inputs.
  size_t inputIdx = 0;
  /// Number of inputs for the memory interface, starting at the `inputIdx`.
  size_t numInputs = 0;
  /// Index of first module output corresponding to the interface's ouputs.
  size_t outputIdx = 0;
  /// Number of outputs for the memory interface, starting at the `outputIdx`.
  size_t numOutputs = 0;

  /// Needed because we use the class as a value type in a map, which needs to
  /// be default-constructible.
  MemLoweringState() : ports(nullptr) {
    llvm_unreachable("object should never be default-constructed");
  }

  /// Constructs an instance of the object for the provided memory interface.
  MemLoweringState(handshake::MemoryOpInterface memOp, const Twine &name)
      : name(name.str()),
        dataType(lowerType(memOp.getMemRefType().getElementType())),
        ports(getMemoryPorts(memOp)) {
    assert(dataType && "unsupported memory element type");
  };

  /// Returns the module's input ports that connect to the memory interface.
  SmallVector<hw::ModulePort> getMemInputPorts(hw::HWModuleOp modOp);

  /// Returns the module's output ports that the memory interface connects to.
  SmallVector<hw::ModulePort> getMemOutputPorts(hw::HWModuleOp modOp);

  /// Determine whether the memory interface connects to top-level IO ports in
  /// the lowered hardware module.
  bool connectsToCircuit() const { return numInputs + numOutputs != 0; }

  /// Adds ports to the module for this memory interface.
  void connectWithCircuit(ModuleBuilder &modBuilder);
};

/// \brief: utility struct that holds useful information for converting memory
/// interfaces (i.e., mem_controller and lsqs) that are connected to an ramOp
/// (i.e., instantiated as interal BRAMs).
struct InternalMemLoweringState {
  /// The placeholder operation for memory instance
  handshake::RAMOp ramOp;
  handshake::MemoryOpInterface memInterface;
  FuncMemoryPorts ports;

  /// Needed because we use the class as a value type in a map, which needs to
  /// be default-constructible.
  InternalMemLoweringState()
      : ramOp(nullptr), memInterface(nullptr), ports(nullptr) {
    llvm_unreachable("object should never be default-constructed");
  }

  InternalMemLoweringState(handshake::RAMOp ramOp,
                           handshake::MemoryOpInterface memInterface)
      : ramOp(ramOp), memInterface(memInterface),
        ports(getMemoryPorts(memInterface)) {};
};

/// A memory that an instance in the module serves through the module's own
/// IO: the memref operand of a `handshake.instance` whose callee holds the
/// memory interface. The callee's memory ports are brought up one level, so
/// that a module which only hands a memory down still exposes it.
struct InstanceMemState {
  /// The instance operand that is the memref.
  unsigned operandIdx = 0;
  /// Index of the module input port that carries the memory's load data.
  size_t inputIdx = 0;
  /// Index of the first module output port that belongs to this memory, and
  /// how many there are: loadEn, loadAddr, storeEn, storeAddr and storeData,
  /// in that order.
  size_t outputIdx = 0;
  size_t numOutputs = 0;
  /// For each of those, the index of the callee's output it is driven by.
  SmallVector<unsigned> calleeOutputs;
  /// Backedges to the containing module's `hw::OutputOp`, resolved when the
  /// instance is converted.
  SmallVector<Backedge> backedges;
};

/// Summarizes information to convert a Handshake function into a
/// `hw::HWModuleOp`.
struct ModuleLoweringState {
  /// Maps each Handshake memory interface in the module with information on
  /// how to convert it into equivalent HW constructs.
  llvm::MapVector<handshake::MemoryOpInterface, MemLoweringState> memInterfaces;
  /// Number of distinct memories in the function's arguments.
  unsigned numMemories = 0;

  /// Memories served by instances, keyed by the `handshake.instance` that
  /// serves them, in the order their ports were added to the module.
  llvm::MapVector<Operation *, SmallVector<InstanceMemState>> instanceMemories;

  /// Memory interfaces connected to the internal BRAMs (represented using an
  /// ramOp).
  llvm::MapVector<handshake::MemoryOpInterface, InternalMemLoweringState>
      internalMemInterfaces;

  /// Default constructor required because we use the class as a map's value,
  /// which must be default constructible.
  ModuleLoweringState() = default;

  /// Constructs the lowering state from the Handshake function to lower.
  ModuleLoweringState(handshake::FuncOp funcOp) {
    numMemories = llvm::count_if(funcOp.getArgumentTypes(), [](Type ty) {
      return isa<mlir::MemRefType>(ty);
    });
  };

  /// Computes the total number of module outputs that are fed by memory
  /// interfaces within the module.
  size_t getNumMemOutputs() {
    size_t numOutputs = 0;
    for (auto &[memOp, info] : memInterfaces)
      numOutputs += info.numOutputs;
    return numOutputs;
  }
};

/// Shared state used during lowering. Captured in a struct to reduce the
/// number of arguments we have to pass around.
struct LoweringState {
  /// Top-level MLIR module.
  mlir::ModuleOp modOp;
  /// Reference to the pass's name analysis, to query unique names for each
  /// operation.
  NameAnalysis &namer;
  /// Allowa to create transient backedges for the `hw::OutputOp` of every
  /// create `hw::HWModuleOp`. We need backedges because, at the moment where
  /// a Handshake function is turned into a HW module, the operands to the
  /// `hw::OutputOp` terminator are not yet available but instead
  /// progressively appear as other oeprations inside the HW module are
  /// converted.
  BackedgeBuilder edgeBuilder;

  /// Maps each created `hw::HWModuleOp` during conversion to some lowering
  /// state required to convert the operations nested within it.
  DenseMap<hw::HWModuleOp, ModuleLoweringState> modState;

  /// Creates the lowering state. The builder is passed to a `BackedgeBuilder`
  /// used during the conversion to create transient operands.
  LoweringState(mlir::ModuleOp modOp, NameAnalysis &namer, OpBuilder &builder);
};
} // namespace

void MemLoweringState::connectWithCircuit(ModuleBuilder &modBuilder) {
  inputIdx = modBuilder.getNumInputs();
  outputIdx = modBuilder.getNumOutputs();

  MLIRContext *ctx = modBuilder.getContext();
  Type i1Type = IntegerType::get(ctx, 1);
  Type addrType = IntegerType::get(ctx, ports.addrWidth);

  // Load data input
  modBuilder.addInput(name + "_loadData", dataType);
  // Load enable output
  modBuilder.addOutput(name + "_loadEn", i1Type);
  // Load address output
  modBuilder.addOutput(name + "_loadAddr", addrType);
  // Store enable output
  modBuilder.addOutput(name + "_storeEn", i1Type);
  // Store address output
  modBuilder.addOutput(name + "_storeAddr", addrType);
  // Store data output
  modBuilder.addOutput(name + "_storeData", dataType);

  numInputs = modBuilder.getNumInputs() - inputIdx;
  numOutputs = modBuilder.getNumOutputs() - outputIdx;
}

SmallVector<hw::ModulePort>
MemLoweringState::getMemInputPorts(hw::HWModuleOp modOp) {
  if (numInputs == 0)
    return {};
  assert(inputIdx + numInputs <= modOp.getNumInputPorts() &&
         "input index too high");
  size_t idx = modOp.getPortIdForInputId(inputIdx);
  ArrayRef<hw::ModulePort> ports = modOp.getModuleType().getPorts();
  return SmallVector<hw::ModulePort>{ports.slice(idx, numInputs)};
}

SmallVector<hw::ModulePort>
MemLoweringState::getMemOutputPorts(hw::HWModuleOp modOp) {
  if (numOutputs == 0)
    return {};
  assert(outputIdx + numOutputs <= modOp.getNumOutputPorts() &&
         "output index too high");
  size_t idx = modOp.getPortIdForOutputId(outputIdx);
  ArrayRef<hw::ModulePort> ports = modOp.getModuleType().getPorts();
  return SmallVector<hw::ModulePort>{ports.slice(idx, numOutputs)};
}

LoweringState::LoweringState(mlir::ModuleOp modOp, NameAnalysis &namer,
                             OpBuilder &builder)
    : modOp(modOp), namer(namer), edgeBuilder(builder, modOp.getLoc()) {}

/// Attempts to find an external HW module in the MLIR module with the
/// provided name. Returns it if it exists, otherwise returns `nullptr`.
static hw::HWModuleExternOp findExternMod(mlir::ModuleOp modOp,
                                          StringRef name) {
  if (hw::HWModuleExternOp mod = modOp.lookupSymbol<hw::HWModuleExternOp>(name))
    return mod;
  return nullptr;
}

namespace {
/// Extracts the parameters specific to each type of operation to identify our
/// exact module instantiation needs for RTL emission.
class ModuleDiscriminator {
public:
  /// Identifies the parameters associated to the operation depending on its
  /// type, after which, if the operation is supported, the unique module name
  /// and operation parameters can be queried.
  ModuleDiscriminator(Operation *op);

  /// Same role as the construction which takes an opaque operation but
  /// specialized for memory interfaces, passed through their port information.
  ModuleDiscriminator(FuncMemoryPorts &ports);

  ModuleDiscriminator(handshake::RAMOp *op, FuncMemoryPorts &ports);

  /// Returns the unique external module name for the operation. Two operations
  /// with different parameter values will never receive the same name.
  std::string getDiscriminatedModName() {
    if (modName)
      return *modName;

    auto modOp = op->getParentOfType<mlir::ModuleOp>();
    StringRef opName = op->getName().getStringRef();

    // Try to find an external module with the same RTL name and parameters. If
    // we find one, then we can assign the same external module name to the
    // operation
    auto externalModules = modOp.getOps<hw::HWModuleExternOp>();
    auto extModOp = llvm::find_if(externalModules, [&](auto extModOp) {
      // 1. hw.name (e.g., handshake.fork) must match
      auto nameAttr =
          extModOp->template getAttrOfType<StringAttr>(RTL_NAME_ATTR_NAME);
      if (!nameAttr || nameAttr != opName)
        return false;

      // 2. hw.parameters (a dictionary containing DATA_TYPE, FIFO_DEPTH, etc.)
      // must match
      auto paramsAttr = extModOp->template getAttrOfType<DictionaryAttr>(
          RTL_PARAMETERS_ATTR_NAME);
      if (!paramsAttr)
        return false;

      if (paramsAttr.size() != parameters.size())
        return false;
      for (NamedAttribute param : parameters) {
        auto modParam = paramsAttr.getNamed(param.getName());
        if (!modParam || param.getValue() != modParam->getValue())
          return false;
      }

      // 3. The module's ports must match the operation's inputs and outputs
      // The module's port order is guaranteed to match the operation's inputs
      // and outputs (excluding clk and rst).
      // See ConvertToHWInstance<T>::matchAndRewrite or
      // ConvertMemInterface::matchAndRewrite.
      // Note: This equality check implies we can remove the DATA_TYPE parameter
      // from hw.parameters (checked above).
      unsigned int operandIdx = 0;
      unsigned int resultIdx = 0;
      auto modType = mlir::cast<hw::HWModuleExternOp>(extModOp).getModuleType();
      for (const hw::ModulePort &port : modType.getPorts()) {
        if (port.name == "clk" || port.name == "rst")
          continue;
        if (port.dir == hw::ModulePort::Direction::Input) {
          if (operandIdx >= op->getNumOperands()) {
            // The number of operands is different
            return false;
          }
          if (port.type != op->getOperand(operandIdx).getType()) {
            // The operand's type at operandIdx is different
            return false;
          }
          operandIdx++;
        } else if (port.dir == hw::ModulePort::Direction::Output) {
          if (resultIdx >= op->getNumResults()) {
            // The number of results is different
            return false;
          }
          if (port.type != op->getResult(resultIdx).getType()) {
            // The result's type at resultIdx is different
            return false;
          }
          resultIdx++;
        } else {
          // Inout ports are not used
          llvm_unreachable("Inout ports shouldn't be used");
          return false;
        }
      }

      return true;
    });
    if (extModOp != externalModules.end())
      return (*extModOp).getName().str();

    // Generate a unique name. The names taken are gathered in one walk of the
    // extern modules, rather than looking each candidate up in the module
    // (a linear walk a candidate: quadratic in a kind's extern modules, times
    // the module's size). The same name results: the first index free.
    std::string name = getOpName() + "_";
    llvm::StringSet<> taken;
    for (hw::HWModuleExternOp ext : externalModules)
      if (ext.getName().starts_with(name))
        taken.insert(ext.getName());
    for (size_t i = 0;; ++i) {
      std::string candidateName = name + std::to_string(i);
      if (!taken.contains(candidateName))
        return candidateName;
    }
    llvm_unreachable("cannot generate unique name");
    return name;
  }

  /// Sets attribute on the external module (corresponding to the operation the
  /// object was constructed with) to tell the backend how to instantiate the
  /// component.
  void setParameters(hw::HWModuleExternOp modOp);

  /// Whether the operations is currently unsupported. Check after construction
  /// and produce a failure if this returns true.
  bool opUnsupported() { return unsupported; }

  /// Returns the operation the discriminator was created from.
  Operation *getOperation() const { return op; }

private:
  /// The operation whose parameters are being identified.
  Operation *op;
  /// MLIR context to create attributes with.
  MLIRContext *ctx;
  /// The module name may be set explicitly for some operation types or
  /// derived/uniqued automatically based on the RTL parameters.
  std::optional<std::string> modName;
  /// The operation's parameters, as a list of named attributes.
  SmallVector<NamedAttribute> parameters;

  /// Whether the operation is unsupported (set during construction).
  bool unsupported = false;

  /// Adds a parameter.
  void addParam(const Twine &name, Attribute attr) {
    parameters.emplace_back(StringAttr::get(ctx, name), attr);
  }

  /// Adds a boolean-type parameter.
  void addBoolean(const Twine &name, bool value) {
    addParam(name, BoolAttr::get(ctx, value));
  };

  /// Adds a scalar-type parameter.
  void addUnsigned(const Twine &name, unsigned scalar) {
    Type intType = IntegerType::get(ctx, 32, IntegerType::Unsigned);
    addParam(name, IntegerAttr::get(intType, scalar));
  };

  /// Adds a dataflow-type parameter.
  void addType(const Twine &name, Type type) {
    assert((isa<handshake::ControlType>(type) ||
            isa<handshake::ChannelType>(type)) &&
           "incompatible type");
    addParam(name, TypeAttr::get(type));
  };

  /// Adds the value's type as a dataflow-type parameter.
  void addType(const Twine &name, Value val) { addType(name, val.getType()); };

  /// The width of a raw wire -- a plain integer, not a channel.
  static unsigned rawWidth(Value val) {
    return cast<IntegerType>(val.getType()).getWidth();
  }

  /// Adds a string parameter.
  void addString(const Twine &name, const Twine &txt) {
    addParam(name, StringAttr::get(ctx, txt));
  };

  std::string getOpName() const {
    std::string opName = op->getName().getStringRef().str();
    std::replace(opName.begin(), opName.end(), '.', '_');
    return opName;
  }

  /// Initializes private fields from the input operation.
  void init(Operation *op) {
    this->op = op;
    ctx = op->getContext();
    auto paramsAttr =
        op->getAttrOfType<DictionaryAttr>(RTL_PARAMETERS_ATTR_NAME);
    if (!paramsAttr)
      return;
    llvm::copy(paramsAttr.getValue(), std::back_inserter(parameters));
  }
};
} // namespace

ModuleDiscriminator::ModuleDiscriminator(Operation *op) {
  init(op);

  llvm::TypeSwitch<Operation *, void>(op)
      .Case<handshake::InstanceOp>(
          [&](handshake::InstanceOp instOp) { modName = instOp.getModule(); })
      .Case<handshake::ForkOp, handshake::LazyForkOp>([&](auto) {
        // Number of output channels and bitwidth
        addUnsigned("SIZE", op->getNumResults());
        addType("DATA_TYPE", op->getOperand(0));
        // An eager fork's form (`PHASE_FORM`, 1 unless the op's
        // hw.parameters say 0): from three outputs on the fork keeps its
        // state against a phase, so that a token's completion drives one
        // flip-flop; with 0 it keeps one register an output at every size
        // (data/vhdl/handshake/dataless/fork.vhd). The two are one unit at
        // their ports. The lazy fork has no state.
        if (!isa<handshake::ForkOp>(op))
          return;
        // `init` copied the op's own hw.parameters already; the value is
        // re-added in the unsigned encoding the RTL config verifies.
        unsigned phaseForm = 1;
        if (auto paramsAttr = op->getAttrOfType<mlir::DictionaryAttr>(
                RTL_PARAMETERS_ATTR_NAME))
          if (auto v = dyn_cast_or_null<mlir::IntegerAttr>(
                  paramsAttr.get("PHASE_FORM")))
            phaseForm = v.getValue().getZExtValue();
        llvm::erase_if(parameters, [](NamedAttribute a) {
          return a.getName() == "PHASE_FORM";
        });
        addUnsigned("PHASE_FORM", phaseForm);
      })
      .Case<handshake::MuxOp>([&](handshake::MuxOp muxOp) {
        // Number of input data channels, data bitwidth, and select bitwidth;
        // and whether the unit keeps the slot behind its select (`TEHB`, 1
        // unless the op's hw.parameters say 0: a consumer that cuts ready
        // itself, such as the queue an actor's output port pushes into,
        // needs no second slot).
        addUnsigned("SIZE", muxOp.getDataOperands().size());
        addType("DATA_TYPE", muxOp.getResult());
        addType("SELECT_TYPE", muxOp.getSelectOperand());
        // `init` copied the op's own hw.parameters already; the value is
        // re-added in the unsigned encoding the RTL config verifies.
        unsigned tehb = 1;
        if (auto paramsAttr = muxOp->getAttrOfType<mlir::DictionaryAttr>(
                RTL_PARAMETERS_ATTR_NAME))
          if (auto v =
                  dyn_cast_or_null<mlir::IntegerAttr>(paramsAttr.get("TEHB")))
            tehb = v.getValue().getZExtValue();
        llvm::erase_if(parameters,
                       [](NamedAttribute a) { return a.getName() == "TEHB"; });
        addUnsigned("TEHB", tehb);
      })
      .Case<handshake::ControlMergeOp>([&](handshake::ControlMergeOp cmergeOp) {
        // Number of input data channels, data bitwidth, and index
        // bitwidth
        addUnsigned("SIZE", cmergeOp.getDataOperands().size());
        addType("DATA_TYPE", cmergeOp.getResult());
        addType("INDEX_TYPE", cmergeOp.getIndex());
      })
      .Case<handshake::FirstOp>([&](auto) {
        // Number of input channels and bitwidth
        addUnsigned("SIZE", op->getNumOperands());
        addType("DATA_TYPE", op->getResult(0));
      })
      .Case<handshake::PriorityOp>([&](auto) {
        // Two inputs always, `hi` and `lo`: the bitwidth alone
        addType("DATA_TYPE", op->getResult(0));
      })
      .Case<handshake::RaceOp>([&](handshake::RaceOp race) {
        // The inputs of each kind, the bitwidth, and the decision's
        // structure, which the generators read (RaceOp::getCandidatesEncoding)
        addUnsigned("SIZE_TOKENS", race.getTokens().size());
        addUnsigned("SIZE_FLAGS", race.getFlags().size());
        addType("DATA_TYPE", race.getResult());
        addString("CANDIDATES", race.getCandidatesEncoding());
        // A race whose inputs reopen only after its answer was taken is
        // another circuit (no input's ready reads the output's); named only
        // where set, so that the plain race's module is unchanged
        if (race.getReopenAfterTaken())
          addUnsigned("REOPEN_AFTER_TAKEN", 1);
      })
      .Case<handshake::CommitOp>([&](handshake::CommitOp commit) {
        // A wire and its kill: the bitwidth, and, where the kill comes when
        // the token is first offered rather than when it passes (one
        // flip-flop more), that -- named only where set, so that the
        // transfer's commit keeps its module
        addType("DATA_TYPE", op->getOperand(0));
        if (commit.getKillAtValid())
          addUnsigned("KILL_AT_VALID", 1);
      })
      .Case<handshake::StandInOp>([&](handshake::StandInOp standIn) {
        // The number of kills it ORs, and the bitwidth
        addUnsigned("SIZE", standIn.getKills().size());
        addType("DATA_TYPE", standIn.getIns());
      })
      .Case<handshake::MergeOp>([&](handshake::MergeOp mergeOp) {
        // Number of input channels and bitwidth; and whether the unit keeps
        // the slot behind its arbiter (`TEHB`, 1 unless the op's
        // hw.parameters say 0: a consumer that cuts ready itself, such as an
        // actor's state ring, needs no second slot).
        addUnsigned("SIZE", mergeOp.getNumOperands());
        addType("DATA_TYPE", mergeOp.getResult());
        // `init` copied the op's own hw.parameters already; the value is
        // re-added in the unsigned encoding the RTL config verifies.
        unsigned tehb = 1;
        if (auto paramsAttr = mergeOp->getAttrOfType<mlir::DictionaryAttr>(
                RTL_PARAMETERS_ATTR_NAME))
          if (auto v =
                  dyn_cast_or_null<mlir::IntegerAttr>(paramsAttr.get("TEHB")))
            tehb = v.getValue().getZExtValue();
        llvm::erase_if(parameters,
                       [](NamedAttribute a) { return a.getName() == "TEHB"; });
        addUnsigned("TEHB", tehb);
      })
      .Case<handshake::JoinOp>([&](auto) {
        // Number of input channels
        addUnsigned("SIZE", op->getNumOperands());
      })
      .Case<handshake::BlockerOp>([&](auto) {
        // Number of input channels and bitwidth
        addUnsigned("SIZE", op->getNumOperands());
        addType("DATA_TYPE", op->getResult(0));
      })
      .Case<handshake::BranchOp, handshake::SinkOp, handshake::NDWireOp>(
          [&](auto) {
            // Bitwidth
            addType("DATA_TYPE", op->getOperand(0));
          })
      .Case<handshake::DeadBufferOp>([&](auto) {
        // Bitwidth
        addType("DATA_TYPE", op->getOperand(0));
      })
      .Case<handshake::BufferOp>([&](handshake::BufferOp bufferOp) {
        // Bitwidth
        addType("DATA_TYPE", bufferOp.getOperand());
        addUnsigned("NUM_SLOTS", bufferOp.getNumSlots());
        addUnsigned("DV_LATENCY", bufferOp.getLatencyDV());
        addString("BUFFER_TYPE", stringifyEnum(bufferOp.getBufferType()));
      })
      .Case<handshake::ConditionalBranchOp>(
          [&](handshake::ConditionalBranchOp cbrOp) {
            // Bitwidth
            addType("DATA_TYPE", cbrOp.getDataOperand());
          })
      .Case<handshake::SourceOp>([&](auto) {
        // No discrimianting parameters, just to avoid falling into the
        // default case for sources
      })
      .Case<handshake::MemPortOpInterface>(
          [&](handshake::MemPortOpInterface portOp) {
            // Data bitwidth and address bitwidth
            addType("DATA_TYPE", portOp.getDataInput());
            addType("ADDR_TYPE", portOp.getAddressInput());
          })
      .Case<handshake::SharingWrapperOp>(
          [&](handshake::SharingWrapperOp sharingWrapperOp) {
            addType("DATA_WIDTH", sharingWrapperOp.getDataOperands()[0]);

            // In a sharing wrapper, we have the credits as a list of unsigned
            // integers. This will be encoded as a space-separated string and
            // passed to the sharing wrapper generator.

            auto addSpaceSeparatedListOfInt =
                [&](StringRef name, ArrayRef<int64_t> array) -> void {
              std::string strAttr;
              for (unsigned i = 0; i < array.size(); i++) {
                if (i > 0)
                  strAttr += " ";
                strAttr += std::to_string(array[i]);
              }
              addString(name, strAttr);
            };

            addSpaceSeparatedListOfInt("CREDITS",
                                       sharingWrapperOp.getCredits());

            addUnsigned("NUM_SHARED_OPERANDS",
                        sharingWrapperOp.getNumSharedOperands());

            addUnsigned("LATENCY", sharingWrapperOp.getLatency());
          })
      .Case<handshake::ConstantOp>([&](handshake::ConstantOp cstOp) {
        // Bitwidth and binary-encoded constant value
        ChannelType cstType = cstOp.getResult().getType();
        unsigned bitwidth = cstType.getDataBitWidth();

        // Determine the constant value based on the constant's return type
        // and convert it to a binary string value
        TypedAttr valueAttr = cstOp.getValueAttr();
        std::string bitValue;
        if (auto intType = dyn_cast<IntegerType>(cstType.getDataType())) {
          // The VHDL literal this becomes is a bit string of the channel's
          // width, whatever that width is; there is no 64-bit anything on
          // its way there. A 65-bit constant is what the frontend's i64 * i64
          // -> i65 arithmetic produces once canonicalization folds the
          // extension of a constant into the constant itself.
          APInt value = cast<mlir::IntegerAttr>(valueAttr).getValue();
          value = intType.isUnsignedInteger() ? value.zextOrTrunc(bitwidth)
                                              : value.sextOrTrunc(bitwidth);
          bitValue = llvm::toString(value, /*Radix=*/2, /*Signed=*/false);
          bitValue.insert(0, bitwidth - bitValue.size(), '0');
        } else if (isa<FloatType>(cstType.getDataType())) {
          mlir::FloatAttr attr = cast<mlir::FloatAttr>(valueAttr);
          APInt floatInt = attr.getValue().bitcastToAPInt();

          // We only support specific bitwidths for floating point numbers
          bitValue = std::bitset<64>(floatInt.getZExtValue()).to_string();
          if (floatInt.getBitWidth() == 32) {
            bitValue = bitValue.substr(32);
          } else if (floatInt.getBitWidth() != 64) {
            cstOp.emitError() << "Constant has unsupported floating point "
                                 "bitwidth. Expected 32 or 64 but got "
                              << bitwidth << ".";
            unsupported = true;
            return;
          }
        } else {
          cstOp->emitError()
              << "Constant type must be integer or floating point.";
          unsupported = true;
          return;
        }

        addString("VALUE", bitValue);
        addUnsigned("DATA_WIDTH", bitwidth);
      })
      .Case<handshake::MulIOp>([&](handshake::MulIOp mulOp) {
        // Bitwidth, and which multiplier (`IMPL`): the one-cycle product
        // behind delay registers unless the op's hw.parameters name the
        // sequential one, `STEP` multiplier bits a cycle on one register
        // set (1 unless they say otherwise).
        addType("DATA_TYPE", op->getOperand(0));
        std::string impl = "pipelined";
        unsigned step = 1;
        if (auto paramsAttr = mulOp->getAttrOfType<mlir::DictionaryAttr>(
                RTL_PARAMETERS_ATTR_NAME)) {
          if (auto v = dyn_cast_or_null<mlir::StringAttr>(paramsAttr.get("IMPL")))
            impl = v.getValue().str();
          if (auto v = dyn_cast_or_null<mlir::IntegerAttr>(paramsAttr.get("STEP")))
            step = v.getValue().getZExtValue();
        }
        llvm::erase_if(parameters, [](NamedAttribute a) {
          return a.getName() == "IMPL" || a.getName() == "STEP";
        });
        addString("IMPL", impl);
        addUnsigned("STEP", step);
      })
      .Case<handshake::DivUIOp, handshake::DivSIOp, handshake::RemUIOp,
            handshake::RemSIOp>([&](auto divOp) {
        // Bitwidth, and which unit (`IMPL`): the pipelined Vitis IP unless
        // the op's hw.parameters name the sequential one, one division at a
        // time on one register set. The four integer division units are the
        // same iteration and take the same parameter.
        addType("DATA_TYPE", op->getOperand(0));
        std::string impl = "pipelined";
        if (auto paramsAttr =
                divOp->template getAttrOfType<mlir::DictionaryAttr>(
                    RTL_PARAMETERS_ATTR_NAME))
          if (auto v = dyn_cast_or_null<mlir::StringAttr>(paramsAttr.get("IMPL")))
            impl = v.getValue().str();
        llvm::erase_if(parameters,
                       [](NamedAttribute a) { return a.getName() == "IMPL"; });
        addString("IMPL", impl);
      })
      .Case<
          // clang-format off
          handshake::AddFOp,
          handshake::AddIOp,
          handshake::AndIOp,
          handshake::DivFOp,
          handshake::MaximumFOp,
          handshake::MinimumFOp,
          handshake::MulFOp,
          handshake::NegFOp,
          handshake::NotIOp,
          handshake::OrIOp,
          handshake::ShLIOp,
          handshake::ShRSIOp,
          handshake::ShRUIOp,
          handshake::SubFOp,
          handshake::SubIOp,
          handshake::XOrIOp,
          handshake::SIToFPOp,
          handshake::UIToFPOp,
          handshake::FPToSIOp,
          handshake::AbsFOp,
          handshake::AbsIOp,
          handshake::BitReverseOp,
          handshake::MaxSIOp,
          handshake::MaxUIOp,
          handshake::MinSIOp,
          handshake::MinUIOp
          // clang-format on
          >([&](auto) {
        // Bitwidth
        addType("DATA_TYPE", op->getOperand(0));
      })
      .Case<handshake::SelectOp>([&](handshake::SelectOp selectOp) {
        // Data bitwidth
        addType("DATA_TYPE", selectOp.getTrueValue());
        // Maximum number of tokens pending to be killed on one data input
        addUnsigned("ANTITOKEN_DEPTH",
                    selectOp.getAntitokenDepth().value_or(1));
      })
      .Case<handshake::CmpFOp>([&](handshake::CmpFOp cmpFOp) {
        // Predicate and bitwidth
        addString("PREDICATE", stringifyEnum(cmpFOp.getPredicate()));
        addType("DATA_TYPE", cmpFOp.getLhs());
      })
      .Case<handshake::CmpIOp>([&](handshake::CmpIOp cmpIOp) {
        // Predicate and bitwidth
        addString("PREDICATE", stringifyEnum(cmpIOp.getPredicate()));
        addType("DATA_TYPE", cmpIOp.getLhs());
      })
      .Case<handshake::ExtSIOp, handshake::ExtUIOp, handshake::TruncIOp,
            handshake::ExtFOp, handshake::TruncFOp>([&](auto) {
        // Input bitwidth and output bitwidth
        addType("INPUT_TYPE", op->getOperand(0));
        addType("OUTPUT_TYPE", op->getResult(0));
      })
      .Case<handshake::SpeculatorOp>([&](handshake::SpeculatorOp speculatorOp) {
        addUnsigned("FIFO_DEPTH", speculatorOp.getFifoDepth());
      })
      .Case<handshake::SpecSaveOp, handshake::SpecCommitOp,
            handshake::SpeculatingBranchOp, handshake::NonSpecOp>([&](auto) {
        // No parameters needed for these operations
      })
      .Case<handshake::SpecSaveCommitOp>(
          [&](handshake::SpecSaveCommitOp saveCommitOp) {
            addUnsigned("FIFO_DEPTH", saveCommitOp.getFifoDepth());
          })
      .Case<handshake::ReadyRemoverOp, handshake::ValidMergerOp>([&](auto) {
        // No parameters needed for these operations
      })
      .Case<handshake::RAMOp>([&](handshake::RAMOp ramOp) {
        MemRefType resType = ramOp.getResult().getType();
        addUnsigned("DATA_WIDTH", resType.getElementTypeBitWidth());
        addUnsigned("SIZE", resType.getNumElements());
      })
      .Case<handshake::QueueOp>([&](handshake::QueueOp queueOp) {
        addUnsigned("NUM_SLOTS", queueOp.getNumSlots());
        addType("DATA_TYPE", queueOp.getIns());
        // The data width on its own, for the generic entity: the type above
        // serializes with the extra signals the channel carries.
        addUnsigned("DATA_WIDTH", handshake::getHandshakeTypeBitWidth(
                                      queueOp.getIns().getType()));
        // Occupancy is optional -- a queue nobody queries is a FIFO -- so the
        // generator is told which signals to publish rather than assuming
        // both. Zero means absent; the two share a width because they count
        // over the same span.
        unsigned width = queueOp.getOccupancyWidth();
        addUnsigned("SIZE_WIDTH", queueOp.getSizeSignal() ? width : 0);
        addUnsigned("SPACE_WIDTH", queueOp.getSpaceSignal() ? width : 0);
        // The tokens the queue holds at reset, first out first, each as its
        // bits at the channel's data width (a float's IEEE bits), joined by
        // commas; "none" for a queue that starts empty (the RTL matcher
        // refuses an empty parameter). The verifier has made each one an
        // attribute of the data type exactly.
        std::string tokens;
        if (ArrayAttr initial = queueOp.getInitialTokensAttr()) {
          for (auto [idx, token] : llvm::enumerate(initial)) {
            APInt bits;
            if (auto intAttr = dyn_cast<IntegerAttr>(token))
              bits = intAttr.getValue();
            else
              bits = cast<FloatAttr>(token).getValue().bitcastToAPInt();
            std::string bitString =
                llvm::toString(bits, /*Radix=*/2, /*Signed=*/false);
            bitString.insert(0, bits.getBitWidth() - bitString.size(), '0');
            if (idx)
              tokens += ",";
            tokens += bitString;
          }
        }
        addString("INITIAL_TOKENS", tokens.empty() ? "none" : tokens);
      })
      .Case<handshake::ViewQueueOp>([&](handshake::ViewQueueOp queueOp) {
        // The op's own RTL parameters (ViewQueueOp::getRTLParameters): the
        // slots, the readers as the generator reads them, the tokens the
        // view shows and whether the ask is answered. The token's width
        // reaches the generator as BITWIDTH, read from the pushes' channel
        // at export.
        FailureOr<SmallVector<NamedAttribute>> params =
            queueOp.getRTLParameters();
        assert(succeeded(params) && "a view queue always has its parameters");
        for (NamedAttribute param : *params)
          addParam(param.getName().getValue(), param.getValue());
      })
      .Case<handshake::StateStoreOp>([&](handshake::StateStoreOp storeOp) {
        // The op's own RTL parameters (StateStoreOp::getRTLParameters): its
        // attributes as the generator reads them, and the width of each
        // `set` channel. Every port's width follows from them: a `next` is
        // the fsm field's, an answer its read port's fields', and the rest
        // are controls.
        FailureOr<SmallVector<NamedAttribute>> params =
            storeOp.getRTLParameters();
        assert(succeeded(params) && "a state store always has its parameters");
        for (NamedAttribute param : *params)
          addParam(param.getName().getValue(), param.getValue());
      })
      .Case<handshake::WatchedMergeOp>([&](handshake::WatchedMergeOp mergeOp) {
        // The op's own RTL parameters (WatchedMergeOp::getRTLParameters):
        // the inputs, and whether each `left` leaves through its slot. The
        // token's width reaches the generator as BITWIDTH, read from the
        // first input at export.
        FailureOr<SmallVector<NamedAttribute>> params =
            mergeOp.getRTLParameters();
        assert(succeeded(params) &&
               "a watched merge always has its parameters");
        for (NamedAttribute param : *params)
          addParam(param.getName().getValue(), param.getValue());
      })
      .Case<handshake::SplitOp, handshake::ConcatOp>([&](auto splitOrConcat) {
        // The op's own RTL parameters (getRTLParameters): a split's outputs,
        // its token's width and each output's window (OFFSETS, WIDTHS); a
        // concat's inputs and their widths (WIDTHS). Every port's width
        // follows from them.
        FailureOr<SmallVector<NamedAttribute>> params =
            splitOrConcat.getRTLParameters();
        assert(succeeded(params) && "a split or a concat has its parameters");
        for (NamedAttribute param : *params)
          addParam(param.getName().getValue(), param.getValue());
      })
      .Case<handshake::UnbundleOp, handshake::BundleOp>([&](auto op) {
        // Both ops come in two forms -- one that splits/joins a channel into a
        // control and a data signal, and one that splits/joins a control into
        // its valid and ready wires. They share an op name, so the form has to
        // reach the discriminator or the two would collide on one external
        // module with incompatible port lists.
        //
        // The port list itself is derived from the operand and result types by
        // ConvertToHWInstance, so all that is needed here is a name that
        // distinguishes them and the width the generator has to emit.
        Type channelLike = isa<handshake::UnbundleOp>(op.getOperation())
                               ? op->getOperand(0).getType()
                               : op->getResult(0).getType();
        // Extra signals get one port each, keeping their own name, so a
        // circuit can read one by name. That needs their DIRECTION, which the
        // shared EXTRA_SIGNALS serialization drops -- it carries only
        // name -> bitwidth -- so the two directions are serialized separately
        // here. Direction is what decides whether a signal is a port in or
        // out, so getting it from a lookup that does not record it is not an
        // option.
        auto extras = cast<handshake::ExtraSignalsTypeInterface>(channelLike)
                          .getExtraSignals();
        std::string downStr = "{", upStr = "{";
        bool firstDown = true, firstUp = true;
        for (const handshake::ExtraSignal &extra : extras) {
          std::string &into = extra.downstream ? downStr : upStr;
          bool &first = extra.downstream ? firstDown : firstUp;
          if (!first)
            into += ", ";
          first = false;
          into += "\"" + extra.name.str() +
                  "\": " + std::to_string(extra.getBitWidth());
        }
        addString("EXTRA_DOWN", downStr + "}");
        addString("EXTRA_UP", upStr + "}");
        // For the generic entities: the channel's type, on which the RTL
        // config constrains the extra signals, and the widths of the two a
        // generic entity has a port for, a queue's `size` downstream and its
        // `space` upstream (zero where the channel does not carry it).
        addType("DATA_TYPE", channelLike);
        unsigned sizeWidth = 0, spaceWidth = 0;
        for (const handshake::ExtraSignal &extra : extras) {
          if (extra.downstream && extra.name == handshake::QueueOp::kSizeName)
            sizeWidth = extra.getBitWidth();
          if (!extra.downstream && extra.name == handshake::QueueOp::kSpaceName)
            spaceWidth = extra.getBitWidth();
        }
        addUnsigned("SIZE_WIDTH", sizeWidth);
        addUnsigned("SPACE_WIDTH", spaceWidth);

        if (auto channelType = dyn_cast<handshake::ChannelType>(channelLike)) {
          addString("FORM", "channel");
          addUnsigned("DATA_WIDTH", channelType.getDataBitWidth());
        } else {
          addString("FORM", "control");
          addUnsigned("DATA_WIDTH", 0);
        }
      })
      .Case<handshake::InitOp>([&](handshake::InitOp initOp) {
        // The token the unit holds at reset: `INIT_VALUE`, an integer, when
        // the op says one (an actor's state variable starting at 4); else
        // the boolean `INIT_TOKEN`, 0 or 1, as before. The generator is given
        // the value's bits at the channel's width as a decimal string, a
        // negative value in two's complement: as for a constant's VALUE, no
        // 64-bit anything on the way, so a channel of any width starts at
        // any value it can hold. A value it cannot hold is refused, and so is
        // a value on a dataless init, which has nothing to hold it in.
        auto paramsAttr =
            initOp->getAttrOfType<mlir::DictionaryAttr>("hw.parameters");
        std::string initialValue = "0";
        if (paramsAttr) {
          if (auto valueAttr = dyn_cast_or_null<mlir::IntegerAttr>(
                  paramsAttr.get("INIT_VALUE"))) {
            auto channelType =
                dyn_cast<handshake::ChannelType>(initOp.getType());
            if (!channelType) {
              initOp.emitError() << "INIT_VALUE on a dataless init";
              unsupported = true;
              return;
            }
            unsigned width = channelType.getDataBitWidth();
            APInt value = valueAttr.getValue();
            if (value.getBitWidth() < width)
              value = valueAttr.getType().isUnsignedInteger()
                          ? value.zext(width)
                          : value.sext(width);
            if (!value.isIntN(width) && !value.isSignedIntN(width)) {
              initOp.emitError()
                  << "INIT_VALUE "
                  << llvm::toString(valueAttr.getValue(), 10,
                                    !valueAttr.getType().isUnsignedInteger())
                  << " does not fit the channel's " << width << " bits";
              unsupported = true;
              return;
            }
            initialValue = llvm::toString(value.trunc(width), /*Radix=*/10,
                                          /*Signed=*/false);
          } else if (auto initTokenAttr = dyn_cast_or_null<mlir::BoolAttr>(
                         paramsAttr.get("INIT_TOKEN")))
            initialValue = initTokenAttr.getValue() ? "1" : "0";
        }
        addString("INITIAL_VALUE", initialValue);
        // The channel's type, by which a generic implementation tells an
        // init with data from one without, and one with extra signals.
        addType("DATA_TYPE", initOp.getType());
      })
      // arith on raw wires -- the logic a function holds between an unbundle
      // and a bundle. The unit carries the wires and nothing else, so its
      // parameters are widths, plus what the handshake unit of the same name
      // takes: a comparison its predicate, a constant its value.
      .Case<arith::AndIOp, arith::OrIOp, arith::XOrIOp, arith::AddIOp,
            arith::SubIOp, arith::MulIOp, arith::ShLIOp, arith::ShRUIOp,
            arith::ShRSIOp, arith::SelectOp>(
          [&](auto) { addUnsigned("DATA_WIDTH", rawWidth(op->getResult(0))); })
      .Case<arith::CmpIOp>([&](arith::CmpIOp cmpOp) {
        addString("PREDICATE",
                  arith::stringifyCmpIPredicate(cmpOp.getPredicate()));
        addUnsigned("DATA_WIDTH", rawWidth(cmpOp.getLhs()));
      })
      .Case<arith::TruncIOp, arith::ExtUIOp, arith::ExtSIOp>([&](auto) {
        addUnsigned("INPUT_WIDTH", rawWidth(op->getOperand(0)));
        addUnsigned("OUTPUT_WIDTH", rawWidth(op->getResult(0)));
      })
      // the same bits as another type of their width: a wire
      .Case<arith::BitcastOp>([&](arith::BitcastOp castOp) {
        addUnsigned("DATA_WIDTH",
                    castOp.getIn().getType().getIntOrFloatBitWidth());
      })
      .Case<arith::ConstantOp>([&](arith::ConstantOp cstOp) {
        // The bit string of the wire's width, as the handshake constant's.
        auto intAttr = dyn_cast<mlir::IntegerAttr>(cstOp.getValue());
        if (!intAttr) {
          cstOp.emitError() << "only an integer constant lowers to a unit "
                               "on raw wires";
          unsupported = true;
          return;
        }
        unsigned bitwidth = rawWidth(cstOp.getResult());
        APInt value = intAttr.getValue().sextOrTrunc(bitwidth);
        std::string bitValue =
            llvm::toString(value, /*Radix=*/2, /*Signed=*/false);
        bitValue.insert(0, bitwidth - bitValue.size(), '0');
        addUnsigned("DATA_WIDTH", bitwidth);
        addString("VALUE", bitValue);
      })
      .Default([&](auto) {
        op->emitError() << "This operation cannot be lowered to RTL "
                           "due to a lack of an RTL implementation for it.";
        unsupported = true;
      });

  if (auto fpuImplInterface =
          llvm::dyn_cast<dynamatic::handshake::FPUImplInterface>(op)) {
    auto impl = fpuImplInterface.getFPUImpl();
    addString("FPU_IMPL", stringifyEnum(impl));

    auto delayAttr = fpuImplInterface.getInternalDelay();
    addParam("INTERNAL_DELAY", delayAttr);
  }

  if (auto latencyInterface =
          llvm::dyn_cast<dynamatic::handshake::LatencyInterface>(op)) {
    auto latency = latencyInterface.getLatency();
    if (failed(latency)) {
      op->emitError() << "Missing required latency value on operation";
      unsupported = true;
      return;
    }
    addUnsigned("LATENCY", latency.value());
  }

  // A unit a commit stops (`handshake.kill_domain`) is the same circuit as
  // any other, its reset another wire (see `wireKillDomains`): KILL_RESET
  // tells its module apart only for the backends that model the reset as an
  // input (SMV, where `rst` is otherwise dropped). A load with the attribute
  // is another circuit: a `kill` input and the count of the words it drops.
  if (op->hasAttr(handshake::KILL_DOMAIN_ATTR))
    addUnsigned(isa<handshake::LoadOp>(op) ? "KILL_DROP" : "KILL_RESET", 1);
}

ModuleDiscriminator::ModuleDiscriminator(FuncMemoryPorts &ports) {
  init(ports.memOp);

  MLIRContext *ctx = op->getContext();
  llvm::TypeSwitch<Operation *, void>(op)
      .Case<handshake::MemoryControllerOp>([&](auto) {
        // There can be at most one of those, and it is a load/store port
        unsigned lsqPort = ports.getNumPorts<LSQLoadStorePort>();

        Type dataType = IntegerType::get(ctx, ports.dataWidth);
        Type addrType = IntegerType::get(ctx, ports.addrWidth);

        // Control port count, load port count, store port count, data
        // bitwidth, and address bitwidth
        addUnsigned("NUM_CONTROLS", ports.getNumPorts<ControlPort>());
        addUnsigned("NUM_LOADS", ports.getNumPorts<LoadPort>() + lsqPort);
        addUnsigned("NUM_STORES", ports.getNumPorts<StorePort>() + lsqPort);
        addType("DATA_TYPE", ChannelType::get(dataType));
        addType("ADDR_TYPE", ChannelType::get(addrType));
      })
      .Case<handshake::LSQOp>([&](handshake::LSQOp lsqOp) {
        modName = getOpName() + "_" + getUniqueName(op).str();
        unsigned loadQueueDepth = lsqOp.getLoadQueueDepth();
        unsigned storeQueueDepth = lsqOp.getStoreQueueDepth();

        /// Converts an array into an equivalent MLIR attribute.
        Type intType = IntegerType::get(ctx, 32);
        auto addArrayIntAttr = [&](StringRef name,
                                   ArrayRef<unsigned> array) -> void {
          SmallVector<Attribute> arrayAttr;
          llvm::transform(
              array, std::back_inserter(arrayAttr),
              [&](unsigned elem) { return IntegerAttr::get(intType, elem); });
          addParam(name, ArrayAttr::get(ctx, arrayAttr));
        };

        /// Converts a bi-dimensional array into an equivalent MLIR attribute.
        auto addBiArrayIntAttr =
            [&](StringRef name,
                ArrayRef<SmallVector<unsigned>> biArray) -> void {
          SmallVector<Attribute> biArrayAttr;
          for (ArrayRef<unsigned> array : biArray) {
            SmallVector<Attribute> arrayAttr;
            llvm::transform(
                array, std::back_inserter(arrayAttr),
                [&](unsigned elem) { return IntegerAttr::get(intType, elem); });
            biArrayAttr.push_back(ArrayAttr::get(ctx, arrayAttr));
          }
          addParam(name, ArrayAttr::get(ctx, biArrayAttr));
        };

        // The examples below are for an LSQ with queues of depth 4 and two
        // groups, `[st0, ld0, st1, ld1]` and `[st2, ld2, st3]`.

        // The legacy Chisel generator expects some per-group arrays padded with
        // zeros to the depth of the queue of the access kind.
        // Example: the load ports become `[[0, 1, 0, 0], [2, 0, 0, 0]]`
        auto padToDepth = [](SmallVector<SmallVector<unsigned>> biArray,
                             unsigned depth) {
          for (SmallVector<unsigned> &array : biArray) {
            assert(array.size() <= depth && "array larger than LSQ depth");
            array.resize(depth, 0);
          }
          return biArray;
        };

        // The position of the first access of a kind in each group, as a
        // single-element array (the format of the legacy Chisel generator), 0
        // for a group without accesses of the kind.
        // Example: `[[1], [1]]` for the loads, `[[0], [0]]` for the stores
        auto getOffsets = [&](MemAccessKind kind) {
          SmallVector<SmallVector<unsigned>> offsets;
          for (std::optional<unsigned> position :
               lsqOp.getFirstAccessPositions(kind))
            offsets.push_back({position.value_or(0)});
          return offsets;
        };

        // The port indices of the accesses of each group.
        // Example: `[[0, 1], [2]]` for the loads, `[[0, 1], [2, 3]]` for the
        // stores
        SmallVector<SmallVector<unsigned>> loadPorts =
            lsqOp.getPortIndicesPerGroup(MemAccessKind::Load);
        SmallVector<SmallVector<unsigned>> storePorts =
            lsqOp.getPortIndicesPerGroup(MemAccessKind::Store);

        addString("name", *modName);
        addBoolean("master", ports.interfacePorts.empty());
        // Legacy Chisel generator only: its AXI LSQ has one depth for both
        // queues
        addUnsigned("fifoDepth", std::max(loadQueueDepth, storeQueueDepth));
        addUnsigned("fifoDepth_L", loadQueueDepth);
        addUnsigned("fifoDepth_S", storeQueueDepth);
        // Legacy Chisel generator only: depth of the buffers of its AXI
        // interface
        addUnsigned("bufferDepth", 0);
        addUnsigned("dataWidth", ports.dataWidth);
        addUnsigned("addrWidth", ports.addrWidth);
        addUnsigned("numBBs", lsqOp.getGroups().size());
        addUnsigned("numLoadPorts", lsqOp.getLdAddr().size());
        addUnsigned("numStorePorts", lsqOp.getStAddr().size());
        addArrayIntAttr("numLoads",
                        lsqOp.getNumAccessesPerGroup(MemAccessKind::Load));
        addArrayIntAttr("numStores",
                        lsqOp.getNumAccessesPerGroup(MemAccessKind::Store));
        // Legacy Chisel generator only: the padded offsets and port indices
        addBiArrayIntAttr(
            "loadOffsets",
            padToDepth(getOffsets(MemAccessKind::Load), loadQueueDepth));
        addBiArrayIntAttr(
            "storeOffsets",
            padToDepth(getOffsets(MemAccessKind::Store), storeQueueDepth));
        addBiArrayIntAttr("loadPorts", padToDepth(loadPorts, loadQueueDepth));
        addBiArrayIntAttr("storePorts",
                          padToDepth(storePorts, storeQueueDepth));
        // The parameters of the Python generator. The load order gives, for
        // each load of each group, the number of stores of the group that
        // precede it, i.e., the store entries that must complete before the
        // load is issued.
        // Example: `[[1, 2], [1]]` (in group 0, one store before ld0 and two
        // before ld1; in group 1, one store before ld2)
        addBiArrayIntAttr("ldOrder", lsqOp.getNumStoresBeforeLoads());
        // The port indices hold the same information as the load and store
        // ports, without the padding.
        // Example: the store port indices are `[[0, 1], [2, 3]]` (two stores
        // in each group), and the load port indices follow the same pattern
        addBiArrayIntAttr("ldPortIdx", loadPorts);
        addBiArrayIntAttr("stPortIdx", storePorts);
        // Number of bits of the ID in the memory interface
        addUnsigned("indexWidth", llvm::Log2_64_Ceil(loadQueueDepth));
        // Fixed options of the Python generator: one channel per direction at
        // the memory interface, no store response channel, one group
        // allocation per cycle, no pipeline registers, a load queue head
        // updated with the valid bits, and store-to-load forwarding
        addUnsigned("numLdChannels", 1);
        addUnsigned("numStChannels", 1);
        addUnsigned("stResp", 0);
        addUnsigned("groupMulti", 0);
        addUnsigned("pipe0En", 0);
        addUnsigned("pipe1En", 0);
        addUnsigned("pipeCompEn", 0);
        addUnsigned("headLagEn", 0);
        addUnsigned("bypassEn", 1);

        // An LSQ that has a Banba arch config is generated by Banba
        std::optional<banba_config::ArchConfigAttr> banbaArchConfig =
            lsqOp.getBanbaArchConfig();

        // Add presence of arch config as a boolean key
        // used only for matching in components.json
        addBoolean("hasBanbaArchConfig", banbaArchConfig.has_value());

        if (banbaArchConfig) {
          // Build the Banba kernel config from the LSQ op,
          // providing the name of the RTL unit for this LSQ
          banba_config::KernelConfigAttr banbaKernelConfig =
              lsqOp.buildBanbaKernelConfig(*modName);

          // Helper function for serializing an attribute
          auto serialize = [](Attribute attr) {
            // String to hold the serialized attribute
            std::string serialized;

            // Get a stream to use for serializing the attribute
            llvm::raw_string_ostream stream(serialized);

            // Serialize the attribute using the stream
            attr.print(stream);

            return serialized;
          };

          // Add the serialized attributes
          // as "banbaArchConfig" and "banbaKernelConfig"
          addString("banbaArchConfig", serialize(*banbaArchConfig));
          addString("banbaKernelConfig", serialize(banbaKernelConfig));
        }
      })
      .Default([&](auto) {
        op->emitError() << "Unsupported memory interface type.";
        unsupported = true;
      });
}

// This discriminator is needed and it lives outside of the general one
// ModuleDiscriminator(Operation *op), because we need FuncMemoryPorts to know
// exactly how many bits that the previous stage decided to use to represent
// the data and address.
ModuleDiscriminator::ModuleDiscriminator(handshake::RAMOp *op,
                                         FuncMemoryPorts &ports) {

  MemRefType resType = op->getResult().getType();
  init(op->getOperation());
  addUnsigned("DATA_WIDTH", ports.dataWidth);
  addUnsigned("ADDR_WIDTH", ports.addrWidth);
  addUnsigned("SIZE", resType.getNumElements());
  // How many ports an SRAM macro behind the memory needs, when the front
  // end knows (streamblocks' esa-annotate-ram-ports): 1 where a load and a
  // store never reach it in one cycle, 2 otherwise. Absent, the generator
  // takes 2, which is always safe.
  if (auto ramPorts = (*op)->getAttrOfType<IntegerAttr>("handshake.ram_ports"))
    addUnsigned("PORTS", ramPorts.getValue().getZExtValue());
  // Whether no bit of a word of the memory not stored since reset reaches
  // what the program does (streamblocks' handshake.ram_stored_before_load,
  // from CalPy's `@memory(name, kind="ram", stored_before_load=True)`; such a
  // word may be loaded and its bits shifted or masked away): the declared
  // content is never used, so the generator's SRAM view keeps no bit a word
  // telling a word stored since reset from one that was not (ram.py,
  // _with_written_bits). Only when said: a memory that does not say is the
  // module it was, its parameters file included.
  if ((*op)->hasAttrOfType<UnitAttr>("handshake.ram_stored_before_load"))
    addUnsigned("STORED_BEFORE_LOAD", 1);

  if (auto initialValueAttr =
          dyn_cast<DenseElementsAttr>(op->getInitialValueAttr())) {
    Type elemType = initialValueAttr.getElementType();
    std::vector<std::string> strValues;
    strValues.reserve(initialValueAttr.getNumElements());
    if (isa<IntegerType>(elemType)) {
      for (auto val : initialValueAttr.getValues<APInt>()) {
        strValues.push_back(std::to_string(val.getSExtValue()));
      }
    } else if (isa<Float32Type>(elemType)) {
      for (auto val : initialValueAttr.getValues<float>()) {
        strValues.push_back(std::to_string(val));
      }
    } else {
      assert(false && "Unsupported constant type!");
    }
    // A TRAILING comma, because the RAM generator wraps this in parentheses
    // (it reads it from the parameters file export-rtl writes, values_json)
    // and reads the result with `ast.literal_eval`. `(0)` is an int
    // in Python, not a one-element tuple, so a single-element memory fails
    // with "TypeError: 'int' object is not iterable" from inside the
    // generator -- a long way from here, and only ever for size 1.
    addString("INITIAL_VALUES", llvm::join(strValues, ",") + ",");
  }
}

void ModuleDiscriminator::setParameters(hw::HWModuleExternOp modOp) {
  assert(!unsupported && "operation unsupported");

  // The name is used to determine which RTL component to instantiate
  StringRef opName = op->getName().getStringRef();
  modOp->setAttr(RTL_NAME_ATTR_NAME, StringAttr::get(ctx, opName));

  // Parameters are used to determine the concrete version of the RTL
  // component to instantiate
  modOp->setAttr(RTL_PARAMETERS_ATTR_NAME,
                 DictionaryAttr::get(ctx, parameters));
}

/// The attribute a commit's instance carries: the domain whose units its
/// `kill` resets, alone or ORed with the domain's other commits' kills
/// (`wireKillDomains` reads it, then drops it).
static constexpr llvm::StringLiteral KILL_SOURCE_ATTR("handshake.kill_source");

/// The attribute a killed load's instance carries in place of
/// `handshake.kill_domain`: the domain whose kill goes to its own `kill`
/// input, its reset left alone (`wireKillDomains` reads it, then drops it).
static constexpr llvm::StringLiteral KILL_DROP_ATTR("handshake.kill_drop");

/// Carries a unit's kill domain over to its hardware instance, and a commit's
/// domain as the source of that domain's kill: the rewiring is done once the
/// whole module is converted (`wireKillDomains`), when every instance exists
/// whatever order the conversion took the operations in. A load's domain is
/// carried apart, so that only a load's `kill` input is ever looked for.
static void markKillDomain(Operation *op, hw::InstanceOp instOp) {
  if (auto commit = dyn_cast<handshake::CommitOp>(op))
    instOp->setAttr(KILL_SOURCE_ATTR, commit.getDomainAttr());
  else if (Attribute domain = op->getAttr(handshake::KILL_DOMAIN_ATTR))
    instOp->setAttr(isa<handshake::LoadOp>(op) ? KILL_DROP_ATTR
                                               : handshake::KILL_DOMAIN_ATTR,
                    domain);
}

namespace {

/// Builder for hardware instances (`hw::InstanceOp`) and their associated
/// external hardware module. The class's methods allows to create the IO of an
/// hardware instance port by port while also creating matching port information
/// for the external hardware module that the instance will be of. When all the
/// instance/module IO has been added, `HWBuilder::createInstance` will create
/// the hardware instance in the IR and, if need be, a matching external module.
class HWBuilder {
public:
  /// Creates the hardware builder.
  HWBuilder(MLIRContext *ctx) : modBuilder(ctx) {};

  /// Adds a value to the list of operands for the future instance, and its type
  /// to the future external module's input port information.
  void addInput(const Twine &name, Value oprd) {
    modBuilder.addInput(name, oprd.getType());
    instOperands.push_back(oprd);
  }

  /// Adds a type to the future external module's output port information.
  void addOutput(const Twine &name, Type type) {
    modBuilder.addOutput(name, type);
  }

  /// Adds clock and reset ports from the parent module to the future external
  /// module's input port information and to the operands to the future
  /// hardware instance.
  void addClkAndRst(hw::HWModuleOp modOp);

  /// Creates the instance using all the inputs added so far as operands. If no
  /// external module matching the current port information currently exists,
  /// one is added at the bottom of the top-level MLIR module. Returns the
  /// instance on success, nullptr on failure.
  virtual hw::InstanceOp createInstance(ModuleDiscriminator &discriminator,
                                        const Twine &instName, Location loc,
                                        OpBuilder &builder);

  /// Virtual destructor because of virtual method.
  virtual ~HWBuilder() = default;

protected:
  /// Module builder to optionally create an external module.
  ModuleBuilder modBuilder;
  /// The list of operands that will be used to create the instance
  /// corresponding to the converted operation.
  SmallVector<Value> instOperands;
};

/// Specialization of the hardware builder offering an extra public method to
/// easily replace an existing operation by the created hardware instance.
class HWConverter : public HWBuilder {
public:
  using HWBuilder::HWBuilder;

  /// Replaces the operation with an equivalent instance using all the inputs
  /// added so far as operands. If no external module matching the current port
  /// information currently exists, one is added at the bottom of the top-level
  /// MLIR module. Returns the instance on success, nullptr on failure.
  hw::InstanceOp convertToInstance(Operation *opToConvert,
                                   ConversionPatternRewriter &rewriter) {
    if (modBuilder.getNumOutputs() != opToConvert->getNumResults()) {
      opToConvert->emitError()
          << "Attempting to replace operation with "
          << opToConvert->getNumResults()
          << " results; however, external module will have "
          << modBuilder.getNumOutputs() << " output ports, a mismatch.";
      return nullptr;
    }

    hw::InstanceOp instOp = createInstanceFromOp(opToConvert, rewriter);
    if (!instOp)
      return nullptr;
    markKillDomain(opToConvert, instOp);
    rewriter.replaceOp(opToConvert, instOp);
    return instOp;
  }

protected:
  /// Creates the hardware instance using a discrimator, name, and location
  /// derived from an existing operation. Returns the instance on success,
  /// nullptr on failure.
  hw::InstanceOp createInstanceFromOp(Operation *op,
                                      ConversionPatternRewriter &rewriter) {
    ModuleDiscriminator discriminator(op);
    StringRef name = getUniqueName(op);
    // A guard that should never fire: the pass names every operation before
    // converting, and the only operations made after that are the constants
    // the conversion's folding materializes, which ConvertRawToHWInstance
    // names. An instance with no name would export as signals named after its
    // ports alone (`_outs`), which no HDL accepts; stop here, by name, instead.
    if (name.empty()) {
      op->emitError() << "operation has no name to give its hardware instance";
      return nullptr;
    }
    Location loc = op->getLoc();
    return createInstance(discriminator, name, loc, rewriter);
  }
};

/// Specialization of the hardware builder for operations implementing the
/// `handshake::MemoryOpInterface` interface.
class HWMemConverter : public HWConverter {
public:
  using HWConverter::HWConverter;

  /// Replaces the memory interface with an equivalent instance using all the
  /// inputs added so far as operands. If no external module matching the
  /// current port information currently exists, one is added at the bottom of
  /// the top-level MLIR module. Returns the instance on success, nullptr on
  /// failure.
  hw::InstanceOp convertToInstance(MemLoweringState &state,
                                   ConversionPatternRewriter &rewriter) {
    handshake::MemoryOpInterface memOp = state.ports.memOp;
    ModuleDiscriminator discriminator(state.ports);
    StringRef name = getUniqueName(memOp);
    Location loc = memOp.getLoc();
    hw::InstanceOp instOp = createInstance(discriminator, name, loc, rewriter);
    if (!instOp)
      return nullptr;

    size_t numResults = memOp->getNumResults();
    rewriter.replaceOp(memOp, instOp->getResults().take_front(numResults));

    // Resolve backedges in the module's terminator that are coming from the
    // memory interface
    ValueRange toModOutput = instOp->getResults().drop_front(numResults);
    for (auto [backedge, res] : llvm::zip_equal(state.backedges, toModOutput))
      backedge.setValue(res);
    return instOp;
  }

  hw::InstanceOp
  convertToInstance(InternalMemLoweringState &state,
                    ConversionPatternRewriter &rewriter,
                    SmallVector<Backedge> &memInterfaceToBRAMChannels) {
    handshake::MemoryOpInterface memOp = state.memInterface;
    ModuleDiscriminator discriminator(state.ports);
    StringRef name = getUniqueName(memOp);
    Location loc = memOp.getLoc();
    hw::InstanceOp instOp = createInstance(discriminator, name, loc, rewriter);
    if (!instOp)
      return nullptr;

    assert(instOp->getNumResults() - memOp->getNumResults() ==
           memInterfaceToBRAMChannels.size());
    size_t numResults = memOp->getNumResults();
    rewriter.replaceOp(memOp, instOp->getResults().take_front(numResults));

    // Resolve backedges in the module's terminator that are coming from the
    // memory interface
    ValueRange toModOutput = instOp->getResults().drop_front(numResults);
    for (auto [backedge, res] :
         llvm::zip_equal(memInterfaceToBRAMChannels, toModOutput))
      backedge.setValue(res);
    return instOp;
  }
};
} // namespace

/// Returns the clock and reset module inputs (which are assumed to be the last
/// two module inputs).
static std::pair<Value, Value> getClkAndRst(hw::HWModuleOp hwModOp) {
  // Check that the parent module's last port are the clock and reset
  // signals we need for the instance operands
  unsigned numInputs = hwModOp.getNumInputPorts();
  assert(numInputs >= 2 && "module should have at least clock and reset");
  size_t lastIdx = hwModOp.getPortIdForInputId(numInputs - 1);
  assert(hwModOp.getPort(lastIdx - 1).getName() == CLK_PORT &&
         "expected clock");
  assert(hwModOp.getPort(lastIdx).getName() == RST_PORT && "expected reset");

  // Add clock and reset to the instance's operands
  ValueRange blockArgs = hwModOp.getBodyBlock()->getArguments();
  return {blockArgs.drop_back().back(), blockArgs.back()};
}

void HWBuilder::addClkAndRst(hw::HWModuleOp hwModOp) {
  // Let the parent class add clock and reset to the input ports
  modBuilder.addClkAndRst();

  // Add clock and reset to the instance's operands
  auto [clkVal, rstVal] = getClkAndRst(hwModOp);
  instOperands.push_back(clkVal);
  instOperands.push_back(rstVal);
}

hw::InstanceOp HWBuilder::createInstance(ModuleDiscriminator &discriminator,
                                         const Twine &instName, Location loc,
                                         OpBuilder &builder) {
  // Fail when the discriminator reports that the operation is unsupported
  if (discriminator.opUnsupported())
    return nullptr;

  // First retrieve or create the external module matching the operation
  mlir::ModuleOp topLevelModOp =
      discriminator.getOperation()->getParentOfType<mlir::ModuleOp>();
  std::string extModName = discriminator.getDiscriminatedModName();
  hw::HWModuleExternOp extModOp = findExternMod(topLevelModOp, extModName);

  if (!extModOp) {
    // The external module does not yet exist, create it
    StringAttr modNameAttr = builder.getStringAttr(extModName);
    RewriterBase::InsertPoint instInsertPoint = builder.saveInsertionPoint();
    builder.setInsertionPointToEnd(topLevelModOp.getBody());
    extModOp = hw::HWModuleExternOp::create(builder, loc, modNameAttr,
                                            modBuilder.getPortInfo());
    discriminator.setParameters(extModOp);
    builder.restoreInsertionPoint(instInsertPoint);
  }

  // Now create the instance corresponding to the external module
  StringAttr instNameAttr = builder.getStringAttr(instName);
  return hw::InstanceOp::create(builder, loc, extModOp, instNameAttr,
                                instOperands);
}

hw::ModulePortInfo ModuleBuilder::getPortInfo() {
  SmallVector<hw::PortInfo> inputPorts;
  SmallVector<hw::PortInfo> outputPorts;
  for (auto [idx, modPort] : llvm::enumerate(inputs))
    inputPorts.push_back(hw::PortInfo{modPort, idx});
  for (auto [idx, modPort] : llvm::enumerate(outputs))
    outputPorts.push_back(hw::PortInfo{modPort, idx});
  return hw::ModulePortInfo(inputPorts, outputPorts);
}

static FailureOr<hw::ModulePortInfo> getFuncPortInfo(handshake::FuncOp funcOp,
                                                     ModuleLoweringState &state);

namespace {
/// The ports of the module a `handshake.instance` references, by name and
/// type, inputs and outputs apart.
struct CalleePorts {
  SmallVector<std::pair<StringAttr, Type>> inputs, outputs;
};
} // namespace

/// Reads the ports of the module an instance references: off the module when
/// it exists (an external module, or a generated one that has already been
/// converted), off the Handshake function otherwise. Patterns run in no
/// particular order, so an instance is as likely to be reached before its
/// callee as after, and waiting is not an option a pattern has. The two agree
/// by construction: getFuncPortInfo builds the module's ports from the same
/// names and the same lowerType, in the same order, and appends clk and rst
/// last.
static FailureOr<CalleePorts> getCalleePorts(handshake::InstanceOp instOp) {
  auto topLevelModOp = instOp->getParentOfType<mlir::ModuleOp>();
  CalleePorts ports;
  hw::HWModuleLike modOp = findExternMod(topLevelModOp, instOp.getModule());
  if (!modOp)
    modOp = topLevelModOp.lookupSymbol<hw::HWModuleOp>(instOp.getModule());
  if (modOp) {
    for (const hw::ModulePort &port : modOp.getHWModuleType().getPorts()) {
      auto &side =
          port.dir == hw::ModulePort::Output ? ports.outputs : ports.inputs;
      side.push_back({port.name, port.type});
    }
    return ports;
  }
  auto calleeOp =
      topLevelModOp.lookupSymbol<handshake::FuncOp>(instOp.getModule());
  if (!calleeOp)
    return instOp.emitOpError()
           << "references '" << instOp.getModule()
           << "', which is neither an external module nor a Handshake "
              "function in this module";
  ModuleLoweringState scratch(calleeOp);
  FailureOr<hw::ModulePortInfo> info = getFuncPortInfo(calleeOp, scratch);
  if (failed(info))
    return failure();
  for (const hw::PortInfo &port : info->getInputs())
    ports.inputs.push_back({port.name, port.type});
  for (const hw::PortInfo &port : info->getOutputs())
    ports.outputs.push_back({port.name, port.type});
  return ports;
}

/// Adds IO to the module builder for the provided memref, using the provided
/// name to unique IO port names. All Handshake memory interfaces referencing
/// the memref inside the function are added to the module lowering state
/// memory interface map, along with helper lowering state. A memref that no
/// interface in the function touches may still reach one through a
/// `handshake.instance`: the callee holds the interface, and the module's IO
/// for the memory is the callee's, brought up one level; the instance is
/// recorded in the lowering state so that its conversion can drive that IO.
/// Fails, with the error emitted, on an instance whose callee's ports cannot
/// be read or do not describe a memory at that operand, and on a memory with
/// more than one user, since a memory has one master.
static LogicalResult addMemIO(ModuleBuilder &modBuilder,
                              handshake::FuncOp funcOp,
                              TypedValue<MemRefType> memref, StringRef memName,
                              ModuleLoweringState &state) {
  bool served = false;
  for (auto memOp : funcOp.getOps<handshake::MemoryOpInterface>()) {
    // The interface must reference this memory region
    if (memOp.getMemRef() != memref)
      continue;

    MemLoweringState info = MemLoweringState(memOp, memName);
    if (memOp.isMasterInterface())
      info.connectWithCircuit(modBuilder);
    state.memInterfaces.insert({memOp, info});
    served = true;
  }

  for (OpOperand &use : memref.getUses()) {
    auto instOp = dyn_cast<handshake::InstanceOp>(use.getOwner());
    if (!instOp)
      continue;
    if (served)
      return instOp.emitOpError()
             << "shares memory '" << memName
             << "' with another user of it; a memory has one master";
    FailureOr<CalleePorts> ports = getCalleePorts(instOp);
    if (failed(ports))
      return failure();
    unsigned operandIdx = use.getOperandNumber();
    if (operandIdx >= ports->inputs.size())
      return instOp.emitOpError()
             << "has more operands than '" << instOp.getModule()
             << "' has inputs";
    // A memref expands into exactly one input, the load data, at the memref's
    // own position; the callee's other ports for the memory are outputs
    // named after the same argument.
    StringRef calleeName = ports->inputs[operandIdx].first.getValue();
    if (!calleeName.consume_back("_loadData"))
      return instOp.emitOpError()
             << "passes memory '" << memName << "' to input '"
             << ports->inputs[operandIdx].first.getValue() << "' of '"
             << instOp.getModule() << "', which is not a memory";
    InstanceMemState info;
    info.operandIdx = operandIdx;
    info.inputIdx = modBuilder.getNumInputs();
    modBuilder.addInput(memName + "_loadData", ports->inputs[operandIdx].second);
    info.outputIdx = modBuilder.getNumOutputs();
    for (StringRef suffix :
         {"_loadEn", "_loadAddr", "_storeEn", "_storeAddr", "_storeData"}) {
      std::string portName = (calleeName + suffix).str();
      auto *it = llvm::find_if(ports->outputs, [&](auto &port) {
        return port.first.getValue() == portName;
      });
      if (it == ports->outputs.end())
        return instOp.emitOpError()
               << "'" << instOp.getModule() << "' has no output '" << portName
               << "' for memory '" << memName << "'";
      info.calleeOutputs.push_back(std::distance(ports->outputs.begin(), it));
      modBuilder.addOutput(memName + suffix, it->second);
    }
    info.numOutputs = modBuilder.getNumOutputs() - info.outputIdx;
    state.instanceMemories[instOp.getOperation()].push_back(std::move(info));
    served = true;
  }
  return success();
}

/// Produces the port information for the HW module that will replace the
/// Handshake function. Fills in the lowering state object with information
/// that will allow the conversion pass to connect memory interface to their
/// top-level IO later on. Fails, with the error emitted, when a memory
/// argument's IO cannot be derived (see addMemIO).
static FailureOr<hw::ModulePortInfo> getFuncPortInfo(handshake::FuncOp funcOp,
                                                     ModuleLoweringState &state) {
  ModuleBuilder modBuilder(funcOp.getContext());

  // Add all function outputs to the module
  for (auto [idx, res] : llvm::enumerate(funcOp.getResultTypes()))
    modBuilder.addOutput(funcOp.getResName(idx).getValue(), lowerType(res));

  // Add all function inputs to the module, expanding memory references into a
  // set of individual ports for loads and stores
  for (auto [idx, arg] : llvm::enumerate(funcOp.getArguments())) {
    StringAttr argName = funcOp.getArgName(idx);
    Type type = arg.getType();
    if (TypedValue<MemRefType> memref = dyn_cast<TypedValue<MemRefType>>(arg)) {
      if (failed(addMemIO(modBuilder, funcOp, memref, argName, state)))
        return failure();
    } else {
      modBuilder.addInput(argName.getValue(), lowerType(type));
    }
  }

  modBuilder.addClkAndRst();
  return modBuilder.getPortInfo();
}

//===----------------------------------------------------------------------===//
// Conversion patterns
//===----------------------------------------------------------------------===//

namespace {
/// A type converter is needed to perform the in-flight materialization of
/// "raw" (implicit channels) types to their explicit dataflow channel
/// correspondents.
class ChannelTypeConverter : public TypeConverter {
public:
  ChannelTypeConverter() {
    addConversion([](Type type) -> Type {
      if (isa<MemRefType>(type))
        return type;
      return lowerType(type);
    });

    // Materialization callbacks return a plain `Value` (a null value signals
    // "no materialization") since the 1:N conversion rework in LLVM 20.
    addTargetMaterialization([&](OpBuilder &builder, Type resultType,
                                 ValueRange inputs, Location loc) -> Value {
      if (inputs.size() != 1)
        return nullptr;
      return inputs[0];
    });

    addSourceMaterialization([&](OpBuilder &builder, Type resultType,
                                 ValueRange inputs, Location loc) -> Value {
      if (inputs.size() != 1)
        return nullptr;
      return inputs[0];
    });
  }
};

/// Converts a non-external Handshake function into a `hw::HWModuleOp` with IO
/// corresponding to the original Handshake function. The pattern also creates a
/// lowering state object associated to the created HW module to control the
/// conversion of other operations within the module.
class ConvertFunc : public OpConversionPattern<handshake::FuncOp> {
public:
  ConvertFunc(ChannelTypeConverter &typeConverter, MLIRContext *ctx,
              LoweringState &lowerState)
      : OpConversionPattern<handshake::FuncOp>(typeConverter, ctx),
        lowerState(lowerState) {}

  LogicalResult
  matchAndRewrite(handshake::FuncOp funcOp, OpAdaptor adaptor,
                  ConversionPatternRewriter &rewriter) const override;

private:
  /// Shared lowering state.
  LoweringState &lowerState;
};

/// Converts an external Handshake function into a `hw::HWModuleExternOp` with
/// IO corresponding to the original Handshake function.
class ConvertExternalFunc : public OpConversionPattern<handshake::FuncOp> {
public:
  using OpConversionPattern<handshake::FuncOp>::OpConversionPattern;

  LogicalResult
  matchAndRewrite(handshake::FuncOp funcOp, OpAdaptor adaptor,
                  ConversionPatternRewriter &rewriter) const override;
};
} // namespace

LogicalResult
ConvertFunc::matchAndRewrite(handshake::FuncOp funcOp, OpAdaptor adaptor,
                             ConversionPatternRewriter &rewriter) const {
  if (funcOp.isExternal())
    return failure();

  StringAttr name = rewriter.getStringAttr(funcOp.getName());
  ModuleLoweringState state(funcOp);
  FailureOr<hw::ModulePortInfo> modInfo = getFuncPortInfo(funcOp, state);
  if (failed(modInfo))
    return failure();

  // Register all the memory interfaces that are connect to an ramOp
  for (auto ramOp : funcOp.getOps<handshake::RAMOp>()) {
    for (auto *userOp : ramOp.getResult().getUsers()) {
      if (auto memInterface = dyn_cast<MemoryOpInterface>(userOp)) {
        InternalMemLoweringState memLoweringState(ramOp, memInterface);
        state.internalMemInterfaces.insert({memInterface, memLoweringState});

        // Also add the LSQs connected to this interface:
        for (auto *user : memInterface->getUsers()) {
          if (auto slaveInterface = dyn_cast<MemoryOpInterface>(user)) {
            InternalMemLoweringState slaveLoweringState(ramOp, slaveInterface);
            state.internalMemInterfaces.insert(
                {slaveInterface, slaveLoweringState});
          }
        }
      }
    }
  }

  // Create non-external HW module to replace the function with
  rewriter.setInsertionPoint(funcOp);
  auto modOp =
      hw::HWModuleOp::create(rewriter, funcOp.getLoc(), name, *modInfo);

  // Move the block from the Handshake function to the new HW module, after
  // which the Handshake function becomes empty and can be deleted
  Block *funcBlock = funcOp.getBodyBlock();
  Block *modBlock = modOp.getBodyBlock();
  Operation *termOp = modBlock->getTerminator();
  ValueRange modBlockArgs = modBlock->getArguments().drop_back(2);
  rewriter.inlineBlockBefore(funcBlock, termOp, modBlockArgs);
  rewriter.eraseOp(funcOp);

  // Operands for the module's terminators; they are the module's outputs
  SmallVector<Value> outOperands;

  // First outputs operands are identical to the end's, modulo type conversion
  auto endOp = *modOp.getBodyBlock()->getOps<handshake::EndOp>().begin();
  if (failed((rewriter.getRemappedValues(endOp.getOperands(), outOperands)))) {
    return funcOp->emitError()
           << "failed to remap function terminator's operands";
  }

  // Remaining output operands will eventually come from master memory
  // interfaces' outputs, and from the instances that serve a memory through
  // this module's IO; create backedges and resolve them during memory or
  // instance lowering. Each memory knows where its ports are, so the operands
  // are placed by index rather than in sequence: an instance's memory may sit
  // between two interfaces' in the argument order.
  SmallVector<hw::PortInfo> outputPorts(modInfo->getOutputs().begin(),
                                        modInfo->getOutputs().end());
  assert(outOperands.size() <= outputPorts.size() &&
         "more end operands than module outputs");
  outOperands.resize(outputPorts.size());
  auto placeBackedges = [&](size_t outputIdx, size_t numOutputs,
                            SmallVector<Backedge> &backedges) {
    for (size_t i = 0; i < numOutputs; ++i) {
      assert(outputIdx + i < outOperands.size() && !outOperands[outputIdx + i] &&
             "memory output placed twice");
      Backedge backedge =
          lowerState.edgeBuilder.get(outputPorts[outputIdx + i].type);
      outOperands[outputIdx + i] = backedge;
      backedges.push_back(backedge);
    }
  };
  for (auto &[_, memState] : state.memInterfaces)
    placeBackedges(memState.outputIdx, memState.numOutputs,
                   memState.backedges);
  for (auto &[_, mems] : state.instanceMemories)
    for (InstanceMemState &mem : mems)
      placeBackedges(mem.outputIdx, mem.numOutputs, mem.backedges);
  assert(llvm::all_of(outOperands, [](Value val) { return val; }) &&
         "a module output nothing drives");

  // Replace the default terminator with one with our operands, and delete the
  // Handshake function's terminator
  Operation *outputOp = modOp.getBodyBlock()->getTerminator();
  rewriter.setInsertionPoint(outputOp);
  rewriter.replaceOpWithNewOp<hw::OutputOp>(outputOp, outOperands);
  rewriter.eraseOp(endOp);

  // Associate the newly created module to its lowering state object
  lowerState.modState.insert({modOp, state});
  return success();
}

LogicalResult ConvertExternalFunc::matchAndRewrite(
    handshake::FuncOp funcOp, OpAdaptor adaptor,
    ConversionPatternRewriter &rewriter) const {
  if (!funcOp.isExternal())
    return failure();

  StringAttr name = rewriter.getStringAttr(funcOp.getName());
  ModuleBuilder modBuilder(funcOp.getContext());

  // Add all function outputs to the module
  for (auto [idx, res] : llvm::enumerate(funcOp.getResultTypes()))
    modBuilder.addOutput(funcOp.getResName(idx).getValue(), lowerType(res));

  // Add all function inputs to the module
  for (auto [idx, type] : llvm::enumerate(funcOp.getArgumentTypes())) {
    if (isa<MemRefType>(type)) {
      return funcOp->emitError()
             << "Memory interfaces are not supported for external "
                "functions";
    }
    modBuilder.addInput(funcOp.getArgName(idx).getValue(), lowerType(type));
  }
  modBuilder.addClkAndRst();

  rewriter.setInsertionPoint(funcOp);
  auto modOp = rewriter.replaceOpWithNewOp<hw::HWModuleExternOp>(
      funcOp, name, modBuilder.getPortInfo());
  modOp->setAttr(StringAttr::get(getContext(), RTL_NAME_ATTR_NAME),
                 funcOp.getNameAttr());
  return success();
}

namespace {
/// Converts Handshake memory interfaces into equivalent HW constructs,
/// potentially connecting them to the containing HW module's IO in the
/// process. The latter is enabled by a lowering state data-structure
/// associated to the matched memory interface during conversion of the
/// containing Handshake function, and which is expected to exist when this
/// pattern is invoked.
class ConvertMemInterface
    : public OpInterfaceConversionPattern<handshake::MemoryOpInterface> {
public:
  ConvertMemInterface(ChannelTypeConverter &typeConverter, MLIRContext *ctx,
                      LoweringState &lowerState)
      : OpInterfaceConversionPattern<handshake::MemoryOpInterface>(
            typeConverter, ctx),
        lowerState(lowerState) {}

  LogicalResult
  matchAndRewrite(handshake::MemoryOpInterface memOp, ArrayRef<Value> operands,
                  ConversionPatternRewriter &rewriter) const override;

private:
  /// Shared lowering state.
  LoweringState &lowerState;
};
} // namespace

LogicalResult ConvertMemInterface::matchAndRewrite(
    handshake::MemoryOpInterface memOp, ArrayRef<Value> operands,
    ConversionPatternRewriter &rewriter) const {
  hw::HWModuleOp parentModOp = memOp->getParentOfType<hw::HWModuleOp>();
  ModuleLoweringState &modState = lowerState.modState[parentModOp];

  if (!modState.memInterfaces.contains(memOp)) {
    // The memory interface is not in the set of memInterfaces, this means:
    // - The memory interface is connected to an internal array (assert below).
    // - The IR is malformed.
    LLVM_DEBUG(memOp.dump(););
    assert(modState.internalMemInterfaces.contains(memOp) &&
           "The memory interface op is not registered as an internal one nor "
           "external one!");
    return failure();
  }

  MemLoweringState &memState = modState.memInterfaces[memOp];
  HWMemConverter converter(getContext());

  // Removes memory region name prefix from the port name.
  auto removePortNamePrefix = [&](const hw::ModulePort &port) -> StringRef {
    StringRef portName = port.name.strref();
    size_t idx = portName.rfind("_");
    if (idx != std::string::npos)
      return portName.substr(idx + 1);
    return portName;
  };

  // The HW instance will be connected to the top-level module through a
  // number of input ports, add those first, then the regular interface ports,
  // and finally clock and reset
  ValueRange blockArgs = parentModOp.getBodyBlock()->getArguments();
  ValueRange memArgs = blockArgs.slice(memState.inputIdx, memState.numInputs);
  auto inputModPorts = memState.getMemInputPorts(parentModOp);
  for (auto [port, arg] : llvm::zip_equal(inputModPorts, memArgs))
    converter.addInput(removePortNamePrefix(port), arg);
  auto namedIOInterface =
      cast<handshake::NamedIOInterface>(memOp.getOperation());
  for (auto [idx, oprd] : llvm::enumerate(operands)) {
    if (!isa<mlir::MemRefType>(oprd.getType()))
      converter.addInput(namedIOInterface.getOperandName(idx), oprd);
  }
  converter.addClkAndRst(parentModOp);

  // The HW instance will be connected to the top-level module through a
  // number of output ports, add those last after the regular interface ports
  for (auto [idx, res] : llvm::enumerate(memOp->getResults())) {
    converter.addOutput(namedIOInterface.getResultName(idx),
                        lowerType(res.getType()));
  }
  auto outputModPorts = memState.getMemOutputPorts(parentModOp);
  for (const hw::ModulePort &outputPort : outputModPorts)
    converter.addOutput(removePortNamePrefix(outputPort), outputPort.type);

  hw::InstanceOp instOp = converter.convertToInstance(memState, rewriter);
  return instOp ? success() : failure();
}

namespace {

class ConvertMemInterfaceForInternalArray
    : public OpInterfaceConversionPattern<handshake::MemoryOpInterface> {
public:
  ConvertMemInterfaceForInternalArray(ChannelTypeConverter &typeConverter,
                                      MLIRContext *ctx,
                                      LoweringState &lowerState)
      : OpInterfaceConversionPattern<handshake::MemoryOpInterface>(
            typeConverter, ctx),
        lowerState(lowerState) {}

  LogicalResult
  matchAndRewrite(handshake::MemoryOpInterface memOp, ArrayRef<Value> operands,
                  ConversionPatternRewriter &rewriter) const override;

private:
  /// Shared lowering state.
  LoweringState &lowerState;
};

} // namespace

// Steps:
// 1. Materialize the ramOp as a RAM module (here we assume that it is
// instantiated as a dual-port, single cycle latency BRAM).
// 2. Replace the memory interface op.
// 3. Erase the old memory interface op and the ramOp.
LogicalResult ConvertMemInterfaceForInternalArray::matchAndRewrite(
    handshake::MemoryOpInterface memOp, ArrayRef<Value> operands,
    ConversionPatternRewriter &rewriter) const {

  hw::HWModuleOp parentModOp = memOp->getParentOfType<hw::HWModuleOp>();
  ModuleLoweringState &modState = lowerState.modState[parentModOp];

  if (!modState.internalMemInterfaces.contains(memOp)) {
    // The memory interface is not in the set of memInterfaces, this means:
    // - The memory interface is connected to an internal array (assert below).
    // - The IR is malformed.
    assert(modState.memInterfaces.contains(memOp) &&
           "The memory interface op is not registered as an internal one nor "
           "external one!");
    return failure();
  }

  InternalMemLoweringState &memState = modState.internalMemInterfaces[memOp];

  // Converter of the interface (LSQ/MC)
  HWMemConverter memInterfaceConverter(getContext());

  MLIRContext *ctx = memOp.getContext();

  auto addrType = IntegerType::get(ctx, memState.ports.addrWidth);
  auto dataType = IntegerType::get(ctx, memState.ports.dataWidth);
  Type i1Type = IntegerType::get(ctx, 1);

  SmallVector<Backedge> memInterfaceToBRAMChannels;

  // We need this because at the time when we build the BRAM, the input
  // signals to it are not (fully) available yet.
  BackedgeBuilder edgeBuilder(rewriter, memOp->getLoc());

  if (memOp.isMasterInterface()) {
    // Materialize the ramOp as a hardware BRAM module:
    // NOTE: This is only needed if the memory interface is not an LSQ -> MC
    HWBuilder bramBuilder(getContext());

    // Signals of a dual port RAM with the direction:
    // - [circuit -> mem] loadEn (1-bit)
    auto loadEn = edgeBuilder.get(i1Type);
    bramBuilder.addInput("loadEn", loadEn);
    // - [circuit -> mem] loadAddr (address width)
    auto loadAddr = edgeBuilder.get(addrType);
    bramBuilder.addInput("loadAddr", loadAddr);
    // - [circuit -> mem] storeEn (1-bit)
    auto storeEn = edgeBuilder.get(i1Type);
    bramBuilder.addInput("storeEn", storeEn);
    // - [circuit -> mem] storeAddr (address width)
    auto storeAddr = edgeBuilder.get(addrType);
    bramBuilder.addInput("storeAddr", storeAddr);
    // - [circuit -> mem] storeData (data width)
    auto storeData = edgeBuilder.get(dataType);
    bramBuilder.addInput("storeData", storeData);
    // We need to create backedges for all the signals above.
    // - [mem -> circuit] loadData (data width)
    bramBuilder.addOutput("loadData", dataType);
    // This signal feeds the memory op interface.
    bramBuilder.addClkAndRst(parentModOp);

    // These backedges are passed to the convertToInstance to resolve the
    // missing drivers
    memInterfaceToBRAMChannels = {loadEn, loadAddr, storeEn, storeAddr,
                                  storeData};

    // Query the parameters of ramOp (used to generate external module op).
    ModuleDiscriminator bramDiscriminator(&memState.ramOp, memState.ports);

    auto bramInstanceOp = bramBuilder.createInstance(
        bramDiscriminator, getUniqueName(memState.ramOp), memOp->getLoc(),
        rewriter);

    // Create new input connections that are not present in the handshake op (in
    // this case, only the load data). NOTE: not needed if we have LSQ -> MC
    memInterfaceConverter.addInput("loadData", bramInstanceOp.getResult(0));
  }

  // Add the ports from handshake op
  auto namedIOInterface =
      cast<handshake::NamedIOInterface>(memOp.getOperation());
  for (auto [i, oprd] : llvm::enumerate(operands)) {
    if (!isa<MemRefType>(oprd.getType()))
      memInterfaceConverter.addInput(namedIOInterface.getOperandName(i), oprd);
  }
  memInterfaceConverter.addClkAndRst(parentModOp);

  for (auto [idx, res] : llvm::enumerate(memOp->getResults())) {
    memInterfaceConverter.addOutput(namedIOInterface.getResultName(idx),
                                    lowerType(res.getType()));
  }

  if (memOp.isMasterInterface()) {
    // Create new output connections that are not present in the handshake IR
    // (in this case, the loadEn, loadAddr, storeEn, storeAddr, storeData).
    // memInterfaceConverter.addOutput("loadEn");
    memInterfaceConverter.addOutput("loadEn", i1Type);
    memInterfaceConverter.addOutput("loadAddr", addrType);
    memInterfaceConverter.addOutput("storeEn", i1Type);
    memInterfaceConverter.addOutput("storeAddr", addrType);
    memInterfaceConverter.addOutput("storeData", dataType);
  }

  memInterfaceConverter.convertToInstance(memState, rewriter,
                                          memInterfaceToBRAMChannels);

  // Avoid erasing the ramOp twice.
  if (memOp.isMasterInterface()) {
    rewriter.eraseOp(memState.ramOp);
  }
  return success();
}

namespace {
/// Converts an operation (of type indicated by the template argument) into
/// an equivalent hardware instance. The method creates an external module
/// to instantiate the new component from if a module with matching IO does
/// not already exist. Valid/Ready semantics are made explicit thanks to the
/// type converter which converts implicit handshaked types into dataflow
/// channels with a corresponding data-type.
template <typename T>
class ConvertToHWInstance : public OpConversionPattern<T> {
public:
  using OpConversionPattern<T>::OpConversionPattern;
  using OpAdaptor = typename T::Adaptor;

  /// Always succeeds in replacing the matched operation with an equivalent
  /// HW instance operation, potentially creating an external HW module in
  /// the process.
  LogicalResult
  matchAndRewrite(T op, OpAdaptor adaptor,
                  ConversionPatternRewriter &rewriter) const override;
};
} // namespace

template <typename T>
LogicalResult ConvertToHWInstance<T>::matchAndRewrite(
    T op, OpAdaptor adaptor, ConversionPatternRewriter &rewriter) const {
  HWConverter converter(this->getContext());

  // Add all operation operands to the inputs
  auto namedIOInterface = cast<handshake::NamedIOInterface>(op.getOperation());
  for (auto [idx, oprd] : llvm::enumerate(adaptor.getOperands()))
    converter.addInput(namedIOInterface.getOperandName(idx), oprd);
  auto parentModOp = ((Operation *)op)->getParentOfType<hw::HWModuleOp>();
  // A load a commit stops drops what it still owes on the commit's `kill`,
  // an input of its own; the module's reset holds its place until
  // `wireKillDomains` connects it.
  if (isa<handshake::LoadOp>(op.getOperation()) &&
      op->hasAttr(handshake::KILL_DOMAIN_ATTR))
    converter.addInput("kill", getClkAndRst(parentModOp).second);
  converter.addClkAndRst(parentModOp);

  // Add all operation results to the outputs
  for (auto [idx, type] : llvm::enumerate(op->getResultTypes()))
    converter.addOutput(namedIOInterface.getResultName(idx), lowerType(type));
  hw::InstanceOp instOp = converter.convertToInstance(op, rewriter);
  return instOp ? success() : failure();
}

/// The port names of an arith operation on raw wires, which has no
/// `NamedIOInterface` to ask. They are the handshake units' names for the same
/// operands -- `lhs`/`rhs`/`result`, `ins`/`outs` -- and a select names its
/// arms. Named individually, never `ins_0`/`ins_1`: the netlist printer reads
/// that suffix as vector packing.
static void rawPortNames(Operation *op, SmallVectorImpl<std::string> &inputs,
                         SmallVectorImpl<std::string> &outputs) {
  llvm::TypeSwitch<Operation *, void>(op)
      .Case<arith::SelectOp>([&](auto) {
        inputs.assign({"condition", "true_value", "false_value"});
        outputs.assign({"result"});
      })
      .Case<arith::CmpIOp, arith::AndIOp, arith::OrIOp, arith::XOrIOp,
            arith::AddIOp, arith::SubIOp, arith::MulIOp, arith::ShLIOp,
            arith::ShRUIOp, arith::ShRSIOp>([&](auto) {
        inputs.assign({"lhs", "rhs"});
        outputs.assign({"result"});
      })
      .Case<arith::TruncIOp, arith::ExtUIOp, arith::ExtSIOp,
            arith::BitcastOp>([&](auto) {
        inputs.assign({"ins"});
        outputs.assign({"outs"});
      })
      .Case<arith::ConstantOp>([&](auto) { outputs.assign({"outs"}); });
}

namespace {

/// An arith operation on raw wires becomes an instance the way a handshake
/// operation does; only the port names come from elsewhere.
///
/// The operation may have been created after the pass named every operation:
/// the conversion driver folds an illegal operation before it tries a pattern,
/// and the arith dialect materializes a folded result as a fresh
/// `arith.constant` (an `arith.xori %true, %true` becomes a `false`). Such an
/// operation carries no name, and an instance without one exports as a signal
/// named `_outs`, which no HDL accepts; it is named here instead.
template <typename T>
class ConvertRawToHWInstance : public OpConversionPattern<T> {
public:
  ConvertRawToHWInstance(ChannelTypeConverter &typeConverter, MLIRContext *ctx,
                         NameAnalysis &namer)
      : OpConversionPattern<T>(typeConverter, ctx), namer(namer) {}
  using OpAdaptor = typename T::Adaptor;

  LogicalResult
  matchAndRewrite(T op, OpAdaptor adaptor,
                  ConversionPatternRewriter &rewriter) const override {
    HWConverter converter(this->getContext());
    SmallVector<std::string> inputs, outputs;
    rawPortNames(op, inputs, outputs);
    if (inputs.size() != adaptor.getOperands().size() ||
        outputs.size() != op->getNumResults())
      return rewriter.notifyMatchFailure(op, "no unit on raw wires for it");
    if (getUniqueName(op).empty())
      rewriter.modifyOpInPlace(op, [&] { namer.setName(op); });

    for (auto [name, oprd] : llvm::zip(inputs, adaptor.getOperands()))
      converter.addInput(name, oprd);
    converter.addClkAndRst(
        ((Operation *)op)->getParentOfType<hw::HWModuleOp>());
    for (auto [name, type] : llvm::zip(outputs, op->getResultTypes()))
      converter.addOutput(name, lowerType(type));
    hw::InstanceOp instOp = converter.convertToInstance(op, rewriter);
    return instOp ? success() : failure();
  }

private:
  NameAnalysis &namer;
};

/// Converts a Handshake-level instance operation to an equivalent HW-level one.
/// The module the instance references may already exist (an external module,
/// or a generated one converted before this instance was reached) or still be
/// a Handshake function; either way its ports are read off it. A memref
/// operand is the module's own memory IO handed down: the instance receives
/// the load data at the memref's position and its memory outputs drive the
/// module's, through the backedges the function's conversion left for them.
class ConvertInstance : public OpConversionPattern<handshake::InstanceOp> {
public:
  ConvertInstance(ChannelTypeConverter &typeConverter, MLIRContext *ctx,
                  LoweringState &lowerState)
      : OpConversionPattern<handshake::InstanceOp>(typeConverter, ctx),
        lowerState(lowerState) {}

  using OpAdaptor = typename handshake::InstanceOp::Adaptor;

  /// Always succeeds in replacing the matched operation with an equivalent
  /// HW instance operation.
  LogicalResult
  matchAndRewrite(handshake::InstanceOp instOp, OpAdaptor adaptor,
                  ConversionPatternRewriter &rewriter) const override;

private:
  /// Shared lowering state.
  LoweringState &lowerState;
};
} // namespace

LogicalResult
ConvertInstance::matchAndRewrite(handshake::InstanceOp instOp,
                                 OpAdaptor adaptor,
                                 ConversionPatternRewriter &rewriter) const {
  // A memref expands into one input, the load data, at the memref's own
  // position, so the operands line up with the callee's inputs as they are:
  // clk and rst last, the way getFuncPortInfo appends them. The value at a
  // memref's position is the module's load data input itself, taken from the
  // module's block: the memref argument was replaced by that input when the
  // function's block was moved in, and what the adaptor offers there is a
  // cast back to the memref type that nothing could resolve.
  SmallVector<Value> instOperands(adaptor.getOperands());
  hw::HWModuleOp parentModOp = instOp->getParentOfType<hw::HWModuleOp>();
  ModuleLoweringState &modState = lowerState.modState[parentModOp];
  auto memories = modState.instanceMemories.find(instOp.getOperation());
  if (memories != modState.instanceMemories.end())
    for (InstanceMemState &mem : memories->second)
      instOperands[mem.operandIdx] =
          parentModOp.getBodyBlock()->getArgument(mem.inputIdx);
  auto [clk, rst] = getClkAndRst(parentModOp);
  instOperands.push_back(clk);
  instOperands.push_back(rst);

  StringAttr instNameAttr = rewriter.getStringAttr(getUniqueName(instOp));
  FailureOr<CalleePorts> ports = getCalleePorts(instOp);
  if (failed(ports))
    return failure();
  if (instOperands.size() != ports->inputs.size())
    return instOp.emitOpError()
           << "has " << instOperands.size() - 2 << " operands but '"
           << instOp.getModule() << "' takes " << ports->inputs.size() - 2
           << " inputs";

  SmallVector<Type> resultTypes;
  SmallVector<Attribute> resultNames, argNames;
  for (auto &[name, type] : ports->outputs) {
    resultTypes.push_back(type);
    resultNames.push_back(name);
  }
  for (auto &[name, type] : ports->inputs)
    argNames.push_back(name);

  auto hwInstOp = hw::InstanceOp::create(
      rewriter, instOp.getLoc(), resultTypes, instNameAttr,
      FlatSymbolRefAttr::get(rewriter.getContext(), instOp.getModule()),
      instOperands, rewriter.getArrayAttr(argNames),
      rewriter.getArrayAttr(resultNames), rewriter.getArrayAttr({}),
      hw::InnerSymAttr{});

  // The callee's outputs past the function's own are its memory ports; the
  // ones for a memory this module hands down drive the module's outputs for
  // it.
  if (memories != modState.instanceMemories.end())
    for (InstanceMemState &mem : memories->second)
      for (auto [backedge, outIdx] :
           llvm::zip_equal(mem.backedges, mem.calleeOutputs))
        backedge.setValue(hwInstOp.getResult(outIdx));

  unsigned numResults = instOp.getNumResults();
  if (numResults > hwInstOp.getNumResults())
    return instOp.emitOpError()
           << "has " << numResults << " results but '" << instOp.getModule()
           << "' has " << hwInstOp.getNumResults() << " outputs";
  markKillDomain(instOp, hwInstOp);
  rewriter.replaceOp(instOp, hwInstOp.getResults().take_front(numResults));
  return success();
}

/// Returns the module's input ports.
static ArrayRef<hw::ModulePort> getModInputs(hw::HWModuleLike modOp) {
  if (modOp.getNumInputPorts() == 0) {
    // When there are no input ports, getPortIdForInputId(0) fails.
    return {};
  }

  return modOp.getHWModuleType().getPorts().slice(modOp.getPortIdForInputId(0),
                                                  modOp.getNumInputPorts());
}

/// Returns the module's output ports.
static ArrayRef<hw::ModulePort> getModOutputs(hw::HWModuleLike modOp) {
  if (modOp.getNumOutputPorts() == 0) {
    // When there are no output ports, getPortIdForOutputId(0) fails.
    return {};
  }

  return modOp.getHWModuleType().getPorts().slice(modOp.getPortIdForOutputId(0),
                                                  modOp.getNumOutputPorts());
}

namespace {

/// Records a mapping between a module's continuous range of output ports and
/// another module's continuous range of input ports. Ranges are identified by
/// their index and must have the same size.
struct IOMapping {
  /// Starting index in the source module's list of output ports.
  size_t srcIdx;
  /// Starting index in the destination module's list of inputs ports.
  size_t dstIdx;
  /// Range size.
  size_t size;

  /// Initialize all fields to 0.
  IOMapping() : srcIdx(0), dstIdx(0), size(0) {}

  /// Member-by-member constructor.
  IOMapping(size_t srcIdx, size_t dstIdx, size_t size)
      : srcIdx(srcIdx), dstIdx(dstIdx), size(size) {}
};

/// Helper class to allow for the creation of a "converter hardware module
/// instance" in between a hardware module's (the "wrapper") top-level IO ports
/// and a module instance (the "circuit") within it.
class ConverterBuilder {
public:
  /// IO mapping from circuit to the converter.
  IOMapping circuitToConverter;
  /// IO mapping from the converter to the wrapper.
  IOMapping converterToWrapper;
  /// IO mapping from the wrapper to the converter.
  IOMapping wrapperToConverter;
  /// IO mapping from the converter to the circuit.
  IOMapping converterToCircuit;

  ConverterBuilder() = default;

  /// Creates the converter builder from the external hardware module which
  /// instances of the converter will reference and the IO mappings between the
  /// converter and the circuit/wrapper.
  ConverterBuilder(hw::HWModuleExternOp converterModOp,
                   const IOMapping &circuitToConverter,
                   const IOMapping &converterToWrapper,
                   const IOMapping &wrapperToConverter,
                   const IOMapping &converterToCircuit)
      : circuitToConverter(circuitToConverter),
        converterToWrapper(converterToWrapper),
        wrapperToConverter(wrapperToConverter),
        converterToCircuit(converterToCircuit), converterModOp(converterModOp) {
  }

private:
  /// Slices the converter module's input ports according to the IO map.
  inline ArrayRef<hw::ModulePort> getSlicedInputs(IOMapping &map) {
    return getModInputs(converterModOp).slice(map.dstIdx, map.size);
  }

  /// Slices the converter module's output ports according to the IO map.
  inline ArrayRef<hw::ModulePort> getSlicedOutputs(IOMapping &map) {
    return getModOutputs(converterModOp).slice(map.srcIdx, map.size);
  }

public:
  /// Adds wrapper inputs that will connect to the converter instance to the
  /// module builder.
  void addWrapperInputs(ModuleBuilder &modBuilder, StringRef baseName) {
    wrapperToConverter.srcIdx = modBuilder.getNumInputs();
    for (const hw::ModulePort port : getSlicedInputs(wrapperToConverter))
      modBuilder.addInput(baseName + "_" + port.name.strref(), port.type);
  }

  /// Adds wrapper output that will originate from the converter instance to the
  /// module builder.
  void addWrapperOutputs(ModuleBuilder &modBuilder, StringRef baseName) {
    converterToWrapper.dstIdx = modBuilder.getNumOutputs();
    for (const hw::ModulePort port : getSlicedOutputs(converterToWrapper))
      modBuilder.addOutput(baseName + "_" + port.name.strref(), port.type);
  }

  /// Adds backedges matching the converter instance's outputs going to the
  /// wrapper to the vector.
  void addWrapperBackedges(BackedgeBuilder &edgeBuilder,
                           SmallVector<Value> &wrapperOutputs) {
    for (const hw::ModulePort port : getSlicedOutputs(converterToWrapper)) {
      wrapperBackedges.push_back(edgeBuilder.get(port.type));
      wrapperOutputs.push_back(wrapperBackedges.back());
    }
  }

  /// Adds backedges matching the converter instance's outputs going to the
  /// circuit to the vector.
  void addCircuitBackedges(BackedgeBuilder &edgeBuilder,
                           SmallVector<Value> &circuitOperands) {
    for (const hw::ModulePort port : getSlicedOutputs(converterToCircuit)) {
      circuitBackedges.push_back(edgeBuilder.get(port.type));
      circuitOperands.push_back(circuitBackedges.back());
    }
  }

public:
  /// Creates an instance of the wrapper between the module's top-level IO ports
  /// and the circuit instance within it. This resolves all internally created
  /// backedges. Returns the converter instance that was inserted.
  hw::InstanceOp createInstance(hw::HWModuleOp wrapperOp,
                                hw::InstanceOp circuitOp, StringRef memName,
                                OpBuilder &builder);

private:
  /// The external hardware module representing the converter.
  hw::HWModuleExternOp converterModOp;
  /// Backedges to the circuit instance's inputs.
  SmallVector<Backedge> circuitBackedges;
  /// Backedges to the wrapper module's outputs.
  SmallVector<Backedge> wrapperBackedges;
};

/// Converter builder between the "simplifier dual-port BRAM interface"
/// implemented by our RTL components and an actual dual-port BRAM interface.
class MemToBRAMConverter : public ConverterBuilder {
public:
  using ConverterBuilder::ConverterBuilder;

  /// RTL module's name (must match one in RTL configuration file).
  static constexpr llvm::StringLiteral HW_NAME = "mem_to_bram";

  /// Constructs from the hardware module that the circuit instance references,
  /// and the memory lowering state object representing the memory interface to
  /// convert.
  MemToBRAMConverter(hw::HWModuleOp circuitMod, const MemLoweringState &state,
                     OpBuilder &builder)
      : ConverterBuilder(buildExternalModule(circuitMod, state, builder),
                         IOMapping(state.outputIdx, 0, 5), IOMapping(0, 0, 8),
                         IOMapping(0, 5, 2),
                         IOMapping(8, state.inputIdx, 1)) {};

private:
  /// Creates, inserts, and returns the external harware module corresponding to
  /// the memory converter.
  hw::HWModuleExternOp buildExternalModule(hw::HWModuleOp circuitMod,
                                           const MemLoweringState &memState,
                                           OpBuilder &builder) const;
};

} // namespace

hw::InstanceOp ConverterBuilder::createInstance(hw::HWModuleOp wrapperOp,
                                                hw::InstanceOp circuitOp,
                                                StringRef memName,
                                                OpBuilder &builder) {
  SmallVector<Value> instOperands;

  // Assume that the converter's first inputs come from the wrapper circuit,
  // followed by the wrapper's inputs
  llvm::copy(circuitOp.getResults().slice(circuitToConverter.srcIdx,
                                          circuitToConverter.size),
             std::back_inserter(instOperands));
  llvm::copy(wrapperOp.getBodyBlock()->getArguments().slice(
                 wrapperToConverter.srcIdx, wrapperToConverter.size),
             std::back_inserter(instOperands));

  // Create an instance of the converter
  StringAttr name = builder.getStringAttr("mem_to_bram_converter_" + memName);
  builder.setInsertionPoint(circuitOp);
  hw::InstanceOp converterInstOp = hw::InstanceOp::create(
      builder, circuitOp.getLoc(), converterModOp, name, instOperands);

  // Resolve backedges in the wrapped circuit operands and in the wrapper's
  // outputs
  ValueRange results = converterInstOp->getResults();
  for (auto [backedge, res] :
       llvm::zip(circuitBackedges, results.slice(converterToCircuit.srcIdx,
                                                 converterToCircuit.size)))
    backedge.setValue(res);
  for (auto [backedge, res] :
       llvm::zip(wrapperBackedges, results.slice(converterToWrapper.srcIdx,
                                                 converterToWrapper.size)))
    backedge.setValue(res);

  return converterInstOp;
}

hw::HWModuleExternOp
MemToBRAMConverter::buildExternalModule(hw::HWModuleOp circuitMod,
                                        const MemLoweringState &memState,
                                        OpBuilder &builder) const {
  std::string extModName =
      HW_NAME.str() + "_" +
      std::to_string(memState.dataType.getIntOrFloatBitWidth()) + "_" +
      std::to_string(memState.ports.addrWidth);
  mlir::ModuleOp topModOp = circuitMod->getParentOfType<mlir::ModuleOp>();
  hw::HWModuleExternOp extModOp = findExternMod(topModOp, extModName);

  if (extModOp)
    return extModOp;

  // The external module does not yet exist, create it
  MLIRContext *ctx = builder.getContext();
  ModuleBuilder modBuilder(ctx);
  Type i1Type = IntegerType::get(ctx, 1);
  Type addrType = IntegerType::get(ctx, memState.ports.addrWidth);

  // Inputs from wrapped circuit
  modBuilder.addInput("loadEn", i1Type);
  modBuilder.addInput("loadAddr", addrType);
  modBuilder.addInput("storeEn", i1Type);
  modBuilder.addInput("storeAddr", addrType);
  modBuilder.addInput("storeData", memState.dataType);

  // Outputs to wrapper
  modBuilder.addOutput("ce0", i1Type);
  modBuilder.addOutput("we0", i1Type);
  modBuilder.addOutput("address0", addrType);
  modBuilder.addOutput("dout0", memState.dataType);
  modBuilder.addOutput("ce1", i1Type);
  modBuilder.addOutput("we1", i1Type);
  modBuilder.addOutput("address1", addrType);
  modBuilder.addOutput("dout1", memState.dataType);

  // Inputs from wrapper
  modBuilder.addInput("din0", memState.dataType);
  modBuilder.addInput("din1", memState.dataType);

  // Outputs to wrapped circuit
  modBuilder.addOutput("loadData", memState.dataType);

  builder.setInsertionPointToEnd(topModOp.getBody());
  StringAttr modNameAttr = builder.getStringAttr(extModName);
  extModOp = hw::HWModuleExternOp::create(
      builder, circuitMod->getLoc(), modNameAttr, modBuilder.getPortInfo());

  extModOp->setAttr(RTL_NAME_ATTR_NAME, StringAttr::get(ctx, HW_NAME));
  SmallVector<NamedAttribute> parameters;
  Type i32 = IntegerType::get(ctx, 32, IntegerType::Unsigned);
  parameters.emplace_back(
      StringAttr::get(ctx, "DATA_WIDTH"),
      IntegerAttr::get(i32, memState.dataType.getIntOrFloatBitWidth()));
  parameters.emplace_back(StringAttr::get(ctx, "ADDR_WIDTH"),
                          IntegerAttr::get(i32, memState.ports.addrWidth));
  extModOp->setAttr(RTL_PARAMETERS_ATTR_NAME,
                    DictionaryAttr::get(ctx, parameters));
  return extModOp;
}

/// Creates and returns an empty wrapper module. When the function returns,
/// `memConverters `associates each memory interface in the wrapped circuit to a
/// builder for their respective converter; in addition, backedges for the
/// future wrapped circuit results going directly to the wrapper (without
/// passing through a converter) are stored along their corresponding result
/// index inside the `circuitBackedges` vector.
static hw::HWModuleOp createEmptyWrapperMod(
    hw::HWModuleOp circuitOp, LoweringState &state, OpBuilder &builder,
    llvm::MapVector<const MemLoweringState *, ConverterBuilder> &memConverters,
    SmallVector<std::pair<size_t, Backedge>> &circuitBackedges) {

  ModuleLoweringState &modState = state.modState[circuitOp];
  MLIRContext *ctx = builder.getContext();
  ModuleBuilder wrapperBuilder(ctx);

  DenseMap<size_t, const MemLoweringState *> inputToMem, outputToMem;
  for (const auto &[_, memState] : modState.memInterfaces) {
    if (!memState.connectsToCircuit())
      continue;
    inputToMem[memState.inputIdx] = &memState;
    outputToMem[memState.outputIdx] = &memState;
    memConverters[&memState] = MemToBRAMConverter(circuitOp, memState, builder);
  }

  // Create input ports for the wrapper; we need to identify the inputs which
  // map to internal memory interfaces and replace them with an interface for a
  // dual-port BRAM
  ArrayRef<hw::ModulePort> inputPorts = getModInputs(circuitOp);
  for (size_t i = 0, e = inputPorts.size(); i < e;) {
    hw::ModulePort port = inputPorts[i];
    if (auto it = inputToMem.find(i); it != inputToMem.end()) {
      // Beginning of internal mem interface, replace with IO for dual-port BRAM
      const MemLoweringState *memState = it->second;
      ConverterBuilder &converter = memConverters.find(memState)->second;
      converter.addWrapperInputs(wrapperBuilder, memState->name);
      i += memState->numInputs;
    } else {
      // This is a regular argument, just forward it
      wrapperBuilder.addInput(port.name.strref(), port.type);
      ++i;
    }
  }

  // Same as above, but for the wrapper's outputs
  ArrayRef<hw::ModulePort> outputPorts = getModOutputs(circuitOp);
  DenseMap<size_t, ConverterBuilder *> wrapperOutputToMem;
  for (size_t i = 0, e = outputPorts.size(); i < e;) {
    hw::ModulePort port = outputPorts[i];
    if (auto it = outputToMem.find(i); it != outputToMem.end()) {
      // Beginning of internal mem interface, replace with IO for dual-port BRAM
      const MemLoweringState *memState = it->second;
      ConverterBuilder &converter = memConverters.find(memState)->second;
      wrapperOutputToMem[wrapperBuilder.getNumOutputs()] = &converter;
      converter.addWrapperOutputs(wrapperBuilder, memState->name);
      i += memState->numOutputs;
    } else {
      // This is a regular result, just forward it
      wrapperBuilder.addOutput(port.name.strref(), port.type);
      ++i;
    }
  }

  // Create the wrapper
  builder.setInsertionPointToEnd(state.modOp.getBody());
  hw::HWModuleOp wrapperOp = hw::HWModuleOp::create(
      builder, circuitOp.getLoc(),
      StringAttr::get(ctx, circuitOp.getSymName() + "_wrapper"),
      wrapperBuilder.getPortInfo());
  builder.setInsertionPointToStart(wrapperOp.getBodyBlock());

  // Create backedges for all of the wrapper module's outputs
  SmallVector<Value> modOutputs;
  ArrayRef<hw::ModulePort> wrapperOutputs = getModOutputs(wrapperOp);
  for (size_t i = 0, e = wrapperOutputs.size(); i < e;) {
    hw::ModulePort port = wrapperOutputs[i];
    if (auto it = wrapperOutputToMem.find(i); it != wrapperOutputToMem.end()) {
      // This is the beginning of memory interface outputs that will eventually
      // come from a converter
      it->second->addWrapperBackedges(state.edgeBuilder, modOutputs);
      i += it->second->converterToWrapper.size;
    } else {
      // This is a regular result that will come directly from the wrapped
      // circuit
      circuitBackedges.push_back({i, state.edgeBuilder.get(port.type)});
      modOutputs.push_back(circuitBackedges.back().second);
      i += 1;
    }
  }

  Operation *outputOp = wrapperOp.getBodyBlock()->getTerminator();
  outputOp->setOperands(modOutputs);
  return wrapperOp;
}

/// Creates a wrapper module made up of the hardware module that resulted from
/// Handshake lowering and of memory converters sitting between the latter's
/// memory interfaces and "standard memory interfaces" exposed by the wrapper's
/// module.
static void createWrapper(hw::HWModuleOp circuitOp, LoweringState &state,
                          OpBuilder &builder) {

  llvm::MapVector<const MemLoweringState *, ConverterBuilder> memConverters;
  SmallVector<std::pair<size_t, Backedge>> circuitBackedges;
  hw::HWModuleOp wrapperOp = createEmptyWrapperMod(
      circuitOp, state, builder, memConverters, circuitBackedges);
  builder.setInsertionPointToStart(wrapperOp.getBodyBlock());

  // Operands for the circuit instance inside the wrapper
  SmallVector<Value> circuitOperands;

  DenseMap<size_t, ConverterBuilder *> wrapperInputToConv;
  for (auto &[_, converter] : memConverters)
    wrapperInputToConv[converter.wrapperToConverter.srcIdx] = &converter;

  ArrayRef<BlockArgument> wrapperArgs = wrapperOp.getBody().getArguments();
  for (size_t i = 0, e = wrapperArgs.size(); i < e;) {
    if (auto it = wrapperInputToConv.find(i); it != wrapperInputToConv.end()) {
      ConverterBuilder *converter = it->second;
      converter->addCircuitBackedges(state.edgeBuilder, circuitOperands);
      i += converter->wrapperToConverter.size;
    } else {
      // Argument, just forward it to the operands
      circuitOperands.push_back(wrapperArgs[i]);
      ++i;
    }
  }

  // Create the wrapped circuit instance inside the wrapper
  hw::InstanceOp circuitInstOp = hw::InstanceOp::create(
      builder, circuitOp.getLoc(), circuitOp,
      builder.getStringAttr(circuitOp.getSymName() + "_wrapped"),
      circuitOperands);

  // Instantiate the memory interface converters inside the wrapper module,
  // which also resolved all backedges meant to originate from the converter
  for (auto &[memState, converter] : memConverters)
    converter.createInstance(wrapperOp, circuitInstOp, memState->name, builder);

  // Resolve backedges coming from the circuit to the wrapper's outputs
  for (auto [resIdx, backedge] : circuitBackedges)
    backedge.setValue(circuitInstOp.getResult(resIdx));
}

//===----------------------------------------------------------------------===//
// II instrumentation (--lower-handshake-to-hw=instrument-ii)
//===----------------------------------------------------------------------===//

namespace {
/// Describes the 'ii_monitor' instance to insert for one detected loop. All
/// references to the circuit are by name/index so that they remain valid
/// after the Handshake operations have been lowered to HW instances (instance
/// names and result orders are preserved during lowering).
struct IIMonitorSpec {
  /// Name of the loop header (a control merge) instance; used only to name the
  /// monitor instance.
  std::string loopName;
  /// Name/result index of the instances producing the select channels of the
  /// loop's header muxes (see 'getHeaderMuxSelects'); the only channels the
  /// monitor observes.
  SmallVector<std::pair<std::string, unsigned>> selChannels;
  /// The select values that mark the first iteration of an activation: the
  /// indices of the header control merge's inputs that are fed from outside
  /// the loop.
  SmallVector<unsigned> initSelects;
  /// Nesting depth of the loop (1 for a top-level loop, 2 for a loop nested
  /// one level deep, ...).
  unsigned loopDepth;
  /// Deepest nesting depth reachable from this loop through its own
  /// descendants (equal to 'loopDepth' when the loop is innermost).
  unsigned loopMaxDepth;
};
} // namespace

/// Collects the *select channels* of the loop's header muxes: for every mux
/// fired by the loop header's control merge, the channel consumed as its
/// select operand.
///
/// Such a mux carries a value from one iteration of the loop to the next: its
/// select is the merge's index output (through whatever forks and buffers the
/// fan-out inserted), so per iteration it consumes one select token together
/// with one data token -- the initial value from outside the loop on an
/// activation's first iteration, the value the previous iteration fed back on
/// every later one.
///
/// The select channel is the one channel that observes its mux's part of the
/// loop exactly:
///   * it is consumed the very cycle the mux fires (the mux joins it with the
///     selected data operand before its internal output buffer), so its fires
///     mark the moments the loop takes in its iterations' values, and the
///     interval between two consecutive fires is an iteration-to-iteration
///     initiation interval as this mux experienced it.
///     The loop's control network could tell none of this: it forms a much
///     shorter cycle of its own and runs ahead of the data until buffers fill
///     up, which on a loop of a few iterations is the whole activation;
///   * its value is the merge's choice, so it tells an activation's first
///     iteration apart from the rest.
///   * it fires exactly once per iteration, so counting its tokens counts the
///     loop's iterations.
///
/// The muxes are found by walking the fan-out of the merge's index forward
/// through forks and buffers.
static SmallVector<OpResult>
getHeaderMuxSelects(handshake::ControlMergeOp cmergeOp) {
  SmallVector<OpResult> channels;
  SmallVector<OpResult> worklist{cast<OpResult>(cmergeOp.getIndex())};
  while (!worklist.empty()) {
    OpResult channel = worklist.pop_back_val();
    for (Operation *user : channel.getUsers()) {
      if (isa<handshake::ForkOp, handshake::LazyForkOp, handshake::BufferOp>(
              user)) {
        for (OpResult res : user->getResults())
          worklist.push_back(res);
      } else if (auto muxOp = dyn_cast<handshake::MuxOp>(user)) {
        if (muxOp.getSelectOperand() == channel)
          channels.push_back(channel);
      }
    }
  }
  return channels;
}

/// Returns one monitor specification per loop of 'controlNetwork' whose header
/// is a control merge and that carries at least one value from one iteration to
/// the next. Loops with irregular control flow (no control merge header, no
/// entry, no back-edge) are silently skipped, as is a loop that carries
/// nothing: it has no recurrence to measure an II on and no channel to count
/// its iterations by.
///
/// A loop is observed exclusively through the select channels of its header
/// muxes (see 'getHeaderMuxSelects'): the monitor reports each iteration as
/// the slowest of them consumes it. Which select values mark the start of an
/// activation is determined here, from the control merge: they are the
/// indices of its inputs fed from outside the loop.
static SmallVector<IIMonitorSpec>
detectIIMonitors(ControlNetworkAnalysis &controlNetwork) {
  SmallVector<IIMonitorSpec> specs;
  for (ControlLoop *loop : controlNetwork.getLoopsInPreorder()) {
    // The loop header on the control network is the control merge that passes
    // exactly one token per iteration; its inputs distinguish an activation
    // from outside the loop from one along the back-edge.
    auto cmergeOp = dyn_cast_if_present<handshake::ControlMergeOp>(
        loop->getHeader()->getOp());
    if (!cmergeOp)
      continue;

    // The indices of the merge inputs fed from outside the loop: the select
    // values marking an activation's first iteration.
    SmallVector<unsigned> initSelects;
    bool hasBackedge = false;
    for (auto [idx, operand] : llvm::enumerate(cmergeOp.getDataOperands())) {
      ControlNode *defNode = nullptr;
      if (auto opRes = dyn_cast<OpResult>(operand))
        defNode = controlNetwork.getNode(opRes.getOwner());
      if (defNode && loop->contains(defNode))
        hasBackedge = true;
      else
        initSelects.push_back(idx);
    }
    if (initSelects.empty() || !hasBackedge)
      continue;

    SmallVector<std::pair<std::string, unsigned>> selChannels;
    for (OpResult channel : getHeaderMuxSelects(cmergeOp))
      selChannels.emplace_back(getUniqueName(channel.getOwner()).str(),
                               channel.getResultNumber());
    if (selChannels.empty())
      continue;

    specs.push_back({getUniqueName(cmergeOp).str(), std::move(selChannels),
                     std::move(initSelects), loop->getLoopDepth(),
                     loop->getMaxLoopDepth()});
  }
  return specs;
}

/// Creates the external HW module for the 'ii_monitor' of one loop.
static hw::HWModuleExternOp
createIIMonitorExtern(ModuleOp topModOp, OpBuilder &builder, StringRef name,
                      const IIMonitorSpec &spec, ArrayRef<Type> selTypes) {
  MLIRContext *ctx = builder.getContext();
  ModuleBuilder modBuilder(ctx);
  for (auto [idx, type] : llvm::enumerate(selTypes))
    modBuilder.addInput("sel" + std::to_string(idx), type);
  modBuilder.addClkAndRst();
  hw::ModulePortInfo ports = modBuilder.getPortInfo();

  OpBuilder::InsertionGuard guard(builder);
  builder.setInsertionPointToEnd(topModOp.getBody());
  auto extOp = hw::HWModuleExternOp::create(builder, builder.getUnknownLoc(),
                                            builder.getStringAttr(name), ports);

  // The select values marking an activation's first iteration, as a list
  // literal for the unit generator.
  std::string initSelects;
  llvm::raw_string_ostream os(initSelects);
  os << '[';
  llvm::interleaveComma(spec.initSelects, os);
  os << ']';

  // Annotate with the RTL name and parameters so the backend can instantiate
  // the monitor through the unit-generation logic.
  Type ui32 = IntegerType::get(ctx, 32, IntegerType::Unsigned);
  extOp->setAttr(RTL_NAME_ATTR_NAME, builder.getStringAttr("ii_monitor"));
  extOp->setAttr(
      RTL_PARAMETERS_ATTR_NAME,
      builder.getDictionaryAttr(
          {builder.getNamedAttr("LOOP_DEPTH",
                                IntegerAttr::get(ui32, spec.loopDepth)),
           builder.getNamedAttr("LOOP_MAX_DEPTH",
                                IntegerAttr::get(ui32, spec.loopMaxDepth)),
           builder.getNamedAttr("INIT_SELECTS",
                                builder.getStringAttr(initSelects))}));
  return extOp;
}

/// Inserts the 'ii_monitor' instances described by 'specs' into the lowered
/// circuit module 'hwModOp'.
static void insertIIMonitors(hw::HWModuleOp hwModOp,
                             ArrayRef<IIMonitorSpec> specs,
                             OpBuilder &builder) {
  if (specs.empty())
    return;

  // Map instance names to instances for quick lookup of the channels to
  // observe.
  llvm::StringMap<hw::InstanceOp> byName;
  for (auto instOp : hwModOp.getOps<hw::InstanceOp>())
    byName[instOp.getInstanceName()] = instOp;

  auto topModOp = hwModOp->getParentOfType<mlir::ModuleOp>();
  auto [clkVal, rstVal] = getClkAndRst(hwModOp);

  // Insert the monitors right before the module's terminator.
  OpBuilder::InsertionGuard guard(builder);
  builder.setInsertionPoint(hwModOp.getBodyBlock()->getTerminator());

  for (const IIMonitorSpec &spec : specs) {
    // A select channel whose instance cannot be found is dropped rather than
    // failing the whole monitor: the loop is still measurable, only from one
    // recurrence less.
    SmallVector<Value> selVals;
    for (const auto &[name, resultIdx] : spec.selChannels) {
      auto it = byName.find(name);
      if (it != byName.end())
        selVals.push_back(it->second->getResult(resultIdx));
    }
    if (selVals.empty())
      continue;

    SmallVector<Type> selTypes;
    for (Value val : selVals)
      selTypes.push_back(val.getType());

    std::string name = "ii_monitor_" + spec.loopName;
    hw::HWModuleExternOp extOp =
        createIIMonitorExtern(topModOp, builder, name, spec, selTypes);

    SmallVector<Value> operands(selVals);
    operands.append({clkVal, rstVal});
    hw::InstanceOp::create(builder, hwModOp.getLoc(), extOp,
                           builder.getStringAttr(name), operands);
  }
}

/// THE BOUNDARY OF A KILL DOMAIN (`handshake.commit`), before the lowering
/// rewires its resets. A unit put on a channel between units of a domain
/// after they were marked -- a buffer the placer placed, a fork
/// materialization added -- holds the domain's tokens and is reset with it:
/// it joins the domain, whatever it is (a memory interface, a commit, a
/// stand-in or an end never do). The domain must then be closed where its
/// reset would show: a channel out of it goes to a unit of the domain, to a
/// `stand_in` on its commits' kills (the producer's result), or into a load of
/// the domain as its address; a load's word goes only into the domain, and
/// its address comes only from it, and its address goes only to a memory
/// controller. What goes INTO a domain is not checked
/// here: a reset unit drops what it took, and whether that is invisible --
/// the unit writes nothing, pops and pushes nothing -- is the producer's
/// promise, not something a lowering can see. A unit is in a domain only if
/// its kind is one the closure knows: one whose reset is synchronous, or one
/// that holds nothing. Any other kind, marked or joined, is refused.
///
/// A domain may have several commits (`wireKillDomains` ORs their kills),
/// and has at least one: a unit of a domain no commit names has no reset to
/// take. A commit's domain has a unit or a stand-in, or its kill would reset
/// nothing. A stand-in takes the kills of all the commits of one domain, the
/// one its producer is in: a commit it left out would reset the producer
/// with no zero owed. That the rounds of a domain never overlap -- a round of
/// the domain starts only after the previous commit of the domain has killed,
/// at its transfer or, with `kill_at_valid`, in its token's first valid cycle
/// -- is the producer's promise too (`handshake.commit`).
static LogicalResult closeKillDomains(handshake::FuncOp funcOp) {
  auto domainOf = [](Operation *op) -> std::optional<uint64_t> {
    if (auto attr = op->getAttrOfType<IntegerAttr>(handshake::KILL_DOMAIN_ATTR))
      return attr.getValue().getZExtValue();
    return std::nullopt;
  };
  auto isChannel = [](Value v) {
    return isa<handshake::ChannelType, handshake::ControlType>(v.getType());
  };
  // The domain a stand-in answers for: its commits', when every kill it takes
  // is a commit's and the commits name one domain.
  auto standInDomain =
      [](handshake::StandInOp standIn) -> std::optional<uint64_t> {
    std::optional<uint64_t> domain;
    for (Value kill : standIn.getKills()) {
      auto commit = kill.getDefiningOp<handshake::CommitOp>();
      if (!commit || (domain && *domain != commit.getDomain()))
        return std::nullopt;
      domain = commit.getDomain();
    }
    return domain;
  };
  // What a unit of domain N may receive from (a unit of N, a load of N's
  // word) and hand on to (a unit of N, N's stand-in's input, N's load's
  // address).
  auto fromInside = [&](Value v, uint64_t n) {
    Operation *def = v.getDefiningOp();
    if (!def || domainOf(def) != n)
      return false;
    if (auto load = dyn_cast<handshake::LoadOp>(def))
      return v == load.getDataResult();
    return true;
  };
  auto intoInside = [&](OpOperand &use, uint64_t n) {
    Operation *user = use.getOwner();
    if (auto standIn = dyn_cast<handshake::StandInOp>(user))
      return use.getOperandNumber() == 0 && standInDomain(standIn) == n;
    if (domainOf(user) != n)
      return false;
    if (auto load = dyn_cast<handshake::LoadOp>(user))
      return use.get() == load.getAddress();
    return true;
  };
  auto mayJoin = [](Operation *op) {
    return !isa<handshake::MemoryOpInterface, handshake::LoadOp,
                handshake::StoreOp, handshake::CommitOp, handshake::StandInOp,
                handshake::EndOp>(op);
  };

  // What a commit's kill does to a unit of its domain. A unit that holds
  // something is reset by it, and its reset must be synchronous: a reset made
  // by logic glitches, and a unit that takes it asynchronously would take the
  // glitches too. A unit that holds nothing has nothing to reset. Every other
  // kind -- one with an asynchronous reset (ndwire, the speculation units), a
  // formal one, or one this list does not know -- is refused in a domain
  // rather than left with the module's reset beside units that lose theirs.
  enum class KillReset { State, Nothing, Unknown };
  auto killResetOf = [](Operation *op) {
    if (isa<handshake::BufferOp, handshake::ForkOp, handshake::SplitOp,
            handshake::MergeOp, handshake::MuxOp, handshake::ControlMergeOp,
            handshake::InitOp, handshake::InstanceOp, handshake::SelectOp,
            handshake::FirstOp, handshake::PriorityOp, handshake::RaceOp,
            handshake::QueueOp>(op))
      return KillReset::State;
    // A pipelined operator: its stages are Dynamatic's delay buffer, reset
    // synchronously.
    if (auto latency = dyn_cast<handshake::LatencyInterface>(op)) {
      FailureOr<unsigned> cycles = latency.getLatency();
      if (failed(cycles) || *cycles > 0)
        return KillReset::State;
    }
    if (isa<handshake::ArithOpInterface, handshake::SinkOp, handshake::SourceOp,
            handshake::JoinOp, handshake::ConcatOp, handshake::LazyForkOp,
            handshake::BranchOp, handshake::ConditionalBranchOp,
            handshake::BlockerOp, handshake::NotIOp, handshake::BundleOp,
            handshake::UnbundleOp>(op))
      return KillReset::Nothing;
    return KillReset::Unknown;
  };
  auto refuseKillReset = [](Operation *op, uint64_t n,
                            bool joined) -> LogicalResult {
    return op->emitError()
           << (joined ? "joins kill domain " : "is marked with kill domain ")
           << n << (joined ? ", sitting between units of it" : "")
           << ", and a '" << op->getName()
           << "' is no unit a commit's kill may reset: a unit of a domain "
              "holds nothing or is reset synchronously (a reset made by logic "
              "glitches), and the closure knows no such reset of it";
  };

  // Never in a domain, whatever marks it: the commit is the domain's kill, a
  // stand-in answers for the domain from outside it, a store's write cannot
  // be taken back, a memory interface serves what is outside the domain as
  // well, and the function's outputs leave every domain. (A load is in one
  // as a load: it drops what it owes, see below.)
  WalkResult marks = funcOp.walk([&](Operation *op) -> WalkResult {
    std::optional<uint64_t> n = domainOf(op);
    if (!n || op == funcOp)
      return WalkResult::advance();
    StringRef why;
    if (isa<handshake::CommitOp>(op))
      why = "it is the kill of a domain, not a unit of one";
    else if (isa<handshake::StandInOp>(op))
      why = "it answers for a domain from outside it, its reset the "
            "module's";
    else if (isa<handshake::StoreOp>(op))
      why = "a write it made cannot be taken back";
    else if (isa<handshake::MemoryOpInterface>(op))
      why = "it serves units outside the domain as well";
    else if (isa<handshake::EndOp>(op))
      why = "the function's outputs leave every domain";
    if (!why.empty())
      return op->emitError()
             << "is marked with kill domain " << *n << ", and a '"
             << op->getName() << "' is never in one: " << why;
    if (!isa<handshake::LoadOp>(op) && killResetOf(op) == KillReset::Unknown)
      return refuseKillReset(op, *n, /*joined=*/false);
    return WalkResult::advance();
  });
  if (marks.wasInterrupted())
    return failure();

  // Each domain's commits, in the function's order: a stand-in of the domain
  // takes the kill of every one of them.
  llvm::MapVector<uint64_t, SmallVector<handshake::CommitOp>> commitsOf;
  funcOp.walk([&](handshake::CommitOp commit) {
    commitsOf[commit.getDomain()].push_back(commit);
  });

  // A decision stops a domain through ONE commit. Commits in series on one
  // channel are wires that see one transfer: two of one domain there end one
  // round with two kills, the second redundant, and a stand-in on both would
  // see two kills high in a cycle that ends one round.
  WalkResult series =
      funcOp.walk([&](handshake::CommitOp commit) -> WalkResult {
        llvm::SmallPtrSet<Operation *, 4> seen;
        for (auto prev = commit.getIns().getDefiningOp<handshake::CommitOp>();
             prev && seen.insert(prev).second;
             prev = prev.getIns().getDefiningOp<handshake::CommitOp>()) {
          if (prev.getDomain() != commit.getDomain())
            continue;
          InFlightDiagnostic diag =
              commit.emitError()
              << "is a commit of kill domain " << commit.getDomain()
              << " in series after another commit of it: the two see one "
                 "transfer and end one round, so one of them is all the "
                 "decision needs";
          diag.attachNote(prev.getLoc())
              << "the commit of kill domain " << commit.getDomain()
              << " before it on the channel";
          return diag;
        }
        return WalkResult::advance();
      });
  if (series.wasInterrupted())
    return failure();

  // A stand-in answers for the domain whose commits' kills it takes: every
  // kill a commit's, the commits of one domain, each once, and every commit
  // of that domain. A commit whose kill it does not take resets its producer
  // and owes nothing here, so the round that commit ends gets no token from
  // it.
  WalkResult kills =
      funcOp.walk([&](handshake::StandInOp standIn) -> WalkResult {
        std::optional<uint64_t> first;
        // Each commit whose kill it takes, and the index it takes it at.
        llvm::SmallDenseMap<Operation *, unsigned, 4> taken;
        for (auto [idx, kill] : llvm::enumerate(standIn.getKills())) {
          auto commit = kill.getDefiningOp<handshake::CommitOp>();
          if (!commit)
            return standIn.emitError()
                   << "stands in for a producer, and its kill #" << idx
                   << " is no commit's: a stand-in answers for the domain "
                      "whose commits' kills it takes";
          if (first && *first != commit.getDomain())
            return standIn.emitError()
                   << "stands in for kill domain " << *first
                   << " (its kill #0 is a commit's of it), and its kill #"
                   << idx << " is kill domain " << commit.getDomain()
                   << "'s: a stand-in answers for one domain, its producer's";
          first = commit.getDomain();
          auto [at, fresh] = taken.try_emplace(commit, idx);
          if (!fresh)
            return standIn.emitError()
                   << "stands in for kill domain " << *first
                   << " and takes one commit's kill twice (#" << at->second
                   << " and #" << idx
                   << "): a commit's kill ends one round, so a stand-in "
                      "takes each kill once";
        }
        // (At least one kill: the op's verifier.)
        assert(first && "a stand-in with no kill");
        const SmallVector<handshake::CommitOp> &all = commitsOf[*first];
        if (taken.size() == all.size())
          return WalkResult::advance();
        InFlightDiagnostic diag =
            standIn.emitError()
            << "stands in for kill domain " << *first << " and takes the kills "
            << "of " << taken.size() << " of its " << all.size()
            << " commits: the kill of one it does not take resets its "
               "producer with no zero owed here, and the round's reader waits "
               "for ever; a stand-in takes the kill of every commit of its "
               "domain";
        for (handshake::CommitOp commit : all)
          if (!taken.contains(commit))
            diag.attachNote(commit.getLoc())
                << "a commit of kill domain " << *first
                << " whose kill the stand-in does not take";
        return diag;
      });
  if (kills.wasInterrupted())
    return failure();

  // Joining: the units between units of domain N -- reached from it along
  // channels, every channel of each coming from N or from another of them
  // and going to N or to another of them -- the largest such set, so that a
  // chain the lowering left there (an address narrowed, unbundled into wires
  // and bundled back) joins as a whole.
  Builder builder(funcOp.getContext());
  DenseMap<Operation *, uint64_t> candidate;
  SmallVector<std::pair<Operation *, uint64_t>> work;
  funcOp.walk([&](Operation *op) {
    if (std::optional<uint64_t> n = domainOf(op))
      work.push_back({op, *n});
  });
  while (!work.empty()) {
    auto [op, n] = work.pop_back_val();
    for (Value out : op->getResults()) {
      if (!isChannel(out))
        continue;
      if (auto load = dyn_cast<handshake::LoadOp>(op);
          load && out != load.getDataResult())
        continue;
      for (Operation *user : out.getUsers())
        if (!domainOf(user) && mayJoin(user) &&
            candidate.try_emplace(user, n).second)
          work.push_back({user, n});
    }
  }
  auto inside = [&](Operation *op, uint64_t n) {
    auto it = candidate.find(op);
    return domainOf(op) == n || (it != candidate.end() && it->second == n);
  };
  // Why a unit reached from a domain was left out of it: the channel that
  // disqualified it, for the error on the unit of the domain that hands it a
  // channel.
  DenseMap<Operation *, std::string> leftOut;
  for (bool changed = true; changed;) {
    changed = false;
    SmallVector<std::pair<Operation *, std::string>> out;
    for (auto [op, n] : candidate) {
      std::optional<std::string> why;
      for (Value in : op->getOperands()) {
        if (!isChannel(in))
          continue;
        Operation *def = in.getDefiningOp();
        if (!def) {
          why = "it takes a channel from an argument of the function";
          break;
        }
        if (!(fromInside(in, n) || inside(def, n))) {
          why = ("it takes a channel from '" + def->getName().getStringRef() +
                 "'")
                    .str();
          break;
        }
      }
      for (Value res : op->getResults())
        if (!why && isChannel(res))
          for (OpOperand &use : res.getUses())
            if (!intoInside(use, n) && !inside(use.getOwner(), n)) {
              why = ("it hands a channel to '" +
                     use.getOwner()->getName().getStringRef() + "'")
                        .str();
              break;
            }
      if (why)
        out.push_back({op, *why});
    }
    for (auto &[op, why] : out) {
      candidate.erase(op);
      leftOut[op] = why;
    }
    changed = !out.empty();
  }
  auto whyOutside = [&](Operation *op) -> std::string {
    auto it = leftOut.find(op);
    if (it == leftOut.end())
      return "";
    return " (which joins no domain: " + it->second + ")";
  };
  // Joined, a unit that holds something is reset with the domain; one that
  // holds nothing (a sink, a wire, a join, combinational logic) has nothing
  // to reset, and keeps the module's reset -- and the backends that model the
  // reset as an input need no reset model of it. A unit of a kind the
  // closure does not know is refused (`killResetOf`).
  WalkResult joined = funcOp.walk([&](Operation *op) -> WalkResult {
    auto it = candidate.find(op);
    if (it == candidate.end())
      return WalkResult::advance();
    switch (killResetOf(op)) {
    case KillReset::State:
      op->setAttr(handshake::KILL_DOMAIN_ATTR,
                  builder.getUI32IntegerAttr(it->second));
      return WalkResult::advance();
    case KillReset::Nothing:
      return WalkResult::advance();
    case KillReset::Unknown:
      return refuseKillReset(op, it->second, /*joined=*/true);
    }
    llvm_unreachable("unknown kill reset");
  });
  if (joined.wasInterrupted())
    return failure();

  // Closed: nothing of a domain shows outside it.
  WalkResult result = funcOp.walk([&](Operation *op) -> WalkResult {
    std::optional<uint64_t> n = domainOf(op);
    if (auto standIn = dyn_cast<handshake::StandInOp>(op)) {
      // (Its kills name one domain: checked before the closure.)
      uint64_t m = *standInDomain(standIn);
      Operation *insDef = standIn.getIns().getDefiningOp();
      if (!fromInside(standIn.getIns(), m) && !(insDef && inside(insDef, m)))
        return standIn.emitError()
               << "stands in for kill domain " << m
               << ", and its input does not come from a unit of it"
               << (insDef ? whyOutside(insDef) : "")
               << ": a token the domain's reset cannot take back would be "
                  "taken for the round's";
      return WalkResult::advance();
    }
    if (!n || op == funcOp)
      return WalkResult::advance();
    if (auto load = dyn_cast<handshake::LoadOp>(op)) {
      Operation *addrDef = load.getAddress().getDefiningOp();
      if (!fromInside(load.getAddress(), *n) &&
          !(addrDef && inside(addrDef, *n)))
        return load.emitError()
               << "drops on kill domain " << *n
               << "'s kill, and its address does not come from a unit of it"
               << (addrDef ? whyOutside(addrDef) : "")
               << ": it would count an address it is not owed for";
      // The drop counter's two bits count what a memory controller can owe a
      // load port (the load's address slot, the controller's word register
      // for the port, the load's word slot); an interface with a queue of its
      // own (an LSQ), or any unit in between, can hold more, and the count
      // would wrap.
      for (OpOperand &use : load.getAddressResult().getUses())
        if (!isa<handshake::MemoryControllerOp>(use.getOwner()))
          return load.emitError()
                 << "drops on kill domain " << *n << "'s kill, and its "
                 << "address goes to '" << use.getOwner()->getName()
                 << "': only a memory controller bounds what the load can owe "
                    "(3, the range of its drop counter)";
      for (OpOperand &use : load.getDataResult().getUses())
        if (!intoInside(use, *n) && !inside(use.getOwner(), *n))
          return load.emitError()
                 << "drops on kill domain " << *n << "'s kill, and its word "
                 << "goes to '" << use.getOwner()->getName() << "' outside it"
                 << whyOutside(use.getOwner())
                 << ": a word it drops would never reach it";
      return WalkResult::advance();
    }
    for (Value out : op->getResults())
      if (isChannel(out))
        for (OpOperand &use : out.getUses())
          if (!intoInside(use, *n) && !inside(use.getOwner(), *n))
            return op->emitError()
                   << "is in kill domain " << *n << " and hands a channel to '"
                   << use.getOwner()->getName() << "' outside it"
                   << whyOutside(use.getOwner())
                   << ": the domain's reset would withdraw a "
                      "token offered there; a channel leaves a domain through "
                      "a stand_in, or as a load's address";
    return WalkResult::advance();
  });
  if (result.wasInterrupted())
    return failure();

  // Every unit's domain has a commit (one or several), and every commit's
  // domain has a unit or a stand-in.
  llvm::SmallDenseSet<uint64_t> committed, used;
  funcOp.walk([&](Operation *op) {
    if (auto commit = dyn_cast<handshake::CommitOp>(op))
      committed.insert(commit.getDomain());
    else if (auto standIn = dyn_cast<handshake::StandInOp>(op))
      used.insert(*standInDomain(standIn));
    else if (std::optional<uint64_t> n = domainOf(op); n && op != funcOp)
      used.insert(*n);
  });
  WalkResult paired = funcOp.walk([&](Operation *op) -> WalkResult {
    std::optional<uint64_t> n = domainOf(op);
    if (n && op != funcOp && !committed.contains(*n))
      return op->emitError()
             << "is in kill domain " << *n
             << " and no commit of this function names that domain: it has "
                "no reset to take";
    return WalkResult::advance();
  });
  if (paired.wasInterrupted())
    return failure();
  paired = funcOp.walk([&](handshake::CommitOp commit) -> WalkResult {
    if (!used.contains(commit.getDomain()))
      return commit.emitError()
             << "is a commit of kill domain " << commit.getDomain()
             << ", and no unit of this function is in that domain and no "
                "stand-in answers for it: its kill would reset nothing";
    return WalkResult::advance();
  });
  return failure(paired.wasInterrupted());
}

/// The OR of a kill domain's kills (`wireKillDomains`): `size` one-bit inputs
/// `ins_0` ... and one output `outs`, combinational, no clock and no reset
/// (each kill has the reset in it already: a commit's is its transfer, or its
/// token's first valid cycle under `kill_at_valid`, or the reset). Not a
/// Handshake unit: the lowering's own, as `mem_to_bram` is; the RTL
/// configurations name it `kill_or`. One extern module a size.
static hw::HWModuleExternOp getKillOrExtern(mlir::ModuleOp topModOp,
                                            unsigned size, Location loc) {
  static constexpr llvm::StringLiteral HW_NAME = "kill_or";
  std::string name = HW_NAME.str() + "_" + std::to_string(size);
  if (hw::HWModuleExternOp extModOp = findExternMod(topModOp, name))
    return extModOp;
  MLIRContext *ctx = topModOp.getContext();
  Type i1 = IntegerType::get(ctx, 1);
  ModuleBuilder modBuilder(ctx);
  for (unsigned idx = 0; idx < size; ++idx)
    modBuilder.addInput("ins_" + std::to_string(idx), i1);
  modBuilder.addOutput("outs", i1);
  OpBuilder builder(ctx);
  builder.setInsertionPointToEnd(topModOp.getBody());
  auto extModOp = hw::HWModuleExternOp::create(
      builder, loc, builder.getStringAttr(name), modBuilder.getPortInfo());
  extModOp->setAttr(RTL_NAME_ATTR_NAME, builder.getStringAttr(HW_NAME));
  Type ui32 = IntegerType::get(ctx, 32, IntegerType::Unsigned);
  extModOp->setAttr(RTL_PARAMETERS_ATTR_NAME,
                    builder.getDictionaryAttr({builder.getNamedAttr(
                        "SIZE", IntegerAttr::get(ui32, size))}));
  return extModOp;
}

/// THE KILL DOMAINS of a converted module (`handshake.commit`): every
/// instance of a unit marked with a domain gets that domain's kill as its
/// `rst` -- the reset every unit applies on the clock edge, so the unit is
/// back in its reset state the cycle after the transfer -- and a load marked
/// so gets it on its `kill` input instead, its reset untouched. A domain's
/// kill is its commit's `kill`, or, when the domain has several commits, the
/// OR of their kills: one `kill_or` instance, `kill_domain<N>`, beside them.
/// Done here, on the finished module, because the commits and the units they
/// stop are converted in whatever order the conversion takes them.
static LogicalResult wireKillDomains(hw::HWModuleOp hwModOp) {
  auto portIndex = [](ArrayAttr names,
                      StringRef name) -> std::optional<unsigned> {
    for (auto [idx, attr] : llvm::enumerate(names))
      if (cast<StringAttr>(attr).getValue() == name)
        return idx;
    return std::nullopt;
  };
  auto domainOf = [](Operation *op, StringRef name) -> std::optional<uint64_t> {
    if (auto attr = op->getAttrOfType<IntegerAttr>(name))
      return attr.getValue().getZExtValue();
    return std::nullopt;
  };
  // Each domain's commits, in the module's order, and the last of them.
  llvm::MapVector<uint64_t, SmallVector<Value>> commitKills;
  DenseMap<uint64_t, hw::InstanceOp> lastCommit;
  for (hw::InstanceOp instOp : hwModOp.getOps<hw::InstanceOp>()) {
    std::optional<uint64_t> domain = domainOf(instOp, KILL_SOURCE_ATTR);
    if (!domain)
      continue;
    instOp->removeAttr(KILL_SOURCE_ATTR);
    std::optional<unsigned> out = portIndex(instOp.getResultNames(), "kill");
    if (!out)
      return instOp.emitError() << "a commit's instance with no 'kill' output";
    commitKills[*domain].push_back(instOp.getResult(*out));
    lastCommit[*domain] = instOp;
  }
  DenseMap<uint64_t, Value> kills;
  auto topModOp = hwModOp->getParentOfType<mlir::ModuleOp>();
  for (auto &[domain, values] : commitKills) {
    if (values.size() == 1) {
      kills[domain] = values.front();
      continue;
    }
    hw::InstanceOp after = lastCommit[domain];
    hw::HWModuleExternOp extModOp =
        getKillOrExtern(topModOp, values.size(), after.getLoc());
    OpBuilder builder(after);
    builder.setInsertionPointAfter(after);
    auto orOp = hw::InstanceOp::create(
        builder, after.getLoc(), extModOp,
        builder.getStringAttr("kill_domain" + std::to_string(domain)), values);
    kills[domain] = orOp.getResult(0);
  }
  for (hw::InstanceOp instOp : hwModOp.getOps<hw::InstanceOp>()) {
    // A load's domain goes to its `kill` input (`KILL_DROP_ATTR`), every other
    // unit's to its reset.
    bool load = instOp->hasAttr(KILL_DROP_ATTR);
    StringRef attrName = load ? StringRef(KILL_DROP_ATTR)
                              : StringRef(handshake::KILL_DOMAIN_ATTR);
    std::optional<uint64_t> domain = domainOf(instOp, attrName);
    if (!domain)
      continue;
    instOp->removeAttr(attrName);
    // (`closeKillDomains` refused a domain with no commit already; a module
    // that was not closed is refused here.)
    Value kill = kills.lookup(*domain);
    if (!kill)
      return instOp.emitError()
             << "is in kill domain " << *domain
             << " and no commit of this module names that domain";
    std::optional<unsigned> in = portIndex(
        instOp.getArgNames(), load ? StringRef("kill") : StringRef(RST_PORT));
    if (!in)
      return instOp.emitError()
             << (load ? "a load in a kill domain with no 'kill' input"
                      : "a unit in a kill domain with no reset");
    instOp->setOperand(*in, kill);
  }
  return success();
}

/// The hw.parameters entry by which the init and the slot of a state
/// register's loop are given their own units (`markStateLoops`).
static constexpr llvm::StringLiteral STATE_LOOP_PARAM("STATE_LOOP");

/// Writes or removes `STATE_LOOP` in the operation's hw.parameters, which
/// `ModuleDiscriminator` copies into its module's.
static void setStateLoopParam(Operation *op, bool inLoop) {
  auto paramsAttr = op->getAttrOfType<DictionaryAttr>(RTL_PARAMETERS_ATTR_NAME);
  if (!inLoop && !(paramsAttr && paramsAttr.contains(STATE_LOOP_PARAM)))
    return;
  MLIRContext *ctx = op->getContext();
  SmallVector<NamedAttribute> params;
  if (paramsAttr)
    for (NamedAttribute param : paramsAttr)
      if (param.getName() != STATE_LOOP_PARAM)
        params.push_back(param);
  if (inLoop)
    params.emplace_back(
        StringAttr::get(ctx, STATE_LOOP_PARAM),
        IntegerAttr::get(IntegerType::get(ctx, 32, IntegerType::Unsigned), 1));
  if (params.empty())
    op->removeAttr(RTL_PARAMETERS_ATTR_NAME);
  else
    op->setAttr(RTL_PARAMETERS_ATTR_NAME, DictionaryAttr::get(ctx, params));
}

/// The slot of the state register's loop the init is in, or null.
///
/// A state variable of an actor is a token that never leaves a closed loop:
///
///   %b = bundle %c, %next        : _ to <iN>     the next value, a bare wire
///   %i = init %b                 : <iN>          the value at reset
///   %s = buffer %i, ONE_SLOT_BREAK_DV, 1 slot    the register
///   %c, %value = unbundle %s     : <iN> to _     the value read, a bare wire
///
/// The control `%c` goes from the unbundle to the bundle and nowhere else,
/// so nothing outside the loop sees or drives the valid or the ready of any
/// of its three channels. Then the token is in the slot at every cycle but
/// the first after reset: the init, emptied in that cycle, is never filled
/// again (the slot's ins_ready is `not outputValid or outs_ready`, and that
/// outs_ready is the init's own ins_ready, so the slot takes whatever the
/// init offers), the slot loads at every clock, and the logic of both that
/// waits for a transfer computes constants. Seeing that takes an argument
/// over cycles, which the synthesis recipes in use (yosys, abc) do not make.
/// `handshake_init_state` and `handshake_buffer_state` are the two units
/// with that logic left out; they are an init and a buffer in such a loop
/// only, and with a slot of that type only: beside a slot that also
/// registers the ready, the init would put out another value.
///
/// The loop's shape is all the condition: what computes the next value, and
/// in how many cycles, is outside it. (That each of the three channels and
/// the control has one reader is the materialized function's, which the
/// lowering has checked; a slot of that type has one slot, by the buffer's
/// own verifier.) A loop in a kill domain keeps the generic units. The
/// closure puts the four units of a loop in a domain together, so they
/// would share the commit's kill as their reset; but no state register is
/// in a domain today, and the two units have not been run under a kill.
static handshake::BufferOp getStateLoopSlot(handshake::InitOp initOp) {
  auto channelType = dyn_cast<handshake::ChannelType>(initOp.getType());
  if (!channelType || channelType.getDataBitWidth() == 0 ||
      channelType.getNumExtraSignals() != 0)
    return nullptr;

  // The bundle of a control and the next value into the init, and nothing
  // handed back upstream (a channel with `space` is a port's, not a state's)
  auto bundleOp = initOp.getOperand().getDefiningOp<handshake::BundleOp>();
  if (!bundleOp || bundleOp->getNumOperands() != 2 ||
      bundleOp->getNumResults() != 1 || !bundleOp->getResult(0).hasOneUse())
    return nullptr;

  // The slot, alone on the init's output
  if (!initOp.getResult().hasOneUse())
    return nullptr;
  auto bufferOp =
      dyn_cast<handshake::BufferOp>(*initOp.getResult().getUsers().begin());
  if (!bufferOp ||
      bufferOp.getBufferType() != handshake::BufferType::ONE_SLOT_BREAK_DV)
    return nullptr;

  // The unbundle, alone on the slot's output: a control and the value
  if (!bufferOp.getResult().hasOneUse())
    return nullptr;
  auto unbundleOp =
      dyn_cast<handshake::UnbundleOp>(*bufferOp.getResult().getUsers().begin());
  if (!unbundleOp || unbundleOp->getNumOperands() != 1 ||
      unbundleOp->getNumResults() != 2)
    return nullptr;

  // The control closes the loop: read once, by the bundle
  Value control = unbundleOp->getResult(0);
  if (!isa<handshake::ControlType>(control.getType()) || !control.hasOneUse() ||
      bundleOp->getOperand(0) != control)
    return nullptr;

  for (Operation *op : {bundleOp.getOperation(), initOp.getOperation(),
                        bufferOp.getOperation(), unbundleOp.getOperation()})
    if (op->hasAttr(handshake::KILL_DOMAIN_ATTR))
      return nullptr;
  return bufferOp;
}

/// Names the init and the slot of every state register's loop of the
/// function (`getStateLoopSlot`) in their hw.parameters, and no other init
/// or buffer: the name is the lowering's own, and one that came with the IR
/// on an init or a buffer is removed (no other unit's RTL reads it).
/// The loops are found here, on the function as it is lowered, so that no
/// pass can run between the finding and the choice of the units and open a
/// loop that was found closed.
static void markStateLoops(handshake::FuncOp funcOp, bool enable) {
  llvm::SmallPtrSet<Operation *, 32> inLoop;
  if (enable) {
    for (handshake::InitOp initOp : funcOp.getOps<handshake::InitOp>()) {
      if (handshake::BufferOp slotOp = getStateLoopSlot(initOp)) {
        inLoop.insert(initOp);
        inLoop.insert(slotOp);
      }
    }
  }
  for (Operation &op : funcOp.getOps())
    if (isa<handshake::InitOp, handshake::BufferOp>(op))
      setStateLoopParam(&op, inLoop.contains(&op));
}

namespace {

/// Conversion pass driver. Every non-external handshake function
/// (handshake::FuncOp) of the module and all the operations it contains are
/// converted to operations from the HW dialect; a module may hold several,
/// instantiating each other, or none. Dataflow semantics are made explicit
/// with Handshake channels.
class HandshakeToHWPass
    : public dynamatic::impl::HandshakeToHWBase<HandshakeToHWPass> {
public:
  using HandshakeToHWBase::HandshakeToHWBase;

  void runOnOperation() override {
    // Make sure all operation names are unique and haven't changed from what is
    // cached (if anything is cached)
    NameAnalysis &namer = getAnalysis<NameAnalysis>();
    if (!namer.isAnalysisValid())
      return signalPassFailure();

    mlir::ModuleOp modOp = getOperation();
    MLIRContext *ctx = &getContext();

    // Several non-external functions are allowed, so that a design can be a
    // hierarchy of generated modules rather than one flat one: each becomes a
    // `hw::HWModuleOp` and a `handshake::InstanceOp` between them becomes an
    // `hw::InstanceOp`. Nothing here was ever specific to a single function --
    // ConvertFunc is a pattern and LoweringState already keys its per-module
    // state on the created module -- so this is a restriction being lifted
    // rather than a mechanism being added.
    SmallVector<handshake::FuncOp> funcOps;
    for (auto op : modOp.getOps<handshake::FuncOp>())
      if (!op.isExternal())
        funcOps.push_back(op);

    // Kept for the parts below that are genuinely about one function: the II
    // monitors instrument a single control network.
    handshake::FuncOp funcOp = funcOps.empty() ? nullptr : funcOps.front();

    for (handshake::FuncOp f : funcOps) {
      // Check that some preconditions are met before doing anything
      if (failed(verifyIRMaterialized(f))) {
        f.emitError() << ERR_NON_MATERIALIZED_FUNC;
        return signalPassFailure();
      }
      if (failed(closeKillDomains(f)))
        return signalPassFailure();
      // after the domains are closed: a unit may have joined one
      markStateLoops(f, stateRegisters);
    }

    // Make sure all operations are named
    namer.nameAllUnnamedOps();

    ChannelTypeConverter typeConverter;
    if (failed(convertExternalFunctions(typeConverter)))
      return signalPassFailure();

    // Detect the loops to instrument while the Handshake function is still
    // available. The monitors are materialized after lowering.
    SmallVector<IIMonitorSpec> iiMonitorSpecs;
    if (instrumentII && funcOp)
      iiMonitorSpecs =
          detectIIMonitors(getChildAnalysis<ControlNetworkAnalysis>(funcOp));

    // Helper struct for lowering
    OpBuilder builder(ctx);
    LoweringState lowerState(modOp, namer, builder);

    // Create pattern set
    RewritePatternSet patterns(ctx);
    patterns.insert<ConvertFunc, ConvertMemInterface,
                    ConvertMemInterfaceForInternalArray, ConvertInstance>(
        typeConverter, ctx, lowerState);
    patterns.insert<
        // clang-format off
        ConvertToHWInstance<handshake::BufferOp>,
        ConvertToHWInstance<handshake::NDWireOp>,
        ConvertToHWInstance<handshake::ConditionalBranchOp>,
        ConvertToHWInstance<handshake::BranchOp>,
        ConvertToHWInstance<handshake::MergeOp>,
        ConvertToHWInstance<handshake::FirstOp>,
        ConvertToHWInstance<handshake::PriorityOp>,
        ConvertToHWInstance<handshake::RaceOp>,
        ConvertToHWInstance<handshake::CommitOp>,
        ConvertToHWInstance<handshake::StandInOp>,
        ConvertToHWInstance<handshake::ControlMergeOp>,
        ConvertToHWInstance<handshake::MuxOp>,
        ConvertToHWInstance<handshake::JoinOp>,
        ConvertToHWInstance<handshake::BlockerOp>,
        ConvertToHWInstance<handshake::QueueOp>,
        ConvertToHWInstance<handshake::ViewQueueOp>,
        ConvertToHWInstance<handshake::StateStoreOp>,
        ConvertToHWInstance<handshake::WatchedMergeOp>,
        ConvertToHWInstance<handshake::UnbundleOp>,
        ConvertToHWInstance<handshake::BundleOp>,
        ConvertToHWInstance<handshake::InitOp>,
        ConvertToHWInstance<handshake::SourceOp>,
        ConvertToHWInstance<handshake::ConstantOp>,
        ConvertToHWInstance<handshake::SinkOp>,
        ConvertToHWInstance<handshake::DeadBufferOp>,
        ConvertToHWInstance<handshake::ForkOp>,
        ConvertToHWInstance<handshake::LazyForkOp>,
        ConvertToHWInstance<handshake::SplitOp>,
        ConvertToHWInstance<handshake::ConcatOp>,
        ConvertToHWInstance<handshake::LoadOp>,
        ConvertToHWInstance<handshake::StoreOp>,
        ConvertToHWInstance<handshake::NotIOp>,
        ConvertToHWInstance<handshake::ReadyRemoverOp>,
        ConvertToHWInstance<handshake::ValidMergerOp>,
        ConvertToHWInstance<handshake::SharingWrapperOp>,

        // Arith operations
        ConvertToHWInstance<handshake::AddFOp>,
        ConvertToHWInstance<handshake::AddIOp>,
        ConvertToHWInstance<handshake::AndIOp>,
        ConvertToHWInstance<handshake::CmpFOp>,
        ConvertToHWInstance<handshake::CmpIOp>,
        ConvertToHWInstance<handshake::DivFOp>,
        ConvertToHWInstance<handshake::DivSIOp>,
        ConvertToHWInstance<handshake::DivUIOp>,
        ConvertToHWInstance<handshake::RemSIOp>,
        ConvertToHWInstance<handshake::RemUIOp>,
        ConvertToHWInstance<handshake::ExtSIOp>,
        ConvertToHWInstance<handshake::ExtUIOp>,
        ConvertToHWInstance<handshake::MulFOp>,
        ConvertToHWInstance<handshake::MulIOp>,
        ConvertToHWInstance<handshake::NegFOp>,
        ConvertToHWInstance<handshake::OrIOp>,
        ConvertToHWInstance<handshake::SelectOp>,
        ConvertToHWInstance<handshake::ShLIOp>,
        ConvertToHWInstance<handshake::ShRSIOp>,
        ConvertToHWInstance<handshake::ShRUIOp>,
        ConvertToHWInstance<handshake::SubFOp>,
        ConvertToHWInstance<handshake::SubIOp>,
        ConvertToHWInstance<handshake::TruncIOp>,
        ConvertToHWInstance<handshake::TruncFOp>,
        ConvertToHWInstance<handshake::XOrIOp>,
        ConvertToHWInstance<handshake::SIToFPOp>,
        ConvertToHWInstance<handshake::UIToFPOp>,
        ConvertToHWInstance<handshake::FPToSIOp>,
        ConvertToHWInstance<handshake::ExtFOp>,
        ConvertToHWInstance<handshake::AbsFOp>,
        ConvertToHWInstance<handshake::AbsIOp>,
        ConvertToHWInstance<handshake::BitReverseOp>,
        ConvertToHWInstance<handshake::MaxSIOp>,
        ConvertToHWInstance<handshake::MaxUIOp>,
        ConvertToHWInstance<handshake::MinSIOp>,
        ConvertToHWInstance<handshake::MinUIOp>,

        // Speculative operations
        ConvertToHWInstance<handshake::SpecCommitOp>,
        ConvertToHWInstance<handshake::SpecSaveOp>,
        ConvertToHWInstance<handshake::SpecSaveCommitOp>,
        ConvertToHWInstance<handshake::SpeculatorOp>,
        ConvertToHWInstance<handshake::SpeculatingBranchOp>,
        ConvertToHWInstance<handshake::NonSpecOp>
        // clang-format on
        >(typeConverter, ctx);
    // arith on raw wires, named on the way when the conversion's folding
    // created them after the pass named everything
    patterns.insert<
        // clang-format off
        ConvertRawToHWInstance<arith::AndIOp>,
        ConvertRawToHWInstance<arith::OrIOp>,
        ConvertRawToHWInstance<arith::XOrIOp>,
        ConvertRawToHWInstance<arith::AddIOp>,
        ConvertRawToHWInstance<arith::SubIOp>,
        ConvertRawToHWInstance<arith::MulIOp>,
        ConvertRawToHWInstance<arith::ShLIOp>,
        ConvertRawToHWInstance<arith::ShRUIOp>,
        ConvertRawToHWInstance<arith::ShRSIOp>,
        ConvertRawToHWInstance<arith::SelectOp>,
        ConvertRawToHWInstance<arith::CmpIOp>,
        ConvertRawToHWInstance<arith::TruncIOp>,
        ConvertRawToHWInstance<arith::ExtUIOp>,
        ConvertRawToHWInstance<arith::ExtSIOp>,
        ConvertRawToHWInstance<arith::BitcastOp>,
        ConvertRawToHWInstance<arith::ConstantOp>
        // clang-format on
        >(typeConverter, ctx, namer);

    // Everything must be converted to operations in the hw dialect
    ConversionTarget target(*ctx);
    target.addLegalOp<hw::HWModuleOp, hw::HWModuleExternOp, hw::InstanceOp,
                      hw::OutputOp>();
    // arith is illegal too: an operation on raw wires either has a unit or
    // stops the lowering here, by name, rather than reaching the exporter.
    target.addIllegalDialect<handshake::HandshakeDialect, memref::MemRefDialect,
                             arith::ArithDialect>();

    if (failed(applyPartialConversion(modOp, target, std::move(patterns))))
      return signalPassFailure();

    for (hw::HWModuleOp hwModOp : modOp.getOps<hw::HWModuleOp>())
      if (failed(wireKillDomains(hwModOp)))
        return signalPassFailure();

    // Insert the II monitors into the lowered circuit module(s) before
    // wrapping.
    if (instrumentII)
      for (auto &[circuitOp, _] : lowerState.modState)
        insertIIMonitors(circuitOp, iiMonitorSpecs, builder);

    // Create memory wrappers around the hardware modules that no other
    // module instantiates. A wrapper gives a module standard memory
    // interfaces for whoever uses it from outside the design; a module
    // instantiated by another one is used from inside, unwrapped, so its
    // wrapper would be a module that nothing instantiates, and one file more
    // in the exported design for every module of a hierarchy.
    // The wrappers are created in the order of their modules, not in the
    // lowering state's, which is keyed by pointer and changes between runs.
    llvm::StringSet<> instantiated;
    for (hw::HWModuleOp hwModOp : modOp.getOps<hw::HWModuleOp>())
      hwModOp.walk([&](hw::InstanceOp instOp) {
        if (instOp.getModuleName() != hwModOp.getSymName())
          instantiated.insert(instOp.getModuleName());
      });
    SmallVector<hw::HWModuleOp> toWrap;
    for (hw::HWModuleOp hwModOp : modOp.getOps<hw::HWModuleOp>())
      if (lowerState.modState.contains(hwModOp) &&
          !instantiated.contains(hwModOp.getSymName()))
        toWrap.push_back(hwModOp);
    for (hw::HWModuleOp circuitOp : toWrap)
      createWrapper(circuitOp, lowerState, builder);

    // At this level, operations do not need to follow our naming scheme, so
    // only verify existing names instead of naming unnamed operations
    if (failed(namer.walk(NameAnalysis::UnnamedBehavior::DO_NOTHING)))
      return signalPassFailure();
    markAnalysesPreserved<NameAnalysis>();
  }

private:
  /// Converts all external `handshake::FuncOp` operations into corresponding
  /// `hw::HWModuleExternOp` operations using a partial IR conversion.
  LogicalResult convertExternalFunctions(ChannelTypeConverter &typeConverter) {
    MLIRContext *ctx = &getContext();

    RewritePatternSet patterns(ctx);
    patterns.insert<ConvertExternalFunc>(typeConverter, ctx);
    ConversionTarget target(*ctx);
    target.addLegalOp<hw::HWModuleExternOp>();
    target.addDynamicallyLegalOp<handshake::FuncOp>(
        [&](handshake::FuncOp funcOp) { return !funcOp.isExternal(); });
    target.markOpRecursivelyLegal<handshake::FuncOp>();
    return applyPartialConversion(getOperation(), target, std::move(patterns));
  }
};

} // end anonymous namespace
