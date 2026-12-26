//===- FtdCfToHandshake.cpp - FTD patterns cf -> handshake -----*- C++ -*-===//
//
// Implements the fast token delivery methodology
// https://ieeexplore.ieee.org/abstract/document/10035134, together with the
// straight LSQ allocation https://dl.acm.org/doi/abs/10.1145/3543622.3573050,
// as dialect conversion patterns.
//
// The passes do not use these patterns: --lower-cf-to-handshake and
// --ftd-lower-cf-to-handshake run the translators in lib/Conversion/Utils.
// They are kept, unregistered, as a library for lowerings outside of this
// repository that derive from them (StreamBlocks' EsaToHandshake overrides
// `LowerFuncToHandshake`'s steps for functions whose signature and state are
// not a kernel's, which the translators have no hooks for). Delete them once
// that lowering is ported to the translators.
//
//===----------------------------------------------------------------------===//

#include "experimental/Conversion/FtdCfToHandshake.h"
#include "dynamatic/Analysis/ControlDependenceAnalysis.h"
#include "dynamatic/Analysis/NameAnalysis.h"
#include "dynamatic/Conversion/CfToHandshake.h"
#include "dynamatic/Dialect/Handshake/HandshakeDialect.h"
#include "dynamatic/Dialect/Handshake/HandshakeInterfaces.h"
#include "dynamatic/Dialect/Handshake/HandshakeOps.h"
#include "dynamatic/Dialect/Handshake/HandshakeTypes.h"
#include "dynamatic/Support/Backedge.h"
#include "dynamatic/Support/CFG.h"
#include "experimental/Support/CFGAnnotation.h"
#include "experimental/Support/FtdImplementation.h"
#include "mlir/Analysis/CFGLoopInfo.h"
#include "mlir/Dialect/Affine/Utils.h"
#include "mlir/Dialect/Arith/IR/Arith.h"
#include "mlir/Dialect/ControlFlow/IR/ControlFlow.h"
#include "mlir/Dialect/ControlFlow/IR/ControlFlowOps.h"
#include "mlir/Dialect/Func/IR/FuncOps.h"
#include "mlir/Dialect/Math/IR/Math.h"
#include "mlir/Dialect/MemRef/IR/MemRef.h"
#include "mlir/IR/BuiltinAttributes.h"
#include "mlir/IR/BuiltinDialect.h"
#include "mlir/IR/BuiltinOps.h"
#include "mlir/IR/Dominance.h"
#include "mlir/IR/MLIRContext.h"
#include "mlir/IR/PatternMatch.h"
#include "mlir/Support/LogicalResult.h"
#include "mlir/Transforms/DialectConversion.h"
#include "llvm/ADT/SmallVector.h"

#include <functional>
#include <utility>

using namespace mlir;
using namespace dynamatic;
using namespace dynamatic::experimental;
using namespace dynamatic::experimental::boolean;
using namespace dynamatic::experimental::ftd;

/// Same as `ConvertIndexCast`, but tolerates an operand that is already a
/// `handshake::ChannelType`: in the FTD flow `addGsaGates` runs before
/// `lowerSignature` and replaces phis with channelified mux results.
template <typename CastOp, typename ExtOp>
LogicalResult FtdConvertIndexCast<CastOp, ExtOp>::matchAndRewrite(
    CastOp castOp, OpAdaptor adaptor,
    ConversionPatternRewriter &rewriter) const {

  auto getWidth = [](Type type) -> unsigned {
    // The operand may already have been channelified by `addGsaGates`.
    if (auto chanTy = dyn_cast<handshake::ChannelType>(type))
      type = chanTy.getDataType();
    if (isa<IndexType>(type))
      return 32;
    return type.getIntOrFloatBitWidth();
  };

  unsigned srcWidth = getWidth(castOp.getOperand().getType());
  unsigned dstWidth = getWidth(castOp.getResult().getType());
  // An index is as wide as an i32 here: a cast between the two changes no bit
  // and is its operand
  if (srcWidth == dstWidth) {
    rewriter.replaceOp(castOp, adaptor.getOperands());
    return success();
  }
  Type dstType = handshake::ChannelType::get(rewriter.getIntegerType(dstWidth));
  Operation *newOp;
  if (srcWidth < dstWidth) {
    // This is an extension
    newOp =
        ExtOp::create(rewriter, castOp.getLoc(), dstType, adaptor.getOperands(),
                      castOp->getAttrDictionary().getValue());
  } else {
    // This is a truncation
    newOp = handshake::TruncIOp::create(rewriter, castOp.getLoc(), dstType,
                                        adaptor.getOperands(),
                                        castOp->getAttrDictionary().getValue());
  }
  this->namer.replaceOp(castOp, newOp);
  rewriter.replaceOp(castOp, newOp);
  return success();
}

OriginalCFGInfo ftd::captureCFGTopology(func::FuncOp funcOp) {
  OriginalCFGInfo info;
  Region &region = funcOp.getBody();
  if (region.empty())
    return info;

  DenseMap<Block *, unsigned> blockIdx;
  for (auto [idx, block] : llvm::enumerate(region))
    blockIdx[&block] = idx;

  info.numBlocks = blockIdx.size();
  info.blockEdges.resize(info.numBlocks);

  for (auto [idx, block] : llvm::enumerate(region)) {
    BlockEdgeInfo &edge = info.blockEdges[idx];
    Operation *term = block.getTerminator();

    if (auto condBr = dyn_cast<cf::CondBranchOp>(term)) {
      edge.isConditional = true;
      edge.hasSuccessors = true;
      edge.trueSuccIdx = blockIdx.lookup(condBr.getTrueDest());
      edge.falseSuccIdx = blockIdx.lookup(condBr.getFalseDest());
    } else if (auto br = dyn_cast<cf::BranchOp>(term)) {
      edge.hasSuccessors = true;
      edge.uncondSuccIdx = blockIdx.lookup(br.getDest());
    }
  }

  // A function of several returns gets, from the lowering, a "fake" exit
  // block numbered one past its last block, holding the end and the merges
  // of the returned values (flattenAndTerminate, by getReturnBlocks' rule).
  // Those ops read their block index like every other, so the shadow has that
  // block too: every returning block branches to it. Without it the first
  // consumer tagged with it asked the shadow for a block it did not have and
  // aborted.
  ReturnBlocks returns = getReturnBlocks(region);
  info.returnBlocks = returns.blocks;
  info.numResults = funcOp.getNumResults();
  if (returns.hasExitBlock()) {
    assert(returns.exitBlockID == info.numBlocks &&
           "the exit block is the one past the last block");
    info.numBlocks++;
    info.blockEdges.emplace_back();
    info.hasExitBlock = true;
    for (unsigned idx : info.returnBlocks) {
      BlockEdgeInfo &edge = info.blockEdges[idx];
      edge.hasSuccessors = true;
      edge.uncondSuccIdx = returns.exitBlockID;
    }
  }
  return info;
}

DenseMap<StringRef, OriginalCFGInfo>
ftd::captureAllCFGTopologies(ModuleOp moduleOp) {
  DenseMap<StringRef, OriginalCFGInfo> result;
  for (auto funcOp : moduleOp.getOps<func::FuncOp>()) {
    if (funcOp.isExternal() || funcOp.getSymName().starts_with("__init"))
      continue;
    if (funcOp.getBody().empty())
      continue;
    result[funcOp.getSymName()] = captureCFGTopology(funcOp);
  }
  return result;
}

/// Create a ShadowCFG for a given handshake::FuncOp using the topology
/// captured before conversion.
static ftd::ShadowCFG buildShadowCFG(OpBuilder &builder,
                                     handshake::FuncOp realFuncOp,
                                     const OriginalCFGInfo &info) {
  ftd::ShadowCFG shadow;
  Location loc = realFuncOp.getLoc();

  // 1. Create a temporary func::FuncOp with blocks + CF terminators
  {
    OpBuilder::InsertionGuard guard(builder);
    builder.setInsertionPointAfter(realFuncOp);
    auto funcType = builder.getFunctionType({}, {});
    shadow.shadowFunc =
        func::FuncOp::create(builder, loc, "__ftd_shadow_cfg__", funcType);

    Region &R = shadow.shadowFunc.getBody();
    SmallVector<Block *> blocks;
    for (unsigned i = 0; i < info.numBlocks; ++i)
      blocks.push_back(builder.createBlock(&R, R.end()));

    for (unsigned i = 0; i < info.numBlocks; ++i) {
      const BlockEdgeInfo &edge = info.blockEdges[i];
      builder.setInsertionPointToEnd(blocks[i]);

      if (edge.isConditional) {
        auto dummyCond =
            arith::ConstantOp::create(builder, loc, builder.getBoolAttr(true));
        cf::CondBranchOp::create(builder, loc, dummyCond,
                                 blocks[edge.trueSuccIdx], ValueRange{},
                                 blocks[edge.falseSuccIdx], ValueRange{});
      } else if (edge.hasSuccessors) {
        cf::BranchOp::create(builder, loc, blocks[edge.uncondSuccIdx]);
      } else {
        func::ReturnOp::create(builder, loc);
      }
    }
  }

  // 2. Scan the real funcOp to map BB index -> real condition Value
  realFuncOp.walk([&](handshake::ConditionalBranchOp brOp) {
    if (brOp->hasAttr("ftd.skip"))
      return;
    auto bbAttr = brOp->getAttrOfType<IntegerAttr>("handshake.bb");
    if (!bbAttr)
      return;
    unsigned bbIdx = bbAttr.getUInt();
    if (!shadow.conditionMap.contains(bbIdx))
      shadow.conditionMap[bbIdx] = brOp.getConditionOperand();
  });

  return shadow;
}

LogicalResult ftd::completeFastTokenDelivery(handshake::FuncOp funcOp,
                                             const OriginalCFGInfo &info) {
  mlir::OpBuilder builder(funcOp.getContext());

  if (info.numBlocks <= 1)
    return success();

  // The merges of the fake exit block take one value from each returning
  // block, and every path reaches that block, so the suppression would
  // deliver all of them: a function of two returns returned both values. Each
  // operand goes through a pass-through branch tagged with its own return
  // block, which the suppression then feeds only when that block ran, and the
  // merge sees one token per run.
  if (info.hasExitBlock &&
      failed(branchExitMergeOperands(funcOp, builder, info.numResults,
                                     info.returnBlocks)))
    return failure();

  // Build the shadow CFG — one struct, everything inside.
  ftd::ShadowCFG shadow = buildShadowCFG(builder, funcOp, info);

  // Route the select of every conditional block's terminator branch
  // through that block's condition placeholder.
  DenseMap<unsigned, Value> condPlaceholderByBB;
  for (auto cstOp : funcOp.getOps<handshake::ConstantOp>()) {
    if (!cstOp->hasAttr("ftd.cvar"))
      continue;
    if (auto bbAttr = cstOp->getAttrOfType<IntegerAttr>("handshake.bb"))
      condPlaceholderByBB[bbAttr.getUInt()] = cstOp.getResult();
  }
  for (auto brOp : funcOp.getOps<handshake::ConditionalBranchOp>()) {
    if (brOp->hasAttr("ftd.skip"))
      continue;
    auto bbAttr = brOp->getAttrOfType<IntegerAttr>("handshake.bb");
    if (!bbAttr)
      continue;
    auto it = condPlaceholderByBB.find(bbAttr.getUInt());
    if (it == condPlaceholderByBB.end())
      continue;
    // operand 0 of a ConditionalBranchOp is the condition (select).
    brOp->setOperand(0, it->second);
  }

  ftd::resolveCondPlaceholders(funcOp, builder, shadow);

  // Populate conditionMap from NotIOp placeholders
  for (auto notOp : funcOp.getOps<handshake::NotIOp>()) {
    if (!notOp->hasAttr("ftd.cvar"))
      continue;
    auto bbAttr = notOp->getAttrOfType<IntegerAttr>("handshake.bb");
    if (!bbAttr)
      continue;
    shadow.conditionMap[bbAttr.getUInt()] = notOp.getResult();
  }

  ftd::addRegen(funcOp, builder, shadow);
  ftd::addSupp(funcOp, builder, shadow);
  ftd::finalizeCondPlaceholders(funcOp);

  shadow.destroy();
  return success();
}

/// Converts undefined operations (LLVM::UndefOp) with a default "0"
/// constant triggered by the start signal of the corresponding function.
/// This is usually associated to uninitialized variables in the code
static LogicalResult convertUndefinedValues(ConversionPatternRewriter &rewriter,
                                            handshake::FuncOp &funcOp,
                                            NameAnalysis &namer) {

  // Get the start value of the current function
  auto startValue = (Value)funcOp.getArguments().back();

  // For each undefined value
  auto undefinedValues = funcOp.getBody().getOps<LLVM::UndefOp>();

  for (auto undefOp : undefinedValues) {
    // Create an attribute of the appropriate type for the constant
    auto resType = undefOp.getRes().getType();
    TypedAttr cstAttr;
    if (isa<IndexType>(resType)) {
      auto intType = rewriter.getIntegerType(32);
      cstAttr = rewriter.getIntegerAttr(intType, 0);
    } else if (isa<IntegerType>(resType)) {
      cstAttr = rewriter.getIntegerAttr(resType, 0);
    } else if (FloatType floatType = dyn_cast<FloatType>(resType)) {
      cstAttr = rewriter.getFloatAttr(floatType, 0.0);
    } else {
      auto intType = rewriter.getIntegerType(32);
      cstAttr = rewriter.getIntegerAttr(intType, 0);
    }

    // Create a constant with a default value and replace the undefined value
    rewriter.setInsertionPoint(undefOp);
    auto cstOp = handshake::ConstantOp::create(rewriter, undefOp.getLoc(),
                                               cstAttr, startValue);
    cstOp->setDialectAttrs(undefOp->getAttrDictionary());
    undefOp.getResult().replaceAllUsesWith(cstOp.getResult());
    namer.replaceOp(cstOp, cstOp);
    rewriter.replaceOp(undefOp, cstOp.getResult());
  }

  return success();
}

/// Determines whether it is possible to transform an arith-level constant into
/// a Handshake-level constant that is triggered by an always-triggering source
/// component without compromising the circuit semantics (e.g., without
/// triggering a memory operation before the circuit "starts"). Returns false if
/// the Handshake-level constant that replaces the input must instead be
/// connected to the control-only network; returns true otherwise. This function
/// assumes that the rest of the std-level operations have already been
/// converted to their Handshake equivalent.
/// NOTE: I doubt this works in half-degenerate cases, but this is the logic
/// that legacy Dynamatic follows.
static bool isCstSourcable(arith::ConstantOp cstOp) {
  std::function<bool(Operation *)> isValidUser = [&](Operation *user) -> bool {
    if (isa<UnrealizedConversionCastOp>(user))
      return llvm::all_of(user->getUsers(), isValidUser);
    return !isa<handshake::BranchOp, handshake::ConditionalBranchOp,
                handshake::LoadOp, handshake::StoreOp>(user);
  };

  return llvm::all_of(cstOp->getUsers(), isValidUser);
}

/// Convers arith-level constants to handshake-level constants. Constants are
/// triggered by the start value of the corresponding function. The FTD
/// algorithm is then in charge of connecting the constants to the rest of the
/// network, in order for them to be re-generated
static LogicalResult convertConstants(ConversionPatternRewriter &rewriter,
                                      handshake::FuncOp &funcOp,
                                      NameAnalysis &namer) {

  // Get the start value of the current function
  auto startValue = (Value)funcOp.getArguments().back();
  llvm::DenseMap<Block *, Value> sourcesPerBlock;

  // For each constant
  auto constants = funcOp.getBody().getOps<mlir::arith::ConstantOp>();
  for (auto cstOp : constants) {

    rewriter.setInsertionPoint(cstOp);

    // This variable will work as activation value for the constant. If the
    // constant is considered as sourcable, this will be the output of a source
    // component, otherwise it remains startValue
    Value controlValue;
    if (isCstSourcable(cstOp)) {
      auto sourceOp = handshake::SourceOp::create(rewriter, cstOp.getLoc());
      inheritBB(cstOp, sourceOp);
      controlValue = sourceOp.getResult();
    } else {
      controlValue = startValue;
    }

    // Continue the conversion by obtaining the size of the constnat
    TypedAttr valueAttr = cstOp.getValue();

    if (isa<IndexType>(valueAttr.getType())) {
      auto intType = rewriter.getIntegerType(32);
      valueAttr = IntegerAttr::get(
          intType, cast<IntegerAttr>(valueAttr).getValue().trunc(32));
    }

    auto newCstOp = handshake::ConstantOp::create(rewriter, cstOp.getLoc(),
                                                  valueAttr, controlValue);

    newCstOp->setDialectAttrs(cstOp->getDialectAttrs());

    // Replace the constant and the usage of its result
    namer.replaceOp(cstOp, newCstOp);
    cstOp.getResult().replaceAllUsesWith(newCstOp.getResult());
    rewriter.replaceOp(cstOp, newCstOp->getResults());
  }
  return success();
}

using ArgReplacements = DenseMap<BlockArgument, OpResult>;

LogicalResult ftd::FtdLowerFuncToHandshake::matchAndRewrite(
    func::FuncOp lowerFuncOp, OpAdaptor /*adaptor*/,
    ConversionPatternRewriter &rewriter) const {
  // Map all memory accesses in the matched function to the index of their
  // memref in the function's arguments
  DenseMap<Value, unsigned> memrefToArgIdx;
  for (auto [idx, arg] : llvm::enumerate(lowerFuncOp.getArguments())) {
    if (isa<mlir::MemRefType>(arg.getType()))
      memrefToArgIdx.insert({arg, idx});
  }

  ftd::createAllCondPlaceholders(lowerFuncOp.getRegion(), rewriter);

  // Structure used inside addGsaGates to temporarily map a cf value to a
  // backedge until the proper handshake values are created; in which case, the
  // backedge is replaced with the corresponding hanshake values
  static DenseMap<Value, SmallVector<Backedge, 2>> pendingMuxOperands;

  // Add the muxes as obtained by the GSA analysis of this function.
  gsa::GSAAnalysis gsaAnalysis(lowerFuncOp.getOperation());
  if (gsaAnalysis.hasFailed())
    return failure();
  if (failed(addGsaGates(lowerFuncOp.getRegion(), rewriter, gsaAnalysis,
                         &pendingMuxOperands)))
    return failure();

  // First lower the parent function itself, without modifying its body
  auto funcOrFailure = lowerSignature(lowerFuncOp, rewriter);
  if (failed(funcOrFailure))
    return failure();
  handshake::FuncOp funcOp = *funcOrFailure;
  if (funcOp.isExternal())
    return success();

  for (auto &[originalValue, backedges] : pendingMuxOperands) {
    Value newVal = rewriter.getRemappedValue(originalValue);
    assert(newVal && "Failed to remap GSA mux operand!");

    for (Backedge &be : backedges)
      be.setValue(newVal);
  }
  pendingMuxOperands.clear();

  // Stores mapping from each value that passes through a merge-like
  // operation to the data result of that merge operation
  ArgReplacements argReplacements;

  // Currently, the following 2 functions do nothing but construct the network
  // of CMerges in complete isolation from the rest of the components
  // implementing the operations
  // In particular, the addMergeOps relies on adding Merges for every block
  // argument but because we removed all "real" arguments, we are only left
  // with the Start value as an argument for every block
  addMergeOps(funcOp, rewriter, argReplacements);
  addBranchOps(funcOp, rewriter);

  // addBranchOps only creates handshake::ConditionalBranchOp for live-out
  // values.  If a conditional block has no live-outs, no ConditionalBranchOp
  // is created and the condition value is lost after flattening.
  // Create one using the block's control signal so that buildShadowCFG's
  // walk can always find the condition.
  for (Block &block : funcOp) {
    auto condBr = dyn_cast<cf::CondBranchOp>(block.getTerminator());
    if (!condBr)
      continue;

    // FTD's own branches carry ftd.skip, and they must not count as
    // the block's condition branch here.
    bool hasHandshakeCondBr = llvm::any_of(block, [](Operation &op) {
      return isa<handshake::ConditionalBranchOp>(&op) &&
             !op.hasAttr("ftd.skip");
    });

    if (!hasHandshakeCondBr) {
      // Untyped: a phi condition is its GSA mux's channel by now.
      Value cond =
          rewriter.getRemappedValue(condBr.getConditionMutable().get());
      assert(cond && "Failed to remap condition");
      Value ctrl = block.getArguments().back();
      rewriter.setInsertionPoint(condBr);
      handshake::ConditionalBranchOp::create(rewriter, condBr.getLoc(), cond,
                                             ctrl);
    }
  }

  // The memory operations are converted to the corresponding handshake
  // counterparts. No LSQ interface is created yet.
  BackedgeBuilder edgeBuilder(rewriter, funcOp->getLoc());
  LowerFuncToHandshake::MemInterfacesInfo memInfo;
  if (failed(convertMemoryOps(funcOp, rewriter, memrefToArgIdx, edgeBuilder,
                              memInfo)))
    return failure();

  // First round of bb-tagging so that newly inserted Dynamatic memory ports
  // get tagged with the BB they belong to (required by memory interface
  // instantiation logic)
  idBasicBlocks(funcOp, rewriter);

  // Create the memory interface according to the algorithm from FPGA'23. This
  // functions introduce new data dependencies that are then passed to FTD for
  // correctly delivering data between them like any real data dependencies
  if (failed(verifyAndCreateMemInterfaces(funcOp, rewriter, memInfo)))
    return failure();

  // Convert the constants and undefined values from the `arith` dialect to
  // the `handshake` dialect, while also using the start value as their
  // control value
  if (failed(convertConstants(rewriter, funcOp, namer)) ||
      failed(convertUndefinedValues(rewriter, funcOp, namer)))
    return failure();

  // id basic block
  idBasicBlocks(funcOp, rewriter);

  // Annotate the IR with the CFG information
  cfg::annotateCFG(funcOp, funcOp.getBody(), [&](Value cond) {
    return cfg::getConditionName(cond, namer);
  });

  if (failed(flattenAndTerminate(funcOp, rewriter, argReplacements)))
    return failure();

  return success();
}

namespace dynamatic::experimental::ftd {
template struct FtdConvertIndexCast<arith::IndexCastOp, handshake::ExtSIOp>;
template struct FtdConvertIndexCast<arith::IndexCastUIOp, handshake::ExtUIOp>;
} // namespace dynamatic::experimental::ftd
