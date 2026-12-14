//===- HandshakeOps.cpp - Handshake operations ------------------*- C++ -*-===//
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
// This file contains the declaration of the Handshake operations struct.
//
//===----------------------------------------------------------------------===//

#include "dynamatic/Dialect/Handshake/HandshakeOps.h"
#include "dynamatic/Dialect/Handshake/HandshakeAttributes.h"
#include "dynamatic/Dialect/Handshake/HandshakeDialect.h"
#include "dynamatic/Dialect/Handshake/HandshakeInterfaces.h"
#include "dynamatic/Dialect/Handshake/HandshakeTypes.h"
#include "dynamatic/Support/CFG.h"
#include "dynamatic/Support/LLVM.h"
#include "dynamatic/Support/Utils/Utils.h"
#include "mlir/IR/Attributes.h"
#include "mlir/IR/Builders.h"
#include "mlir/IR/BuiltinAttributeInterfaces.h"
#include "mlir/IR/BuiltinTypes.h"
#include "mlir/IR/Diagnostics.h"
#include "mlir/IR/OpDefinition.h"
#include "mlir/IR/OpImplementation.h"
#include "mlir/IR/PatternMatch.h"
#include "mlir/IR/Value.h"
#include "mlir/IR/ValueRange.h"
#include "mlir/Interfaces/FunctionImplementation.h"
#include "mlir/Support/LogicalResult.h"
#include "mlir/Transforms/InliningUtils.h"
#include "llvm/ADT/DenseSet.h"
#include "llvm/ADT/STLExtras.h"
#include "llvm/ADT/SmallVector.h"
#include "llvm/ADT/TypeSwitch.h"
#include "llvm/Support/ErrorHandling.h"
#include <algorithm>
#include <array>
#include <cassert>
#include <map>

using namespace mlir;
using namespace dynamatic;
using namespace dynamatic::handshake;

static ParseResult parseHandshakeType(OpAsmParser &parser, Type &type) {
  return parser.parseCustomTypeWithFallback(type, [&](Type &ty) -> ParseResult {
    if ((ty = handshake::detail::jointHandshakeTypeParser(parser)))
      return success();
    return failure();
  });
}

static ParseResult parseHandshakeTypes(OpAsmParser &parser,
                                       SmallVectorImpl<Type> &types) {
  do {
    if (parseHandshakeType(parser, types.emplace_back()))
      return failure();
  } while (!parser.parseOptionalComma());
  return success();
}

/// Parser for the `custom<SimpleControl>` Tablegen directive.
static ParseResult parseSimpleControl(OpAsmParser &parser, Type &type) {
  // No parsing needed.

  // Make ControlType without any extra signals
  type = ControlType::get(parser.getContext());
  return success();
}

static void printHandshakeType(OpAsmPrinter &printer, Operation * /*op*/,
                               Type type) {
  if (auto controlType = dyn_cast<handshake::ControlType>(type)) {
    controlType.print(printer);
  } else if (auto channelType = dyn_cast<handshake::ChannelType>(type)) {
    channelType.print(printer);
  } else {
    llvm_unreachable("not a handshake type");
  }
}

static void printHandshakeTypes(OpAsmPrinter &printer, Operation * /*op*/,
                                TypeRange types) {
  if (types.empty())
    return;
  for (Type ty : types.drop_back()) {
    printHandshakeType(printer, nullptr, ty);
    printer << ", ";
  }
  printHandshakeType(printer, nullptr, types.back());
}

/// Printer for the `custom<SimpleControl>` Tablegen directive.
static void printSimpleControl(OpAsmPrinter &, Operation *, Type) {
  // No printing needed.
}

static void printHandshakeType(OpAsmPrinter &printer, Type type) {
  printHandshakeType(printer, nullptr, type);
}

/// Parser for the `custom<RaceType>` Tablegen directive: the result's type,
/// and with it the inputs': a race's tokens are channels of its result's type
/// and its flags one-bit channels, so no operand type is written.
static ParseResult
parseRaceType(OpAsmParser &parser, Type &resultType,
              ArrayRef<OpAsmParser::UnresolvedOperand> tokens,
              ArrayRef<OpAsmParser::UnresolvedOperand> flags,
              SmallVectorImpl<Type> &tokenTypes,
              SmallVectorImpl<Type> &flagTypes) {
  if (parseHandshakeType(parser, resultType))
    return failure();
  tokenTypes.assign(tokens.size(), resultType);
  flagTypes.assign(flags.size(),
                   ChannelType::get(IntegerType::get(parser.getContext(), 1)));
  return success();
}

/// Printer for the `custom<RaceType>` Tablegen directive.
static void printRaceType(OpAsmPrinter &printer, Operation *, Type resultType,
                          OperandRange, OperandRange, TypeRange, TypeRange) {
  printHandshakeType(printer, nullptr, resultType);
}

static ParseResult parseSingleTypedHandshakeOp(
    OpAsmParser &parser, OpAsmParser::UnresolvedOperand &operand,
    NamedAttrList &attributes, Type &type, SmallVectorImpl<Type> &resTypes) {
  // Parse the operation's size between square brackets
  unsigned size;
  if (parser.parseLSquare() || parser.parseInteger(size) ||
      parser.parseRSquare())
    return failure();

  // Parse the single operand and attribute dictionnary
  if (parser.parseOperand(operand) || parser.parseOptionalAttrDict(attributes))
    return failure();

  // Parse the single handshake type common to all operands and results
  if (parser.parseColon() || parseHandshakeType(parser, type))
    return failure();
  resTypes.assign(size, type);
  return success();
}

static void printSingleTypedHandshakeOp(OpAsmPrinter &printer, Operation *op,
                                        Value operand,
                                        DictionaryAttr attributes, Type type,
                                        TypeRange resTypes) {
  printer << "[" << resTypes.size() << "] " << operand;
  printer.printOptionalAttrDict(attributes.getValue());
  printer << " : ";
  printHandshakeType(printer, type);
}

/// Verifies whether an indexing value is wide enough to index into a provided
/// number of operands.
static LogicalResult verifyIndexWideEnough(Operation *op, Value indexVal,
                                           uint64_t numOperands) {
  auto idxType = dyn_cast<handshake::ChannelType>(indexVal.getType());
  if (!idxType) {
    return op->emitError() << "expected index value to be of type "
                              "handshake::ChannelType, but got "
                           << indexVal.getType();
  }
  unsigned idxWidth = idxType.getDataBitWidth();

  // Check whether the bitwidth can support the provided number of operands
  if (idxWidth < 64) {
    uint64_t maxNumOperands = (uint64_t)1 << idxWidth;
    if (numOperands > maxNumOperands) {
      return op->emitError()
             << "bitwidth of indexing value is " << idxWidth
             << ", which can index into " << maxNumOperands
             << " operands, but found " << numOperands << " operands";
    }
  }
  return success();
}

static bool isControlCheckTypeAndOperand(Type dataType, Value operand) {
  // The operation is a control operation if its operand data type is a
  // control-only channel
  if (isa<handshake::ControlType>(dataType))
    return true;

  // Otherwise, the operation is a control operation if the operation's
  // operand originates from the control network
  auto *defOp = operand.getDefiningOp();
  return isa_and_nonnull<ControlMergeOp>(defOp) &&
         operand == defOp->getResult(0);
}

IntegerType
dynamatic::handshake::getOptimizedIndexValType(OpBuilder &builder,
                                               unsigned numToIndex) {
  return builder.getIntegerType(std::max(
      1U, APInt(APInt::APINT_BITS_PER_WORD, numToIndex).ceilLogBase2()));
}

//===----------------------------------------------------------------------===//
// TableGen'd canonicalization patterns
//===----------------------------------------------------------------------===//

static unsigned getDataBitWidth(Value val) {
  return cast<handshake::ChannelType>(val.getType()).getDataBitWidth();
}

static IntegerAttr constantFoldExt(Operation *op, Attribute attr) {
  auto integerAttr = cast<IntegerAttr>(attr);
  if (auto extUI = dyn_cast<ExtUIOp>(op))
    return IntegerAttr::get(
        extUI.getType().getDataType(),
        integerAttr.getValue().zext(extUI.getType().getDataBitWidth()));

  if (auto extSI = dyn_cast<ExtSIOp>(op))
    return IntegerAttr::get(
        extSI.getType().getDataType(),
        integerAttr.getValue().sext(extSI.getType().getDataBitWidth()));

  llvm_unreachable("only expected extui and extsi");
}

static IntegerAttr constantFoldTruncI(Type resultType, Attribute attr) {
  unsigned bitwidth = cast<ChannelType>(resultType).getDataBitWidth();
  return IntegerAttr::get(IntegerType::get(resultType.getContext(), bitwidth),
                          cast<IntegerAttr>(attr).getValue().trunc(bitwidth));
}

namespace {
#include "lib/Dialect/Handshake/HandshakeCanonicalization.inc"
} // namespace

void handshake::HandshakeDialect::getCanonicalizationPatterns(
    RewritePatternSet &set) const {
  populateWithGenerated(set);
}

//===----------------------------------------------------------------------===//
// MergeOp
//===----------------------------------------------------------------------===//

OpResult FirstOp::getDataResult() { return cast<OpResult>(getResult()); }

//===----------------------------------------------------------------------===//
// PriorityOp
//===----------------------------------------------------------------------===//

/// The three channels are one type already (AllTypesMatch); what is left is
/// that the type carries an answer. A zero payload is "nothing selected" and
/// a winner is told from a loser by being non-zero, so a control channel
/// would decide nothing; and the RTL holds the payload alone, so extra
/// signals would be dropped rather than carried.
LogicalResult PriorityOp::verify() {
  auto channel = dyn_cast<ChannelType>(getResult().getType());
  if (!channel)
    return emitOpError()
           << "decides on its payload (zero is 'nothing selected'), so its "
              "channels carry data; a dataless priority would be a join";
  if (!isa<IntegerType>(channel.getDataType()))
    return emitOpError() << "compares its high input with zero, so the "
                            "payload is an integer, not "
                         << channel.getDataType();
  if (!channel.getExtraSignals().empty())
    return emitOpError() << "holds the payload alone; a channel with extra "
                            "signals would lose them";
  return success();
}

//===----------------------------------------------------------------------===//
// RaceOp
//===----------------------------------------------------------------------===//

/// The keys a candidate's dictionary may have.
static constexpr llvm::StringLiteral kRacePayload = "payload",
                                     kRaceToken = "token", kRaceFlags = "flags",
                                     kRaceUnless = "unless",
                                     kRaceAfter = "after";

/// The candidates of `attr`, a race `width` bits wide with `numTokens` and
/// `numFlags` inputs, or the first thing wrong with them, said through
/// `emit`.
static FailureOr<SmallVector<RaceCandidate>>
decodeRaceCandidates(ArrayAttr attr, unsigned width,
                     llvm::function_ref<InFlightDiagnostic()> emit) {
  SmallVector<RaceCandidate> list;
  for (auto [k, entry] : llvm::enumerate(attr)) {
    auto dict = dyn_cast<DictionaryAttr>(entry);
    if (!dict)
      return emit() << "candidate " << k << " is not a dictionary", failure();
    RaceCandidate cand;
    bool sawPayload = false;
    for (NamedAttribute field : dict) {
      StringRef key = field.getName().getValue();
      if (key == kRacePayload) {
        auto value = dyn_cast<IntegerAttr>(field.getValue());
        if (!value)
          return emit() << "candidate " << k << "'s payload is not an integer",
                 failure();
        APInt bits = value.getValue();
        if (bits.getActiveBits() > width)
          return emit() << "candidate " << k << "'s payload "
                        << llvm::toString(bits, 10, /*Signed=*/false)
                        << " does not fit the result's " << width << " bits",
                 failure();
        cand.payload = bits.zextOrTrunc(width);
        sawPayload = true;
        continue;
      }
      if (key == kRaceToken) {
        // An index, read unsigned whatever the attribute's type (`1 : i1` is
        // input 1); one past 32 bits is no input's.
        auto value = dyn_cast<IntegerAttr>(field.getValue());
        if (!value || value.getValue().getActiveBits() > 32)
          return emit() << "candidate " << k
                        << "'s token is not an input's index",
                 failure();
        cand.token = value.getValue().getZExtValue();
        continue;
      }
      SmallVector<unsigned> *into = key == kRaceFlags    ? &cand.flags
                                    : key == kRaceUnless ? &cand.unless
                                    : key == kRaceAfter  ? &cand.after
                                                         : nullptr;
      if (!into)
        return emit() << "candidate " << k << " has a field '" << key
                      << "'; a candidate has payload or token, and flags, "
                         "unless and after",
               failure();
      auto indices = dyn_cast<DenseI64ArrayAttr>(field.getValue());
      if (!indices)
        return emit() << "candidate " << k << "'s " << key
                      << " is not an array<i64>",
               failure();
      for (int64_t i : indices.asArrayRef()) {
        if (i < 0)
          return emit() << "candidate " << k << "'s " << key
                        << " has a negative index",
                 failure();
        into->push_back(static_cast<unsigned>(i));
      }
    }
    if (sawPayload == cand.isToken())
      return emit() << "candidate " << k
                    << " has to have exactly one of a payload and a token",
             failure();
    if (sawPayload && cand.payload.isZero())
      return emit() << "candidate " << k
                    << "'s payload is zero, the reserved 'nothing selected'",
             failure();
    list.push_back(std::move(cand));
  }
  return list;
}

ArrayAttr dynamatic::handshake::getRaceCandidatesAttr(
    MLIRContext *ctx, unsigned width, ArrayRef<RaceCandidate> candidates) {
  Builder b(ctx);
  // Unsigned, so that a payload prints as the number it is.
  Type payloadType = IntegerType::get(ctx, width, IntegerType::Unsigned);
  auto array = [&](ArrayRef<unsigned> in) {
    SmallVector<int64_t> out(in.begin(), in.end());
    return b.getDenseI64ArrayAttr(out);
  };
  SmallVector<Attribute> entries;
  for (const RaceCandidate &cand : candidates) {
    SmallVector<NamedAttribute> fields;
    if (cand.isToken())
      fields.push_back(
          b.getNamedAttr(kRaceToken, b.getI64IntegerAttr(*cand.token)));
    else
      fields.push_back(b.getNamedAttr(
          kRacePayload,
          IntegerAttr::get(payloadType, cand.payload.zextOrTrunc(width))));
    if (!cand.flags.empty())
      fields.push_back(b.getNamedAttr(kRaceFlags, array(cand.flags)));
    if (!cand.unless.empty())
      fields.push_back(b.getNamedAttr(kRaceUnless, array(cand.unless)));
    if (!cand.after.empty())
      fields.push_back(b.getNamedAttr(kRaceAfter, array(cand.after)));
    entries.push_back(b.getDictionaryAttr(fields));
  }
  return b.getArrayAttr(entries);
}

/// The result is a one-hot-or-zero decision `width` bits wide, the tokens are
/// of its type and the flags one bit, none with extra signals; the
/// candidates name inputs that exist, each input at least once, and their
/// priorities are a strict partial order written out in full (`after`
/// transitively closed and irreflexive, hence acyclic). Candidates of one
/// payload, or of one token input, are alternatives: they read the same
/// flags and differ in `after`.
/// Every candidate reads an input -- one that reads none would win before
/// anything of its round arrived, in a round the unit cannot see start -- and a
/// race of one candidate has a flag (one token alone is a wire). A candidate's
/// `flags` name a flag once, and its `unless` too; a flag in both is allowed:
/// the candidate is never enabled and is refused once the flag arrives, as a
/// nest's guard over P and not P.
LogicalResult RaceOp::verify() {
  auto channel = cast<ChannelType>(getResult().getType());
  auto data = dyn_cast<IntegerType>(channel.getDataType());
  if (!data)
    return emitOpError() << "decides on its payload (zero is 'nothing "
                            "selected'), so the payload is an integer, not "
                         << channel.getDataType();
  if (!channel.getExtraSignals().empty())
    return emitOpError() << "holds payloads alone; a channel with extra "
                            "signals would lose them";
  unsigned width = data.getWidth();
  for (Value token : getTokens())
    if (token.getType() != getResult().getType())
      return emitOpError() << "takes tokens of its result's type "
                           << getResult().getType() << ", not "
                           << token.getType();
  Type flagType = ChannelType::get(IntegerType::get(getContext(), 1));
  for (Value flag : getFlags())
    if (flag.getType() != flagType)
      return emitOpError() << "takes flags of type " << flagType << ", not "
                           << flag.getType();
  if (getNumOperands() == 0)
    return emitOpError() << "has no input";

  FailureOr<SmallVector<RaceCandidate>> decoded = decodeRaceCandidates(
      getCandidates(), width, [&]() { return emitOpError(); });
  if (failed(decoded))
    return failure();
  SmallVector<RaceCandidate> &cands = *decoded;
  unsigned n = cands.size(), numTokens = getTokens().size(),
           numFlags = getFlags().size();
  if (n == 0)
    return emitOpError() << "has no candidate";

  SmallVector<unsigned> tokenUses(numTokens, 0), flagUses(numFlags, 0);
  for (auto [k, cand] : llvm::enumerate(cands)) {
    if (cand.isToken()) {
      if (*cand.token >= numTokens)
        return emitOpError() << "candidate " << k << " is token " << *cand.token
                             << " of " << numTokens;
      ++tokenUses[*cand.token];
    }
    // A list names a flag once (a repeat would change no term). The same
    // flag in both lists is not refused: that candidate is never enabled.
    for (auto [list, name] : {std::make_pair(&cand.flags, kRaceFlags),
                              std::make_pair(&cand.unless, kRaceUnless)}) {
      DenseSet<unsigned> listed;
      for (unsigned f : *list) {
        if (f >= numFlags)
          return emitOpError() << "candidate " << k << " reads flag " << f
                               << " of " << numFlags;
        if (!listed.insert(f).second)
          return emitOpError() << "candidate " << k << " lists flag " << f
                               << " twice in its " << name;
        ++flagUses[f];
      }
    }
    if (!cand.isToken() && cand.flags.empty() && cand.unless.empty())
      return emitOpError() << "candidate " << k
                           << " reads no input: it would win before any "
                              "token of its round arrived";
    DenseSet<unsigned> before;
    for (unsigned j : cand.after) {
      if (j >= n)
        return emitOpError() << "candidate " << k << " is after candidate " << j
                             << " of " << n;
      if (j == k)
        return emitOpError() << "candidate " << k << " is after itself";
      if (!before.insert(j).second)
        return emitOpError()
               << "candidate " << k << " is after candidate " << j << " twice";
    }
  }
  for (auto [t, uses] : llvm::enumerate(tokenUses))
    if (uses == 0)
      return emitOpError() << "token " << t << " is read by no candidate";
  for (auto [f, uses] : llvm::enumerate(flagUses))
    if (uses == 0)
      return emitOpError() << "flag " << f << " is read by no candidate";
  // ALTERNATIVES: candidates of one payload, or of one token input, are one
  // candidate under other predecessors -- a subtree of the nest the race
  // took in at two places -- so they read the same flags and differ in
  // `after`, each list compared as a set. Two over other flags would be two
  // guards of one answer, which no nest makes; two after the same
  // candidates, one candidate written twice.
  auto sameAnswer = [](const RaceCandidate &a, const RaceCandidate &b) {
    if (a.isToken() || b.isToken())
      return a.token == b.token;
    return a.payload == b.payload;
  };
  auto asSet = [](ArrayRef<unsigned> list) {
    SmallVector<unsigned> set(list.begin(), list.end());
    llvm::sort(set);
    return set;
  };
  SmallVector<SmallVector<unsigned>> sortedFlags, sortedUnless, sortedAfter;
  for (const RaceCandidate &cand : cands) {
    sortedFlags.push_back(asSet(cand.flags));
    sortedUnless.push_back(asSet(cand.unless));
    sortedAfter.push_back(asSet(cand.after));
  }
  for (unsigned k = 0; k < n; ++k)
    for (unsigned j = 0; j < k; ++j) {
      if (!sameAnswer(cands[j], cands[k]))
        continue;
      bool sameFlags = sortedFlags[j] == sortedFlags[k] &&
                       sortedUnless[j] == sortedUnless[k];
      if (sameFlags && sortedAfter[j] != sortedAfter[k])
        continue;
      InFlightDiagnostic diag = emitOpError() << "candidates " << j << " and "
                                              << k << " are ";
      if (cands[k].isToken())
        diag << "token " << *cands[k].token;
      else
        diag << "payload "
             << llvm::toString(cands[k].payload, 10, /*Signed=*/false);
      if (!sameFlags)
        return diag << " over other flags: the alternatives of one answer "
                       "read the same flags";
      return diag << " after the same candidates: the alternatives of one "
                     "answer differ in their `after`";
    }
  // Transitively closed: what must be refused before j must be refused
  // before every candidate after j. With no candidate after itself, the
  // order is then acyclic too (a cycle would put its members after
  // themselves).
  for (auto [k, cand] : llvm::enumerate(cands)) {
    DenseSet<unsigned> before(cand.after.begin(), cand.after.end());
    for (unsigned j : cand.after)
      for (unsigned i : cands[j].after)
        if (!before.contains(i))
          return emitOpError()
                 << "candidate " << k << " is after candidate " << j
                 << ", which is after candidate " << i << ", but candidate "
                 << k << " is not after " << i
                 << ": `after` lists every candidate with priority, "
                    "transitively";
  }
  if (n == 1 && cands.front().flags.empty() && cands.front().unless.empty())
    return emitOpError() << "is one token and nothing else: a wire";
  return success();
}

SmallVector<RaceCandidate> RaceOp::getCandidateList() {
  unsigned width =
      cast<IntegerType>(cast<ChannelType>(getResult().getType()).getDataType())
          .getWidth();
  FailureOr<SmallVector<RaceCandidate>> decoded = decodeRaceCandidates(
      getCandidates(), width, [&]() { return emitOpError(); });
  assert(succeeded(decoded) && "a verified race decodes");
  return std::move(*decoded);
}

std::string RaceOp::getCandidatesEncoding() {
  std::string text;
  llvm::raw_string_ostream os(text);
  auto field = [&](char letter, ArrayRef<unsigned> list) {
    if (list.empty())
      return;
    os << ':' << letter;
    llvm::interleave(list, os, ",");
  };
  for (auto [k, cand] : llvm::enumerate(getCandidateList())) {
    if (k)
      os << '/';
    if (cand.isToken())
      os << 't' << *cand.token;
    else
      os << 'p' << llvm::toString(cand.payload, 10, /*Signed=*/false);
    field('f', cand.flags);
    field('u', cand.unless);
    field('a', cand.after);
  }
  return text;
}

//===----------------------------------------------------------------------===//
// CommitOp
//===----------------------------------------------------------------------===//

/// A wire of any width, dataless included; the RTL passes the valid, the
/// ready and the payload, and nothing else.
LogicalResult CommitOp::verify() {
  if (auto channel = dyn_cast<ChannelType>(getIns().getType());
      channel && !channel.getExtraSignals().empty())
    return emitOpError() << "passes its payload alone; a channel with extra "
                            "signals would lose them";
  return success();
}

//===----------------------------------------------------------------------===//
// StandInOp
//===----------------------------------------------------------------------===//

/// What the unit sends for a stopped producer is the zero of the channel's
/// type, so the type has one: an integer payload, held alone. And it is told
/// when the producer was stopped: at least one kill.
LogicalResult StandInOp::verify() {
  if (getKills().empty())
    return emitOpError()
           << "answers for a producer a commit stops, so it takes at least "
              "one kill (a commit's); it takes none";
  auto channel = dyn_cast<ChannelType>(getOuts().getType());
  if (!channel)
    return emitOpError()
           << "answers zero for a stopped producer, so its channel carries "
              "data; a dataless stand-in would send a token nobody asked for";
  if (!isa<IntegerType>(channel.getDataType()))
    return emitOpError() << "answers the zero of an integer, not of "
                         << channel.getDataType();
  if (!channel.getExtraSignals().empty())
    return emitOpError() << "passes its payload alone; a channel with extra "
                            "signals would lose them";
  return success();
}

OpResult MergeOp::getDataResult() { return cast<OpResult>(getResult()); }

//===----------------------------------------------------------------------===//
// MuxOp
//===----------------------------------------------------------------------===//

bool MuxOp::isControl() {
  return isa<handshake::ControlType>(getResult().getType());
}

ParseResult MuxOp::parse(OpAsmParser &parser, OperationState &result) {
  OpAsmParser::UnresolvedOperand selectOperand;
  SmallVector<OpAsmParser::UnresolvedOperand, 4> dataOperands;
  handshake::ChannelType selectType;
  llvm::SMLoc allOperandLoc = parser.getCurrentLocation();

  // Parse until the type of the select operand
  if (parser.parseOperand(selectOperand) || parser.parseLSquare() ||
      parser.parseOperandList(dataOperands) || parser.parseRSquare() ||
      parser.parseOptionalAttrDict(result.attributes) || parser.parseColon() ||
      parser.parseCustomTypeWithFallback(selectType) || parser.parseComma() ||
      parser.parseLSquare())
    return failure();

  int numDataOperands = dataOperands.size();

  // Parse the data operands types
  SmallVector<Type> dataOperandsTypes(numDataOperands);
  for (int i = 0; i < numDataOperands; i++) {
    if (i > 0) {
      if (parser.parseComma())
        return failure();
    }
    if (parseHandshakeType(parser, dataOperandsTypes[i]))
      return failure();
  }

  // Parse the result type
  Type resultType;
  if (parser.parseRSquare() || parser.parseKeyword("to") ||
      parseHandshakeType(parser, resultType))
    return failure();
  result.addTypes(resultType);

  // Fill the result.operands
  return parser.resolveOperands(
      llvm::concat<const OpAsmParser::UnresolvedOperand>(
          ArrayRef<OpAsmParser::UnresolvedOperand>(selectOperand),
          dataOperands),
      llvm::concat<const Type>(ArrayRef<Type>(selectType), dataOperandsTypes),
      allOperandLoc, result.operands);
}

void MuxOp::print(OpAsmPrinter &p) {
  OperandRange operands = getOperands();
  p << ' ' << operands.front();
  p << " [";
  p.printOperands(operands.drop_front());
  p << "]";
  p.printOptionalAttrDict((*this)->getAttrs());
  p << " : ";
  p.printStrippedAttrOrType(getSelectOperand().getType());
  p << ", [";
  int i = 0;
  for (auto op : getDataOperands()) {
    if (i > 0) {
      p << ", ";
    }
    printHandshakeType(p, op.getType());
    i++;
  }
  p << "] to ";
  printHandshakeType(p, getResult().getType());
}

LogicalResult MuxOp::verify() {
  return verifyIndexWideEnough(*this, getSelectOperand(),
                               getDataOperands().size());
}

OpResult MuxOp::getDataResult() { return cast<OpResult>(getResult()); }

//===----------------------------------------------------------------------===//
// ControlMergeOp
//===----------------------------------------------------------------------===//

ParseResult ControlMergeOp::parse(OpAsmParser &parser, OperationState &result) {
  SmallVector<OpAsmParser::UnresolvedOperand, 4> operands;
  llvm::SMLoc allOperandLoc = parser.getCurrentLocation();

  // Parse until just before the operand types
  if (parser.parseLSquare() || parser.parseOperandList(operands) ||
      parser.parseRSquare() ||
      parser.parseOptionalAttrDict(result.attributes) || parser.parseColon() ||
      parser.parseLSquare())
    return failure();

  int numOperands = operands.size();

  // Parse the operand types
  SmallVector<Type> operandTypes(numOperands);
  for (int i = 0; i < numOperands; i++) {
    if (i > 0) {
      if (parser.parseComma())
        return failure();
    }
    if (parseHandshakeType(parser, operandTypes[i]))
      return failure();
  }

  // Parse the return data type
  Type resultDataType;
  if (parser.parseRSquare() || parser.parseKeyword("to") ||
      parseHandshakeType(parser, resultDataType))
    return failure();

  handshake::ChannelType indexType;

  // Parse the index type
  if (parser.parseComma() || parser.parseCustomTypeWithFallback(indexType))
    return failure();

  // Register the result types
  result.addTypes({resultDataType, indexType});

  // Fill the result.operands
  return parser.resolveOperands(operands, operandTypes, allOperandLoc,
                                result.operands);
}

void ControlMergeOp::print(OpAsmPrinter &p) {
  p << " [" << getOperands() << "] ";
  p.printOptionalAttrDict((*this)->getAttrs());
  p << " : [";
  int i = 0;
  for (auto op : getOperands()) {
    if (i > 0) {
      p << ", ";
    }
    printHandshakeType(p, op.getType());
    i++;
  }
  p << "] to ";
  printHandshakeType(p, getResult().getType());
  p << ", ";
  p.printStrippedAttrOrType(getIndex().getType());
}

LogicalResult ControlMergeOp::verify() {
  return verifyIndexWideEnough(*this, getIndex(), getNumOperands());
}

OpResult ControlMergeOp::getDataResult() { return cast<OpResult>(getResult()); }

LogicalResult FuncOp::verify() {
  // If this function is external there is nothing to do.
  if (isExternal())
    return success();

  // Verify that the argument list of the function and the arg list of the
  // entry block line up.  The trait already verified that the number of
  // arguments is the same between the signature and the block.
  auto fnInputTypes = getArgumentTypes();
  Block &entryBlock = front();

  for (unsigned i = 0, e = entryBlock.getNumArguments(); i != e; ++i)
    if (fnInputTypes[i] != entryBlock.getArgument(i).getType())
      return emitOpError("type of entry block argument #")
             << i << '(' << entryBlock.getArgument(i).getType()
             << ") must match the type of the corresponding argument in "
             << "function signature(" << fnInputTypes[i] << ')';

  // Verify that we have a name for each argument and result of this function.
  auto verifyPortNameAttr = [&](StringRef attrName,
                                unsigned numIOs) -> LogicalResult {
    auto portNamesAttr = (*this)->getAttrOfType<ArrayAttr>(attrName);

    if (!portNamesAttr)
      return emitOpError() << "expected attribute '" << attrName << "'.";

    auto portNames = portNamesAttr.getValue();
    if (portNames.size() != numIOs)
      return emitOpError() << "attribute '" << attrName << "' has "
                           << portNames.size()
                           << " entries but is expected to have " << numIOs
                           << ".";

    if (llvm::any_of(portNames,
                     [&](Attribute attr) { return !isa<StringAttr>(attr); }))
      return emitOpError() << "expected all entries in attribute '" << attrName
                           << "' to be strings.";

    return success();
  };
  if (failed(verifyPortNameAttr("argNames", getNumArguments())))
    return failure();
  if (failed(verifyPortNameAttr("resNames", getNumResults())))
    return failure();

  return success();
}

//===----------------------------------------------------------------------===//
// QueueOp
//===----------------------------------------------------------------------===//

/// Looks up one of the occupancy signals on a channel, checking that it runs
/// in the direction that makes sense for it.
static std::optional<handshake::ExtraSignal>
findOccupancySignal(ChannelType channel, StringRef name, bool downstream) {
  for (const handshake::ExtraSignal &extra : channel.getExtraSignals())
    if (extra.name == name && extra.downstream == downstream)
      return extra;
  return std::nullopt;
}

std::optional<handshake::ExtraSignal> QueueOp::getSizeSignal() {
  return findOccupancySignal(cast<ChannelType>(getOuts().getType()), kSizeName,
                             /*downstream=*/true);
}

std::optional<handshake::ExtraSignal> QueueOp::getSpaceSignal() {
  return findOccupancySignal(cast<ChannelType>(getIns().getType()), kSpaceName,
                             /*downstream=*/false);
}

LogicalResult QueueOp::verify() {
  auto insType = cast<ChannelType>(getIns().getType());
  auto outsType = cast<ChannelType>(getOuts().getType());

  // A queue carries tokens through unchanged; only the occupancy signals
  // differ between its two sides.
  if (insType.getDataType() != outsType.getDataType())
    return emitOpError("passes tokens through unchanged, so its input and "
                       "output data types must match, but got ")
           << insType.getDataType() << " and " << outsType.getDataType();

  unsigned width = getOccupancyWidth();
  auto checkWidth = [&](const handshake::ExtraSignal &extra,
                        StringRef what) -> LogicalResult {
    if (extra.getBitWidth() != width)
      return emitOpError()
             << "'" << what << "' counts from 0 to " << getNumSlots()
             << " inclusive, which needs " << width << " bits, but it is "
             << extra.getBitWidth() << " wide";
    return success();
  };

  if (auto size = getSizeSignal())
    if (failed(checkWidth(*size, kSizeName)))
      return failure();
  if (auto space = getSpaceSignal())
    if (failed(checkWidth(*space, kSpaceName)))
      return failure();

  // A signal carried in the wrong direction is almost certainly a mistake
  // rather than an unrelated signal that happens to share the name: `size` is
  // published by the queue to whoever reads from it, `space` back to whoever
  // writes.
  if (findOccupancySignal(insType, kSizeName, /*downstream=*/true) ||
      findOccupancySignal(outsType, kSpaceName, /*downstream=*/false))
    return emitOpError("'size' belongs on the output channel and 'space' on "
                       "the input channel; they are published in opposite "
                       "directions");

  // The tokens held at reset are the queue's contents like any other: no more
  // than it has slots, and each of the type it carries, exactly. A literal of
  // another width or kind is refused rather than converted here: the producer
  // of the IR knows how its source language converts, this op does not.
  if (ArrayAttr tokens = getInitialTokensAttr()) {
    if (tokens.size() > getNumSlots())
      return emitOpError() << "holds " << tokens.size()
                           << " initial tokens but has " << getNumSlots()
                           << " slots";
    Type dataType = insType.getDataType();
    for (auto [idx, token] : llvm::enumerate(tokens)) {
      auto typed = dyn_cast<TypedAttr>(token);
      if (!typed || !isa<IntegerAttr, FloatAttr>(token) ||
          typed.getType() != dataType)
        return emitOpError() << "initial token #" << idx << " (" << token
                             << ") is not an integer or float attribute of "
                                "the channel's data type "
                             << dataType;
    }
  }

  return success();
}

//===----------------------------------------------------------------------===//
// ViewQueueOp
//===----------------------------------------------------------------------===//

/// Whether `list` is a strictly increasing list of indices below `bound`.
static bool isIndexList(ArrayRef<int64_t> list, int64_t bound) {
  for (auto [pos, idx] : llvm::enumerate(list))
    if (idx < 0 || idx >= bound || (pos > 0 && list[pos - 1] >= idx))
      return false;
  return true;
}

void ViewQueueOp::inferResults(Type tokenType, int64_t numSlots,
                               ArrayRef<int64_t> rates,
                               ArrayRef<int64_t> serial, int64_t peek,
                               bool view, SmallVectorImpl<Type> &types,
                               SmallVectorImpl<int32_t> &segments) {
  MLIRContext *ctx = tokenType.getContext();
  unsigned tokenBits = cast<ChannelType>(tokenType).getDataBitWidth();
  unsigned countBits = countWidth(numSlots);
  auto integer = [&](uint64_t bits) -> Type {
    return ChannelType::get(IntegerType::get(ctx, bits));
  };
  Type control = ControlType::get(ctx);
  size_t start = types.size();
  auto close = [&]() {
    segments.push_back(static_cast<int32_t>(types.size() - start));
    start = types.size();
  };
  // outs: one token, or the rate's tokens side by side
  for (auto [reader, rate] : llvm::enumerate(rates))
    types.push_back(rate == 1 || llvm::is_contained(serial, (int64_t)reader)
                        ? tokenType
                        : integer((uint64_t)rate * tokenBits));
  close();
  types.append(rates.size(), control); // took
  close();
  if (view)
    types.push_back(integer(countBits + (uint64_t)peek * tokenBits));
  close();
}

void ViewQueueOp::build(OpBuilder &odsBuilder, OperationState &odsState,
                        Value ins, ValueRange takes, Value ask,
                        int64_t numSlots, ArrayRef<int64_t> rates,
                        ArrayRef<int64_t> serial, ArrayRef<int64_t> waitWhole,
                        int64_t peek) {
  odsState.addOperands(ins);
  odsState.addOperands(takes);
  if (ask)
    odsState.addOperands(ask);
  Properties &props = odsState.getOrAddProperties<Properties>();
  llvm::copy(
      ArrayRef<int32_t>({1, static_cast<int32_t>(takes.size()), ask ? 1 : 0}),
      props.operandSegmentSizes.begin());
  props.numSlots = odsBuilder.getI64IntegerAttr(numSlots);
  // the defaults are left out, as the printer leaves them out
  if (!rates.empty())
    props.rates = odsBuilder.getDenseI64ArrayAttr(rates);
  if (!serial.empty())
    props.serial = odsBuilder.getDenseI64ArrayAttr(serial);
  if (!waitWhole.empty())
    props.waitWhole = odsBuilder.getDenseI64ArrayAttr(waitWhole);
  if (peek)
    props.peek = odsBuilder.getI64IntegerAttr(peek);
  SmallVector<Type> types;
  SmallVector<int32_t> segments;
  inferResults(ins.getType(), numSlots, rates, serial, peek, (bool)ask, types,
               segments);
  odsState.addTypes(types);
  llvm::copy(segments, props.resultSegmentSizes.begin());
}

ParseResult ViewQueueOp::parse(OpAsmParser &parser, OperationState &result) {
  using Operand = OpAsmParser::UnresolvedOperand;
  Operand ins;
  SmallVector<Operand> takes, ask;
  llvm::SMLoc loc = parser.getCurrentLocation();
  if (parser.parseOperand(ins))
    return failure();
  // the groups, each after its keyword and in this order
  auto group = [&](StringRef keyword, SmallVectorImpl<Operand> &operands,
                   bool single) -> ParseResult {
    if (failed(parser.parseOptionalKeyword(keyword)))
      return success();
    llvm::SMLoc at = parser.getCurrentLocation();
    if (parser.parseOperandList(operands, OpAsmParser::Delimiter::Paren))
      return failure();
    if (operands.empty() || (single && operands.size() != 1))
      return parser.emitError(at) << "'" << keyword << "' takes "
                                  << (single ? "one operand" : "operands");
    return success();
  };
  if (group("take", takes, false) || group("ask", ask, true))
    return failure();
  Type insType;
  if (parser.parseOptionalAttrDict(result.attributes) || parser.parseColon() ||
      parseHandshakeType(parser, insType))
    return failure();
  auto channel = dyn_cast<ChannelType>(insType);
  if (!channel)
    return parser.emitError(loc, "the pushes are a channel, not ") << insType;

  // The result types follow from the attributes; refuse here what they
  // could not be computed from, and leave the rest to the verifier.
  NamedAttrList &attrs = result.attributes;
  auto slotsAttr = dyn_cast_or_null<IntegerAttr>(attrs.get("numSlots"));
  if (!slotsAttr || slotsAttr.getInt() < 0)
    return parser.emitError(loc, "expects 'numSlots', an integer of 0 or more");
  auto array = [&](StringRef name, ArrayRef<int64_t> &values) -> ParseResult {
    Attribute attr = attrs.get(name);
    if (!attr)
      return success();
    auto dense = dyn_cast<DenseI64ArrayAttr>(attr);
    if (!dense)
      return parser.emitError(loc)
             << "expects '" << name << "' to be an array<i64: ...>";
    values = dense.asArrayRef();
    return success();
  };
  ArrayRef<int64_t> rates, serial;
  if (array("rates", rates) || array("serial", serial))
    return failure();
  int64_t peek = 0;
  if (Attribute attr = attrs.get("peek")) {
    auto peekAttr = dyn_cast<IntegerAttr>(attr);
    if (!peekAttr || peekAttr.getInt() < 0)
      return parser.emitError(loc, "expects 'peek' to be an integer of 0 or "
                                   "more");
    peek = peekAttr.getInt();
  }
  uint64_t bits = channel.getDataBitWidth();
  for (int64_t rate : rates)
    if (rate < 1 || (uint64_t)rate * bits > IntegerType::kMaxWidth)
      return parser.emitError(loc) << "a reader's rate of " << rate
                                   << " tokens of " << bits << " bits";
  if ((uint64_t)peek * bits + 64 > IntegerType::kMaxWidth)
    return parser.emitError(loc) << "a view of " << peek << " tokens";

  SmallVector<Type> types;
  SmallVector<int32_t> segments;
  inferResults(insType, slotsAttr.getInt(), rates, serial, peek, !ask.empty(),
               types, segments);
  result.addTypes(types);
  Properties &props = result.getOrAddProperties<Properties>();
  llvm::copy(segments, props.resultSegmentSizes.begin());
  llvm::copy(ArrayRef<int32_t>({1, static_cast<int32_t>(takes.size()),
                                static_cast<int32_t>(ask.size())}),
             props.operandSegmentSizes.begin());

  Type control = ControlType::get(parser.getContext());
  if (parser.resolveOperand(ins, insType, result.operands) ||
      parser.resolveOperands(takes, control, result.operands) ||
      parser.resolveOperands(ask, control, result.operands))
    return failure();
  return success();
}

void ViewQueueOp::print(OpAsmPrinter &p) {
  p << " " << getIns();
  auto group = [&](StringRef keyword, ValueRange operands) {
    if (operands.empty())
      return;
    p << " " << keyword << "(";
    p.printOperands(operands);
    p << ")";
  };
  group("take", getTakes());
  group("ask", getODSOperands(2));
  // the segments follow from the groups, and the defaults are left out
  SmallVector<StringRef> elided = {getOperandSegmentSizeAttr(),
                                   getResultSegmentSizeAttr()};
  if (getRates().empty())
    elided.push_back(getRatesAttrName());
  if (getSerial().empty())
    elided.push_back(getSerialAttrName());
  if (getWaitWhole().empty())
    elided.push_back(getWaitWholeAttrName());
  if (getPeek() == 0)
    elided.push_back(getPeekAttrName());
  p.printOptionalAttrDict((*this)->getAttrs(), elided);
  p << " : ";
  printHandshakeType(p, getIns().getType());
}

bool ViewQueueOp::takesSerially(unsigned reader) {
  return llvm::is_contained(getSerial(), (int64_t)reader);
}

bool ViewQueueOp::waitsForWholeRate(unsigned reader) {
  return llvm::is_contained(getWaitWhole(), (int64_t)reader);
}

std::string ViewQueueOp::getReadersEncoding() {
  if (getRates().empty())
    return "none";
  std::string text;
  for (auto [reader, rate] : llvm::enumerate(getRates())) {
    if (reader)
      text += ",";
    text += std::to_string(rate);
    if (takesSerially(reader))
      text += "s";
    if (waitsForWholeRate(reader))
      text += "w";
  }
  return text;
}

std::string ViewQueueOp::getOperandName(unsigned idx) {
  assert(idx < getNumOperands() && "index too high");
  auto in = [&](unsigned group) {
    auto [start, length] = getODSOperandIndexAndLength(group);
    return idx >= start && idx < start + length ? std::optional(idx - start)
                                                : std::nullopt;
  };
  if (in(0))
    return "ins";
  if (auto i = in(1))
    return "take" + std::to_string(*i);
  assert(in(2) && "no operand past the ask");
  return "cask";
}

std::string ViewQueueOp::getResultName(unsigned idx) {
  assert(idx < getNumResults() && "index too high");
  auto in = [&](unsigned group) {
    auto [start, length] = getODSResultIndexAndLength(group);
    return idx >= start && idx < start + length ? std::optional(idx - start)
                                                : std::nullopt;
  };
  if (auto i = in(0))
    return "outs" + std::to_string(*i);
  if (auto i = in(1))
    return "took" + std::to_string(*i);
  assert(in(2) && "no result past the view");
  return "cview";
}

LogicalResult ViewQueueOp::verify() {
  auto insType = cast<ChannelType>(getIns().getType());
  if (insType.getNumExtraSignals())
    return emitOpError("carries no extra signal, but its pushes are ")
           << insType;
  if (insType.getDataBitWidth() == 0)
    return emitOpError("carries tokens of at least one bit");
  for (Value control : getOperands().drop_front())
    if (cast<ControlType>(control.getType()).getNumExtraSignals())
      return emitOpError("carries no extra signal, but a request is ")
             << control.getType();
  int64_t slots = getNumSlots();

  // the readers: the writer is plain, so a queue whose reader is plain too
  // is a plain FIFO
  ArrayRef<int64_t> rates = getRates();
  if (getTakes().size() != rates.size())
    return emitOpError() << "has " << getTakes().size() << " take requests but "
                         << rates.size() << " rates: one rate per reader";
  if (rates.empty())
    return emitOpError("has no reader that takes: its writer is plain, and a "
                       "plain FIFO is a handshake.queue");
  // With no slot the token stays on `ins` until a take passes it on: one
  // token a take, in the cycle the take is granted.
  for (auto [reader, rate] : llvm::enumerate(rates)) {
    if (slots == 0 && rate != 1)
      return emitOpError() << "reader " << reader << " takes " << rate
                           << " tokens, but a view with no slot passes one "
                              "token a take";
    if (slots > 0 && (rate < 1 || rate > slots))
      return emitOpError() << "reader " << reader << " takes " << rate
                           << " tokens, but a take is of 1 to numSlots ("
                           << slots << ") tokens";
  }
  if (!isIndexList(getSerial(), rates.size()))
    return emitOpError("'serial' lists readers, in increasing order");
  if (!isIndexList(getWaitWhole(), rates.size()))
    return emitOpError("'waitWhole' lists readers, in increasing order");
  if (slots == 0 && !getWaitWhole().empty())
    return emitOpError() << "reader " << getWaitWhole().front()
                         << " waits for its whole rate, but a view with no "
                            "slot passes one token a take";
  if (slots == 0 && !getSerial().empty())
    return emitOpError() << "reader " << getSerial().front()
                         << " takes serially, but a view with no slot passes "
                            "one token a take";
  for (int64_t reader : getWaitWhole())
    if (!takesSerially(reader))
      return emitOpError() << "reader " << reader
                           << " waits for its whole rate, which only a "
                              "serial take does: it is not in 'serial'";
  if ((bool)getAsk() != (bool)getView())
    return emitOpError("answers an ask on 'view': both or neither");
  if (slots == 0 && getPeek() > 1)
    return emitOpError() << "peeks at " << getPeek()
                         << " tokens, but a view with no slot shows at most "
                            "the token on 'ins'";
  if (slots > 0 && (int64_t)getPeek() > slots)
    return emitOpError() << "peeks at " << getPeek()
                         << " tokens, more than its " << slots << " slots";
  if (getPeek() && !getAsk())
    return emitOpError("peeks at tokens only in the answer to an ask");

  // the results, as the attributes give them
  SmallVector<Type> types;
  SmallVector<int32_t> segments;
  inferResults(insType, slots, rates, getSerial(), getPeek(), (bool)getAsk(),
               types, segments);
  if (!llvm::equal(getResultTypes(), types)) {
    InFlightDiagnostic diag = emitOpError("results must be ");
    llvm::interleaveComma(types, diag);
    return diag << " for its attributes and pushes of type " << insType;
  }
  return success();
}

//===----------------------------------------------------------------------===//
// StateStoreOp
//===----------------------------------------------------------------------===//

void StateStoreOp::inferResults(MLIRContext *ctx, ArrayRef<int64_t> fieldWidths,
                                ArrayAttr fieldInits, ArrayAttr readFields,
                                unsigned numWritePorts,
                                SmallVectorImpl<Type> &types,
                                SmallVectorImpl<int32_t> &segments) {
  size_t start = types.size();
  for (Attribute entry : readFields) {
    // A field the store does not have, or a read of no field, still gets a
    // type here (a bit), so that the verifier can say what is wrong.
    // A float field answered alone travels as its type; beside other
    // fields it counts its bits here, and the verifier refuses the port.
    uint64_t bits = 0;
    Type real;
    if (auto fields = dyn_cast<DenseI64ArrayAttr>(entry)) {
      for (int64_t field : fields.asArrayRef())
        bits += field >= 0 && (size_t)field < fieldWidths.size() &&
                        fieldWidths[field] > 0
                    ? (uint64_t)fieldWidths[field]
                    : 1;
      if (fields.size() == 1 && fieldInits && fields[0] >= 0 &&
          (size_t)fields[0] < fieldInits.size())
        real = floatFieldType(fieldInits[fields[0]]);
    }
    if (real) {
      types.push_back(ChannelType::get(real));
      continue;
    }
    bits = std::clamp<uint64_t>(bits, 1, IntegerType::kMaxWidth);
    types.push_back(ChannelType::get(IntegerType::get(ctx, bits)));
  }
  segments.push_back(static_cast<int32_t>(types.size() - start));
  types.append(numWritePorts, ControlType::get(ctx));
  segments.push_back(static_cast<int32_t>(numWritePorts));
}

void StateStoreOp::build(OpBuilder &odsBuilder, OperationState &odsState,
                         ValueRange asks, ValueRange sets, ValueRange nexts,
                         ValueRange gos, ArrayRef<int64_t> fieldWidths,
                         ArrayRef<APInt> fieldInits, int64_t fsmField,
                         ArrayRef<int64_t> fieldArray,
                         ArrayRef<int64_t> fieldElem,
                         ArrayRef<SmallVector<int64_t>> readFields,
                         ArrayRef<int64_t> writeSet,
                         ArrayRef<int64_t> writeNext,
                         ArrayRef<int64_t> writeGo,
                         ArrayRef<SmallVector<int64_t>> writeItems) {
  // each init at its own width: the verifier refuses one that is not the
  // field's, rather than the builder cutting or widening it
  MLIRContext *ctx = odsBuilder.getContext();
  SmallVector<Attribute> inits;
  for (const APInt &init : fieldInits)
    inits.push_back(
        IntegerAttr::get(IntegerType::get(ctx, init.getBitWidth()), init));
  build(odsBuilder, odsState, asks, sets, nexts, gos, fieldWidths,
        ArrayRef<Attribute>(inits), fsmField, fieldArray, fieldElem,
        readFields, writeSet, writeNext, writeGo, writeItems,
        /*writeFloats=*/ArrayRef<SmallVector<int64_t>>());
}

void StateStoreOp::build(OpBuilder &odsBuilder, OperationState &odsState,
                         ValueRange asks, ValueRange sets, ValueRange nexts,
                         ValueRange gos, ArrayRef<int64_t> fieldWidths,
                         ArrayRef<Attribute> fieldInits, int64_t fsmField,
                         ArrayRef<int64_t> fieldArray,
                         ArrayRef<int64_t> fieldElem,
                         ArrayRef<SmallVector<int64_t>> readFields,
                         ArrayRef<int64_t> writeSet,
                         ArrayRef<int64_t> writeNext,
                         ArrayRef<int64_t> writeGo,
                         ArrayRef<SmallVector<int64_t>> writeItems,
                         ArrayRef<SmallVector<int64_t>> writeFloats) {
  MLIRContext *ctx = odsBuilder.getContext();
  odsState.addOperands(asks);
  odsState.addOperands(sets);
  odsState.addOperands(nexts);
  odsState.addOperands(gos);
  Properties &props = odsState.getOrAddProperties<Properties>();
  llvm::copy(ArrayRef<int32_t>({static_cast<int32_t>(asks.size()),
                                static_cast<int32_t>(sets.size()),
                                static_cast<int32_t>(nexts.size()),
                                static_cast<int32_t>(gos.size())}),
             props.operandSegmentSizes.begin());
  auto lists = [&](ArrayRef<SmallVector<int64_t>> values) {
    SmallVector<Attribute> entries;
    for (const SmallVector<int64_t> &value : values)
      entries.push_back(odsBuilder.getDenseI64ArrayAttr(value));
    return odsBuilder.getArrayAttr(entries);
  };
  props.fieldWidths = odsBuilder.getDenseI64ArrayAttr(fieldWidths);
  props.fieldInits = odsBuilder.getArrayAttr(fieldInits);
  // the defaults are left out, as the printer leaves them out
  if (fsmField != -1)
    props.fsmField = odsBuilder.getI64IntegerAttr(fsmField);
  if (!fieldArray.empty())
    props.fieldArray = odsBuilder.getDenseI64ArrayAttr(fieldArray);
  if (!fieldElem.empty())
    props.fieldElem = odsBuilder.getDenseI64ArrayAttr(fieldElem);
  props.readFields = lists(readFields);
  props.writeSet = odsBuilder.getDenseI64ArrayAttr(writeSet);
  props.writeNext = odsBuilder.getDenseI64ArrayAttr(writeNext);
  props.writeGo = odsBuilder.getDenseI64ArrayAttr(writeGo);
  props.writeItems = lists(writeItems);
  // (left out when no port has a float set, as the printer leaves it out)
  if (llvm::any_of(writeFloats, [](const SmallVector<int64_t> &pairs) {
        return !pairs.empty();
      }))
    props.writeFloats = lists(writeFloats);
  SmallVector<Type> types;
  SmallVector<int32_t> segments;
  inferResults(ctx, fieldWidths, props.fieldInits, props.readFields,
               writeSet.size(), types, segments);
  odsState.addTypes(types);
  llvm::copy(segments, props.resultSegmentSizes.begin());
}

ParseResult StateStoreOp::parse(OpAsmParser &parser, OperationState &result) {
  using Operand = OpAsmParser::UnresolvedOperand;
  SmallVector<Operand> asks, sets, nexts, gos;
  SmallVector<Type> setTypes, nextTypes;
  llvm::SMLoc loc = parser.getCurrentLocation();
  // the groups, each after its keyword and in this order; a channel is
  // written with its type, a control alone
  auto controls = [&](StringRef keyword,
                      SmallVectorImpl<Operand> &operands) -> ParseResult {
    if (failed(parser.parseOptionalKeyword(keyword)))
      return success();
    llvm::SMLoc at = parser.getCurrentLocation();
    if (parser.parseOperandList(operands, OpAsmParser::Delimiter::Paren))
      return failure();
    if (operands.empty())
      return parser.emitError(at) << "'" << keyword << "' takes operands";
    return success();
  };
  auto channels = [&](StringRef keyword, SmallVectorImpl<Operand> &operands,
                      SmallVectorImpl<Type> &types) -> ParseResult {
    if (failed(parser.parseOptionalKeyword(keyword)))
      return success();
    llvm::SMLoc at = parser.getCurrentLocation();
    if (parser.parseCommaSeparatedList(
            OpAsmParser::Delimiter::Paren, [&]() -> ParseResult {
              Operand operand;
              Type type;
              llvm::SMLoc typeLoc;
              if (parser.parseOperand(operand) || parser.parseColon())
                return failure();
              typeLoc = parser.getCurrentLocation();
              if (parseHandshakeType(parser, type))
                return failure();
              if (!isa<ChannelType>(type))
                return parser.emitError(typeLoc)
                       << "'" << keyword << "' takes channels, not " << type;
              operands.push_back(operand);
              types.push_back(type);
              return success();
            }))
      return failure();
    if (operands.empty())
      return parser.emitError(at) << "'" << keyword << "' takes operands";
    return success();
  };
  if (controls("ask", asks) || channels("set", sets, setTypes) ||
      channels("next", nexts, nextTypes) || controls("go", gos) ||
      parser.parseOptionalAttrDict(result.attributes))
    return failure();

  // The result types follow from the attributes; refuse here what they
  // could not be computed from, and leave the rest to the verifier.
  NamedAttrList &attrs = result.attributes;
  auto widths = dyn_cast_or_null<DenseI64ArrayAttr>(attrs.get("fieldWidths"));
  if (!widths)
    return parser.emitError(loc, "expects 'fieldWidths', an array<i64: ...> "
                                 "of the fields' widths");
  auto reads = dyn_cast_or_null<ArrayAttr>(attrs.get("readFields"));
  if (!reads)
    return parser.emitError(loc, "expects 'readFields', an array of "
                                 "array<i64: ...>, the fields of each read "
                                 "port");
  auto writeSet = dyn_cast_or_null<DenseI64ArrayAttr>(attrs.get("writeSet"));
  if (!writeSet)
    return parser.emitError(loc, "expects 'writeSet', an array<i64: ...> "
                                 "with an entry per write port");
  SmallVector<Type> types;
  SmallVector<int32_t> segments;
  // (the inits say which fields are floats; an op without them is the
  // verifier's to refuse)
  inferResults(parser.getContext(), widths.asArrayRef(),
               dyn_cast_or_null<ArrayAttr>(attrs.get("fieldInits")), reads,
               writeSet.size(), types, segments);
  result.addTypes(types);
  Properties &props = result.getOrAddProperties<Properties>();
  llvm::copy(segments, props.resultSegmentSizes.begin());
  llvm::copy(ArrayRef<int32_t>({static_cast<int32_t>(asks.size()),
                                static_cast<int32_t>(sets.size()),
                                static_cast<int32_t>(nexts.size()),
                                static_cast<int32_t>(gos.size())}),
             props.operandSegmentSizes.begin());

  Type control = ControlType::get(parser.getContext());
  if (parser.resolveOperands(asks, control, result.operands) ||
      parser.resolveOperands(sets, setTypes, loc, result.operands) ||
      parser.resolveOperands(nexts, nextTypes, loc, result.operands) ||
      parser.resolveOperands(gos, control, result.operands))
    return failure();
  return success();
}

void StateStoreOp::print(OpAsmPrinter &p) {
  auto controls = [&](StringRef keyword, ValueRange operands) {
    if (operands.empty())
      return;
    p << " " << keyword << "(";
    p.printOperands(operands);
    p << ")";
  };
  auto channels = [&](StringRef keyword, ValueRange operands) {
    if (operands.empty())
      return;
    p << " " << keyword << "(";
    llvm::interleaveComma(operands, p, [&](Value operand) {
      p << operand << " : ";
      printHandshakeType(p, operand.getType());
    });
    p << ")";
  };
  controls("ask", getAsks());
  channels("set", getSets());
  channels("next", getNexts());
  controls("go", getGos());
  // the segments follow from the groups, and the defaults are left out
  SmallVector<StringRef> elided = {getOperandSegmentSizeAttr(),
                                   getResultSegmentSizeAttr()};
  if (static_cast<int64_t>(getFsmField()) == -1)
    elided.push_back(getFsmFieldAttrName());
  if (getFieldArray().empty())
    elided.push_back(getFieldArrayAttrName());
  if (getFieldElem().empty())
    elided.push_back(getFieldElemAttrName());
  if (getWriteFloats().empty())
    elided.push_back(getWriteFloatsAttrName());
  p.printOptionalAttrDict((*this)->getAttrs(), elided);
}

std::string StateStoreOp::getOperandName(unsigned idx) {
  assert(idx < getNumOperands() && "index too high");
  static constexpr StringLiteral names[] = {"ask", "set", "next", "go"};
  for (unsigned group = 0; group < 4; ++group) {
    auto [start, length] = getODSOperandIndexAndLength(group);
    if (idx >= start && idx < start + length)
      return (names[group] + Twine(idx - start)).str();
  }
  llvm_unreachable("an operand in no group");
}

std::string StateStoreOp::getResultName(unsigned idx) {
  assert(idx < getNumResults() && "index too high");
  static constexpr StringLiteral names[] = {"val", "ack"};
  for (unsigned group = 0; group < 2; ++group) {
    auto [start, length] = getODSResultIndexAndLength(group);
    if (idx >= start && idx < start + length)
      return (names[group] + Twine(idx - start)).str();
  }
  llvm_unreachable("a result in no group");
}

LogicalResult StateStoreOp::verify() {
  MLIRContext *ctx = getContext();
  for (Value operand : getOperands()) {
    Type type = operand.getType();
    if (auto channel = dyn_cast<ChannelType>(type);
        channel && channel.getNumExtraSignals())
      return emitOpError("carries no extra signal, but an operand is ")
             << type;
    if (auto control = dyn_cast<ControlType>(type);
        control && control.getNumExtraSignals())
      return emitOpError("carries no extra signal, but an operand is ")
             << type;
  }

  // the fields
  ArrayRef<int64_t> widths = getFieldWidths();
  size_t numFields = widths.size();
  if (numFields == 0)
    return emitOpError("has no field");
  for (auto [field, width] : llvm::enumerate(widths))
    if (width < 1)
      return emitOpError() << "field " << field << " is " << width
                           << " bits wide: a field has at least one bit";
  if (getFieldInits().size() != numFields)
    return emitOpError() << "has " << numFields << " fields but "
                         << getFieldInits().size()
                         << " inits: one init per field";
  ArrayRef<int64_t> arrayOf = getFieldArray(), elemOf = getFieldElem();
  if (!arrayOf.empty() && arrayOf.size() != numFields)
    return emitOpError() << "has " << numFields << " fields but "
                         << arrayOf.size()
                         << " entries in 'fieldArray': one per field, or none";
  if (elemOf.size() != arrayOf.size())
    return emitOpError() << "has " << arrayOf.size()
                         << " entries in 'fieldArray' but " << elemOf.size()
                         << " in 'fieldElem': one of each per field, or none";
  // field -> its float type (null: an integer field)
  SmallVector<Type> realOf(numFields);
  for (auto [field, init] : llvm::enumerate(getFieldInits())) {
    Type want = IntegerType::get(ctx, widths[field]);
    if (Type real = floatFieldType(init)) {
      if (cast<FloatType>(real).getWidth() != widths[field])
        return emitOpError() << "field " << field << "'s init is a float of "
                             << "type " << real << ", but the field is "
                             << widths[field] << " bits: a float field's "
                             << "init is of a float type of its width";
      realOf[field] = real;
      continue;
    }
    auto attr = dyn_cast<IntegerAttr>(init);
    if (!attr || attr.getType() != want)
      return emitOpError() << "field " << field << "'s init must be an "
                           << "integer of type " << want << ", but is "
                           << init;
  }
  auto arrayOfField = [&](int64_t field) {
    return arrayOf.empty() ? -1 : arrayOf[field];
  };
  // array id -> (element index -> field)
  std::map<int64_t, std::map<int64_t, int64_t>> arrays;
  for (size_t field = 0; field < arrayOf.size(); ++field) {
    int64_t array = arrayOf[field], elem = elemOf[field];
    if (array < -1)
      return emitOpError() << "field " << field << " is in array " << array
                           << ": an array id is 0 or more, and -1 says a "
                              "scalar";
    if (array == -1)
      continue;
    if (realOf[field])
      return emitOpError() << "field " << field << " is a float ("
                           << realOf[field] << ") and an element of array "
                           << array << ": a float field is a scalar";
    if (elem < 0)
      return emitOpError() << "field " << field << " is element " << elem
                           << " of array " << array
                           << ": an element's index is 0 or more";
    auto [it, fresh] = arrays[array].try_emplace(elem, field);
    if (!fresh)
      return emitOpError() << "fields " << it->second << " and " << field
                           << " are both element " << elem << " of array "
                           << array;
    int64_t first = arrays[array].begin()->second;
    if (widths[first] != widths[field])
      return emitOpError() << "the elements of array " << array
                           << " differ in width: field " << first << " is "
                           << widths[first] << " bits, field " << field
                           << " is " << widths[field];
  }
  // an I64Attr's getter is unsigned: -1 comes back as its bits
  int64_t fsm = static_cast<int64_t>(getFsmField());
  if (fsm < -1 || fsm >= (int64_t)numFields)
    return emitOpError() << "'fsmField' is field " << fsm
                         << ", but the store has " << numFields
                         << " fields (-1: none)";
  if (fsm != -1 && realOf[fsm])
    return emitOpError() << "'fsmField' is field " << fsm << ", a float ("
                         << realOf[fsm] << "): the schedule's state is an "
                         << "integer";

  // the read ports
  ArrayAttr reads = getReadFields();
  if (getAsks().size() != reads.size())
    return emitOpError() << "has " << getAsks().size() << " asks but "
                         << reads.size()
                         << " read ports in 'readFields': one ask per read "
                            "port";
  for (auto [port, entry] : llvm::enumerate(reads)) {
    auto fields = dyn_cast<DenseI64ArrayAttr>(entry);
    if (!fields)
      return emitOpError() << "read port " << port
                           << "'s fields must be an array<i64: ...>, not "
                           << entry;
    if (fields.empty())
      return emitOpError() << "read port " << port << " answers no field";
    for (int64_t field : fields.asArrayRef()) {
      if (field < 0 || field >= (int64_t)numFields)
        return emitOpError() << "read port " << port << " answers field "
                             << field << ", but the store has " << numFields
                             << " fields";
      if (realOf[field] && fields.size() > 1)
        return emitOpError() << "read port " << port << " answers field "
                             << field << ", a float (" << realOf[field]
                             << "), beside " << fields.size() - 1
                             << " more: a float field is answered alone";
    }
  }

  // the write ports and their channels
  ArrayRef<int64_t> writeSet = getWriteSet(), writeNext = getWriteNext(),
                    writeGo = getWriteGo();
  ArrayAttr writeItems = getWriteItems();
  size_t numPorts = writeSet.size();
  if (writeNext.size() != numPorts || writeGo.size() != numPorts ||
      writeItems.size() != numPorts)
    return emitOpError() << "has " << numPorts << " write ports in "
                         << "'writeSet' but " << writeNext.size()
                         << " in 'writeNext', " << writeGo.size()
                         << " in 'writeGo' and " << writeItems.size()
                         << " in 'writeItems': one entry per write port in "
                            "each";
  // each channel of a group is one write port's
  auto owned = [&](ArrayRef<int64_t> channelOf, size_t numChannels,
                   StringRef what) -> LogicalResult {
    SmallVector<int64_t> owner(numChannels, -1);
    for (auto [port, channel] : llvm::enumerate(channelOf)) {
      if (channel == -1)
        continue;
      if (channel < 0 || channel >= (int64_t)numChannels)
        return emitOpError() << "write port " << port << "'s " << what
                             << " is " << what << "s[" << channel
                             << "], but there are " << numChannels;
      if (owner[channel] != -1)
        return emitOpError() << what << "s[" << channel
                             << "] belongs to write ports " << owner[channel]
                             << " and " << port;
      owner[channel] = port;
    }
    for (auto [channel, port] : llvm::enumerate(owner))
      if (port == -1)
        return emitOpError() << what << "s[" << channel
                             << "] belongs to no write port";
    return success();
  };
  // The float sets: `writeFloats`, pairs (set, field) a write port, or
  // left out. A float field is written whole, by a set of its type.
  ArrayAttr writeFloats = getWriteFloats();
  if (!writeFloats.empty() && writeFloats.size() != numPorts)
    return emitOpError() << "has " << numPorts << " write ports in "
                         << "'writeSet' but " << writeFloats.size()
                         << " in 'writeFloats': one entry per write port, "
                            "or none";
  // port -> its float sets, as (set, field)
  SmallVector<SmallVector<std::pair<int64_t, int64_t>>> floatSets(numPorts);
  // set -> the port that takes it as a float set (-1: none)
  SmallVector<int64_t> floatOwner(getSets().size(), -1);
  for (auto [port, entry] : llvm::enumerate(writeFloats)) {
    auto flat = dyn_cast<DenseI64ArrayAttr>(entry);
    if (!flat || flat.size() % 2)
      return emitOpError() << "write port " << port << "'s float sets must "
                           << "be an array<i64: ...> of (set, field) pairs, "
                              "not "
                           << entry;
    llvm::SmallDenseSet<int64_t> fieldsHere;
    for (size_t at = 0; at < flat.size(); at += 2) {
      int64_t set = flat[at], field = flat[at + 1];
      if (set < 0 || set >= (int64_t)getSets().size())
        return emitOpError() << "write port " << port << "'s float set is "
                             << "sets[" << set << "], but there are "
                             << getSets().size();
      if (field < 0 || field >= (int64_t)numFields || !realOf[field])
        return emitOpError() << "write port " << port << "'s float set "
                             << "sets[" << set << "] writes field " << field
                             << ", which is not a float field";
      if (floatOwner[set] != -1)
        return emitOpError() << "sets[" << set << "] is a float set of "
                             << "write ports " << floatOwner[set] << " and "
                             << port << " (or twice of one)";
      floatOwner[set] = port;
      Type have = cast<ChannelType>(getSets()[set].getType()).getDataType();
      if (have != realOf[field])
        return emitOpError() << "write port " << port << "'s float set "
                             << "sets[" << set << "] carries " << have
                             << ", but field " << field << " is "
                             << realOf[field];
      if (!fieldsHere.insert(field).second)
        return emitOpError() << "write port " << port << " writes field "
                             << field << " twice";
      floatSets[port].push_back({set, field});
    }
  }
  // each set is one write port's: its integer set, or one of its float sets
  {
    SmallVector<int64_t> owner(floatOwner.begin(), floatOwner.end());
    for (auto [port, set] : llvm::enumerate(writeSet)) {
      if (set == -1)
        continue;
      if (set < 0 || set >= (int64_t)owner.size())
        return emitOpError() << "write port " << port << "'s set is sets["
                             << set << "], but there are " << owner.size();
      if (owner[set] != -1)
        return emitOpError() << "sets[" << set << "] belongs to write ports "
                             << owner[set] << " and " << port;
      owner[set] = port;
      Type have = cast<ChannelType>(getSets()[set].getType()).getDataType();
      if (!isa<IntegerType>(have))
        return emitOpError() << "write port " << port << "'s set carries "
                             << have << ": the set of 'writeSet' holds "
                             << "integer fields side by side, and a float "
                             << "field is written by a float set "
                             << "('writeFloats')";
    }
    for (auto [set, port] : llvm::enumerate(owner))
      if (port == -1)
        return emitOpError() << "sets[" << set
                             << "] belongs to no write port";
  }
  if (failed(owned(writeNext, getNexts().size(), "next")) ||
      failed(owned(writeGo, getGos().size(), "go")))
    return failure();
  bool anyNext = false;
  for (size_t port = 0; port < numPorts; ++port) {
    if (writeSet[port] == -1 && writeNext[port] == -1 &&
        writeGo[port] == -1 && floatSets[port].empty())
      return emitOpError() << "write port " << port
                           << " has no channel: a write port has a set, a "
                              "next or a go";
    if (writeNext[port] == -1)
      continue;
    anyNext = true;
    if (fsm == -1)
      return emitOpError() << "write port " << port
                           << " has a next, but no 'fsmField' says which "
                              "field it writes";
    Type want = IntegerType::get(ctx, widths[fsm]);
    auto next = cast<ChannelType>(getNexts()[writeNext[port]].getType());
    if (next.getDataType() != want)
      return emitOpError() << "write port " << port << "'s next carries "
                           << next.getDataType() << ", but field " << fsm
                           << " ('fsmField') is " << want;
  }
  if (anyNext && arrayOfField(fsm) != -1)
    return emitOpError() << "the next channels write field " << fsm
                         << " ('fsmField') as a scalar, but it is element "
                         << elemOf[fsm] << " of array " << arrayOfField(fsm)
                         << ": an element is written only through its array";

  // the items of each write port's set
  static constexpr StringLiteral parts[] = {"", "enable", "index", "value"};
  for (auto [port, entry] : llvm::enumerate(writeItems)) {
    auto flat = dyn_cast<DenseI64ArrayAttr>(entry);
    if (!flat || flat.size() % 4)
      return emitOpError() << "write port " << port << "'s items must be an "
                           << "array<i64: ...> of (offset, width, kind, "
                              "target) quadruples, not "
                           << entry;
    ArrayRef<int64_t> items = flat.asArrayRef();
    if (!items.empty() && writeSet[port] == -1)
      return emitOpError() << "write port " << port
                           << " has items but no set to take them from";
    int64_t setBits =
        writeSet[port] == -1
            ? 0
            : cast<ChannelType>(getSets()[writeSet[port]].getType())
                  .getDataBitWidth();
    // bit -> the item taking it; field -> written; array -> its parts
    std::map<int64_t, size_t> bitOwner;
    llvm::SmallDenseSet<int64_t> written;
    if (writeNext[port] != -1)
      written.insert(fsm);
    for (auto [set, field] : floatSets[port])
      written.insert(field);
    std::map<int64_t, std::array<int64_t, 4>> arrayParts;
    for (size_t item = 0; item < items.size() / 4; ++item) {
      int64_t offset = items[4 * item], width = items[4 * item + 1],
              kind = items[4 * item + 2], target = items[4 * item + 3];
      if (kind < kField || kind > kArrayValue)
        return emitOpError() << "write port " << port << "'s item " << item
                             << " is of kind " << kind
                             << ": 0 (a field), or 1, 2, 3 (an array's "
                                "enable, index, value)";
      if (offset < 0 || width < 1)
        return emitOpError() << "write port " << port << "'s item " << item
                             << " takes " << width << " bits at offset "
                             << offset
                             << ": a slice of one bit or more, at offset 0 "
                                "or more";
      if (offset + width > setBits)
        return emitOpError() << "write port " << port << "'s set is "
                             << setBits << " bits, narrower than its item "
                             << item << " (bits " << offset << " to "
                             << offset + width - 1 << ")";
      for (int64_t bit = offset; bit < offset + width; ++bit) {
        auto [it, fresh] = bitOwner.try_emplace(bit, item);
        if (!fresh)
          return emitOpError() << "write port " << port << "'s items "
                               << it->second << " and " << item
                               << " overlap at bit " << bit;
      }
      if (kind == kField) {
        if (target < 0 || target >= (int64_t)numFields)
          return emitOpError() << "write port " << port << " writes field "
                               << target << ", but the store has "
                               << numFields << " fields";
        if (realOf[target])
          return emitOpError() << "write port " << port << "'s item " << item
                               << " writes field " << target << ", a float ("
                               << realOf[target] << "), as a slice of its "
                               << "integer set: a float field is written by "
                               << "a float set ('writeFloats')";
        // (an element of an array may be written directly, beside the
        // array's port: checked against the port's parts below)
        if (!written.insert(target).second)
          return emitOpError() << "write port " << port << " writes field "
                               << target << " twice";
        if (width != widths[target])
          return emitOpError() << "write port " << port << " writes field "
                               << target << " of " << widths[target]
                               << " bits with " << width;
        continue;
      }
      auto array = arrays.find(target);
      if (array == arrays.end())
        return emitOpError() << "write port " << port << " writes array "
                             << target << ", which has no element";
      std::array<int64_t, 4> &have =
          arrayParts.try_emplace(target, std::array<int64_t, 4>{0, 0, 0, 0})
              .first->second;
      if (have[kind]++)
        return emitOpError() << "write port " << port << " gives array "
                             << target << "'s " << parts[kind] << " twice";
      if (kind == kArrayEnable && width != 1)
        return emitOpError() << "write port " << port << "'s enable of array "
                             << target << " is " << width
                             << " bits: an enable is one bit";
      int64_t elemWidth = widths[array->second.begin()->second];
      if (kind == kArrayValue && width != elemWidth)
        return emitOpError() << "write port " << port << "'s value for array "
                             << target << " is " << width
                             << " bits, but its elements are " << elemWidth;
    }
    for (auto &[array, have] : arrayParts)
      for (int64_t kind = kArrayEnable; kind <= kArrayValue; ++kind)
        if (!have[kind])
          return emitOpError() << "write port " << port << " writes array "
                               << array << " without its " << parts[kind]
                               << ": an array's write is its enable, index "
                                  "and value";
    // An element written directly is not also written through its array's
    // port by the same write port: the two would land in one take, and
    // nothing says which comes last.
    for (int64_t field : written)
      if (int64_t array = arrayOfField(field);
          array != -1 && arrayParts.count(array))
        return emitOpError()
                 << "write port " << port << " writes element "
                 << elemOf[field] << " of array " << array
                 << " directly and the array through its port: a write port "
                    "writes an array one way";
  }

  // the results, as the attributes give them
  SmallVector<Type> types;
  SmallVector<int32_t> segments;
  inferResults(ctx, widths, getFieldInits(), reads, numPorts, types, segments);
  if (!llvm::equal(getResultTypes(), types)) {
    InFlightDiagnostic diag = emitOpError("results must be ");
    llvm::interleaveComma(types, diag);
    return diag << " for its attributes";
  }
  return success();
}

//===----------------------------------------------------------------------===//
// WatchedMergeOp
//===----------------------------------------------------------------------===//

void WatchedMergeOp::build(OpBuilder &odsBuilder, OperationState &odsState,
                           ValueRange dataOperands, bool leftSlots) {
  assert(!dataOperands.empty() && "a watched merge has an input");
  odsState.addOperands(dataOperands);
  if (leftSlots)
    odsState.getOrAddProperties<Properties>().leftSlots =
        odsBuilder.getUnitAttr();
  odsState.addTypes(dataOperands.front().getType());
  odsState.types.append(dataOperands.size(),
                        ControlType::get(odsBuilder.getContext()));
}

ParseResult WatchedMergeOp::parse(OpAsmParser &parser, OperationState &result) {
  SmallVector<OpAsmParser::UnresolvedOperand> operands;
  Type type;
  llvm::SMLoc loc = parser.getCurrentLocation();
  if (parser.parseOperandList(operands) ||
      parser.parseOptionalAttrDict(result.attributes) || parser.parseColon() ||
      parseHandshakeType(parser, type))
    return failure();
  if (operands.empty())
    return parser.emitError(loc, "expects at least one input");
  // the output's type is the inputs', and each input has its control
  result.addTypes(type);
  result.types.append(operands.size(), ControlType::get(parser.getContext()));
  return parser.resolveOperands(operands, type, result.operands);
}

void WatchedMergeOp::print(OpAsmPrinter &p) {
  p << " ";
  p.printOperands(getDataOperands());
  p.printOptionalAttrDict((*this)->getAttrs());
  p << " : ";
  printHandshakeType(p, getOut().getType());
}

std::string WatchedMergeOp::getOperandName(unsigned idx) {
  assert(idx < getNumOperands() && "index too high");
  return "ins_" + std::to_string(idx);
}

std::string WatchedMergeOp::getResultName(unsigned idx) {
  assert(idx < getNumResults() && "index too high");
  return idx == 0 ? "outs" : "left" + std::to_string(idx - 1);
}

LogicalResult WatchedMergeOp::verify() {
  if (getDataOperands().empty())
    return emitOpError("expects at least one input");
  Type type = getOut().getType();
  auto extraSignals = [](Type t) {
    if (auto channel = dyn_cast<ChannelType>(t))
      return channel.getNumExtraSignals();
    return cast<ControlType>(t).getNumExtraSignals();
  };
  if (extraSignals(type))
    return emitOpError("carries no extra signal, but its output is ") << type;
  for (auto [i, input] : llvm::enumerate(getDataOperands()))
    if (input.getType() != type)
      return emitOpError() << "input " << i << " is " << input.getType()
                           << ", but the output is " << type
                           << ": the inputs are of the output's type";
  if (getLefts().size() != getDataOperands().size())
    return emitOpError() << "has " << getDataOperands().size()
                         << " inputs but " << getLefts().size()
                         << " `left` controls: one an input";
  for (Value left : getLefts())
    if (extraSignals(left.getType()))
      return emitOpError("carries no extra signal, but a `left` is ")
             << left.getType();
  return success();
}

//===----------------------------------------------------------------------===//
// SplitOp, ConcatOp
//===----------------------------------------------------------------------===//

/// The width of an integer channel with no extra signal, or none.
static std::optional<unsigned> plainIntWidth(Type type) {
  auto channel = dyn_cast<ChannelType>(type);
  if (!channel || channel.getNumExtraSignals() ||
      !isa<IntegerType>(channel.getDataType()))
    return std::nullopt;
  return channel.getDataBitWidth();
}

std::string SplitOp::getOperandName(unsigned idx) {
  assert(idx < (*this)->getNumOperands() && "index too high");
  return "ins";
}

std::string SplitOp::getResultName(unsigned idx) {
  assert(idx < getNumResults() && "index too high");
  return "outs" + std::to_string(idx);
}

LogicalResult SplitOp::verify() {
  std::optional<unsigned> width = plainIntWidth(getIns().getType());
  if (!width)
    return emitOpError("splits an integer channel with no extra signal, not ")
           << getIns().getType();
  if (getOuts().empty())
    return emitOpError("has no output: a split has at least one");
  ArrayRef<int64_t> offsets = getOffsets();
  if (offsets.size() != getOuts().size())
    return emitOpError() << "has " << getOuts().size() << " outputs but "
                         << offsets.size() << " offsets: one an output";
  for (auto [k, out] : llvm::enumerate(getOuts())) {
    std::optional<unsigned> w = plainIntWidth(out.getType());
    if (!w)
      return emitOpError() << "output " << k << " is " << out.getType()
                           << ": an output is an integer channel with no "
                              "extra signal";
    if (offsets[k] < 0 || offsets[k] + int64_t(*w) > int64_t(*width))
      return emitOpError() << "output " << k << " is bits [" << offsets[k]
                           << ", " << offsets[k] + int64_t(*w)
                           << ") of a token of " << *width
                           << " bits: a window lies inside the token";
  }
  return success();
}

void ConcatOp::build(OpBuilder &builder, OperationState &state,
                     ValueRange ins) {
  unsigned width = 0;
  for (Value in : ins)
    width += cast<ChannelType>(in.getType()).getDataBitWidth();
  state.addOperands(ins);
  state.addTypes(
      ChannelType::get(IntegerType::get(builder.getContext(), width)));
}

std::string ConcatOp::getOperandName(unsigned idx) {
  assert(idx < getNumOperands() && "index too high");
  return "ins" + std::to_string(idx);
}

std::string ConcatOp::getResultName(unsigned idx) {
  assert(idx < (*this)->getNumResults() && "index too high");
  return "outs";
}

LogicalResult ConcatOp::verify() {
  if (getIns().empty())
    return emitOpError("has no input: a concat has at least one");
  std::optional<unsigned> width = plainIntWidth(getOuts().getType());
  if (!width)
    return emitOpError("makes an integer channel with no extra signal, not ")
           << getOuts().getType();
  unsigned sum = 0;
  for (auto [k, in] : llvm::enumerate(getIns())) {
    std::optional<unsigned> w = plainIntWidth(in.getType());
    if (!w)
      return emitOpError() << "input " << k << " is " << in.getType()
                           << ": an input is an integer channel with no "
                              "extra signal";
    sum += *w;
  }
  if (sum != *width)
    return emitOpError() << "puts " << sum << " bits side by side into a "
                         << "token of " << *width
                         << ": the token is as wide as its inputs together";
  return success();
}

LogicalResult BufferOp::verify() {
  // this is additional verification
  // so both attributes have already been verified as present
  int numSlots = getNumSlots();
  int64_t dvLatency = getLatencyDV();
  BufferType bufferType = getBufferType();

  if ((bufferType == BufferType::ONE_SLOT_BREAK_DV ||
       bufferType == BufferType::ONE_SLOT_BREAK_R ||
       bufferType == BufferType::ONE_SLOT_BREAK_DVR) &&
      numSlots != 1) {
    return emitOpError("buffer type '")
           << stringifyEnum(bufferType) << "' requires NUM_SLOTS = 1, but got "
           << numSlots;
  }

  auto emitLatencyError = [&](int64_t expectedLatency) -> LogicalResult {
    return emitOpError("buffer type '")
           << stringifyEnum(bufferType)
           << "' requires DV_LATENCY = " << expectedLatency << ", but got "
           << dvLatency;
  };

  switch (bufferType) {
  case BufferType::ONE_SLOT_BREAK_R:
  case BufferType::FIFO_BREAK_NONE:
    if (dvLatency != 0)
      return emitLatencyError(0);
    break;
  case BufferType::ONE_SLOT_BREAK_DV:
  case BufferType::FIFO_BREAK_DV:
  case BufferType::ONE_SLOT_BREAK_DVR:
    if (dvLatency != 1)
      return emitLatencyError(1);
    break;
  case BufferType::SHIFT_REG_BREAK_DV:
    if (dvLatency != numSlots) {
      return emitOpError("buffer type '")
             << stringifyEnum(bufferType)
             << "' requires DV_LATENCY = NUM_SLOTS (" << numSlots
             << "), but got " << dvLatency;
    }
    break;
  case BufferType::COUNTER_BUFFER:
    if (numSlots != 1) {
      return emitOpError("buffer type '")
             << stringifyEnum(bufferType)
             << "' stores a single token and requires NUM_SLOTS = 1, but got "
             << numSlots;
    }
    if (dvLatency < 1) {
      return emitOpError("buffer type '")
             << stringifyEnum(bufferType)
             << "' requires DV_LATENCY >= 1, but got " << dvLatency;
    }
    break;
  }

  return success();
}

/// Parses a FuncOp signature using
/// mlir::function_interface_impl::parseFunctionSignatureWithArguments while
/// getting access to the parsed SSA names to store as attributes.
static ParseResult
parseFuncOpArgs(OpAsmParser &parser,
                SmallVectorImpl<OpAsmParser::Argument> &entryArgs,
                SmallVectorImpl<Type> &resTypes,
                SmallVectorImpl<DictionaryAttr> &resAttrs) {
  bool isVariadic;
  if (mlir::function_interface_impl::parseFunctionSignatureWithArguments(
          parser, /*allowVariadic=*/true, entryArgs, isVariadic, resTypes,
          resAttrs)
          .failed())
    return failure();

  return success();
}

/// Generates names for a handshake.func input and output arguments, based on
/// the number of args as well as a prefix.
static SmallVector<Attribute> getFuncOpNames(Builder &builder, unsigned cnt,
                                             StringRef prefix) {
  SmallVector<Attribute> resNames;
  for (unsigned i = 0; i < cnt; ++i)
    resNames.push_back(builder.getStringAttr(prefix + std::to_string(i)));
  return resNames;
}

void handshake::FuncOp::build(OpBuilder &builder, OperationState &state,
                              StringRef name, FunctionType type,
                              ArrayRef<NamedAttribute> attrs) {
  state.addAttribute(SymbolTable::getSymbolAttrName(),
                     builder.getStringAttr(name));
  state.addAttribute(FuncOp::getFunctionTypeAttrName(state.name),
                     TypeAttr::get(type));
  state.attributes.append(attrs.begin(), attrs.end());

  if (const auto *argNamesAttrIt = llvm::find_if(
          attrs, [&](auto attr) { return attr.getName() == "argNames"; });
      argNamesAttrIt == attrs.end())
    state.addAttribute("argNames", builder.getArrayAttr({}));

  if (llvm::find_if(attrs, [&](auto attr) {
        return attr.getName() == "resNames";
      }) == attrs.end())
    state.addAttribute("resNames", builder.getArrayAttr({}));

  state.addRegion();
}

ParseResult FuncOp::parse(OpAsmParser &parser, OperationState &result) {
  auto &builder = parser.getBuilder();
  StringAttr nameAttr;
  SmallVector<OpAsmParser::Argument> args;
  SmallVector<Type> resTypes;
  SmallVector<DictionaryAttr> resAttributes;
  SmallVector<Attribute> argNames;

  // Parse visibility.
  (void)mlir::impl::parseOptionalVisibilityKeyword(parser, result.attributes);

  // Parse signature
  if (parser.parseSymbolName(nameAttr, SymbolTable::getSymbolAttrName(),
                             result.attributes) ||
      parseFuncOpArgs(parser, args, resTypes, resAttributes))
    return failure();
  mlir::call_interface_impl::addArgAndResultAttrs(
      builder, result, args, resAttributes,
      handshake::FuncOp::getArgAttrsAttrName(result.name),
      handshake::FuncOp::getResAttrsAttrName(result.name));

  // Set function type
  SmallVector<Type> argTypes;
  for (auto arg : args)
    argTypes.push_back(arg.type);

  result.addAttribute(
      handshake::FuncOp::getFunctionTypeAttrName(result.name),
      TypeAttr::get(builder.getFunctionType(argTypes, resTypes)));

  // Determine the names of the arguments. If no SSA values are present, use
  // fallback names.
  bool noSSANames =
      llvm::any_of(args, [](auto arg) { return arg.ssaName.name.empty(); });
  if (noSSANames) {
    argNames = getFuncOpNames(builder, args.size(), "in");
  } else {
    llvm::transform(args, std::back_inserter(argNames), [&](auto arg) {
      return builder.getStringAttr(arg.ssaName.name.drop_front());
    });
  }

  // Parse attributes
  if (failed(parser.parseOptionalAttrDictWithKeyword(result.attributes)))
    return failure();

  // If argNames and resNames wasn't provided manually, infer argNames attribute
  // from the parsed SSA names and resNames from our naming convention.
  if (!result.attributes.get("argNames"))
    result.addAttribute("argNames", builder.getArrayAttr(argNames));
  if (!result.attributes.get("resNames")) {
    auto resNames = getFuncOpNames(builder, resTypes.size(), "out");
    result.addAttribute("resNames", builder.getArrayAttr(resNames));
  }

  // Parse the optional function body. The printer will not print the body if
  // its empty, so disallow parsing of empty body in the parser.
  auto *body = result.addRegion();
  llvm::SMLoc loc = parser.getCurrentLocation();
  auto parseResult = parser.parseOptionalRegion(*body, args,
                                                /*enableNameShadowing=*/false);
  if (!parseResult.has_value())
    return success();

  if (failed(*parseResult))
    return failure();
  // Function body was parsed, make sure its not empty.
  if (body->empty())
    return parser.emitError(loc, "expected non-empty function body");

  // If a body was parsed, the arg and res names need to be resolved
  return success();
}

void FuncOp::print(OpAsmPrinter &p) {
  mlir::function_interface_impl::printFunctionOp(
      p, *this, /*isVariadic=*/true, getFunctionTypeAttrName(),
      getArgAttrsAttrName(), getResAttrsAttrName());
}

bool ConditionalBranchOp::isControl() {
  return isControlCheckTypeAndOperand(getDataOperand().getType(),
                                      getDataOperand());
}

LogicalResult ConstantOp::inferReturnTypes(
    MLIRContext *context, std::optional<Location> location, ValueRange operands,
    DictionaryAttr attributes, mlir::OpaqueProperties properties,
    mlir::RegionRange regions,
    SmallVectorImpl<mlir::Type> &inferredReturnTypes) {
  // `value` is an inherent attribute and therefore lives in the op's
  // properties, not in the discardable attribute dictionary.
  ConstantOpAdaptor adaptor(operands, attributes, properties, regions);
  TypedAttr attr = adaptor.getValueAttr();

  auto controlType = cast<ControlType>(operands[0].getType());

  // The return type is a ChannelType with:
  // - dataType as specified by the attribute
  // - extra signals matching the input control type
  inferredReturnTypes.push_back(handshake::ChannelType::get(
      attr.getType(), controlType.getExtraSignals()));

  return success();
}

LogicalResult ConstantOp::verify() {
  // Verify that the type of the provided value is equal to the result channel's
  // data type
  auto typedValue = dyn_cast<mlir::TypedAttr>(getValue());
  if (!typedValue)
    return emitOpError("constant value must be a typed attribute; value is ")
           << getValue();
  if (typedValue.getType() != getResult().getType().getDataType())
    return emitOpError() << "constant value type " << typedValue.getType()
                         << " differs from result channel's data type "
                         << getResult().getType();
  return success();
}

bool JoinOp::isControl() { return true; }
/// Based on mlir::func::CallOp::verifySymbolUses
LogicalResult InstanceOp::verifySymbolUses(SymbolTableCollection &symbolTable) {
  // Check that the module attribute was specified.
  auto fnAttr = this->getModuleAttr();
  assert(fnAttr && "requires a 'module' symbol reference attribute");

  FuncOp fn = symbolTable.lookupNearestSymbolFrom<FuncOp>(*this, fnAttr);
  if (!fn)
    return emitOpError() << "'" << fnAttr.getValue()
                         << "' does not reference a valid handshake function";

  // Verify that the operand and result types match the callee.
  auto fnType = fn.getFunctionType();
  if (fnType.getNumInputs() != getNumOperands())
    return emitOpError(
        "incorrect number of operands for the referenced handshake function");

  for (unsigned i = 0, e = fnType.getNumInputs(); i != e; ++i)
    if (getOperand(i).getType() != fnType.getInput(i))
      return emitOpError("operand type mismatch: expected operand type ")
             << fnType.getInput(i) << ", but provided "
             << getOperand(i).getType() << " for operand number " << i;

  if (fnType.getNumResults() != getNumResults())
    return emitOpError(
        "incorrect number of results for the referenced handshake function");

  for (unsigned i = 0, e = fnType.getNumResults(); i != e; ++i)
    if (getResult(i).getType() != fnType.getResult(i))
      return emitOpError("result type mismatch: expected result type ")
             << fnType.getResult(i) << ", but provided "
             << getResult(i).getType() << " for result number " << i;

  return success();
}

/// The instantiated function, when the symbol resolves.
static handshake::FuncOp lookupInstantiated(InstanceOp op) {
  return SymbolTable::lookupNearestSymbolFrom<handshake::FuncOp>(
      op, op.getModuleAttr());
}

/// An instance's ports are named after the instantiated function's, which is
/// what the buffer placement MILP needs to name the channels around it. An
/// instance whose callee cannot be found or has no port names falls back to
/// positional names.
std::string InstanceOp::getOperandName(unsigned idx) {
  assert(idx < getNumOperands() && "index too high");
  if (handshake::FuncOp callee = lookupInstantiated(*this))
    if (ArrayAttr names = callee.getArgNames(); names && idx < names.size())
      return cast<StringAttr>(names[idx]).str();
  return "in" + std::to_string(idx);
}

std::string InstanceOp::getResultName(unsigned idx) {
  assert(idx < getNumResults() && "index too high");
  if (handshake::FuncOp callee = lookupInstantiated(*this))
    if (ArrayAttr names = callee.getResNames(); names && idx < names.size())
      return cast<StringAttr>(names[idx]).str();
  return "out" + std::to_string(idx);
}

FunctionType InstanceOp::getModuleType() {
  return FunctionType::get(getContext(), getOperandTypes(), getResultTypes());
}

/// Finds the type of operation that produces the input by backtracking the
/// def-use chain through potential bitwidth modification and/or fork
/// operations.
static Operation *backtrackToMemInput(Value input) {
  Operation *inputOp = input.getDefiningOp();
  while (isa_and_present<handshake::ExtSIOp, handshake::ExtUIOp,
                         handshake::TruncIOp, handshake::ForkOp>(inputOp))
    inputOp = inputOp->getOperand(0).getDefiningOp();
  return inputOp;
}

/// Common verification logic for memory controllers and LSQs.
static LogicalResult verifyMemOp(FuncMemoryPorts &ports) {
  // At most we can connect to a single other memory interface
  if (ports.interfacePorts.size() > 1)
    return ports.memOp.emitError() << "Interface may have at most one port to "
                                      "other memory interfaces, but has "
                                   << ports.interfacePorts.size() << ".";
  return success();
}

/// During construction of a memory interface's ports information, checks
/// whether bitwidths are consistent between all signals of the same nature
/// (e.g., address signals). A width of 0 is understood as "uninitialized", in
/// which case the first encountered signal determines the "reference" for that
/// signal type's width. Fails when the memory input's bitwidth doesn't match
/// the previously established bitwidth.
static LogicalResult checkAndSetBitwidth(Value memInput, unsigned &width) {
  // Determine the signal's width
  Type inType = memInput.getType();
  if (!isa<handshake::ControlType, handshake::ChannelType>(inType)) {
    return memInput.getUsers().begin()->emitError()
           << "Invalid input type, expected !handshake.control or "
              "!handshake.channel";
  }
  unsigned inputWidth = getHandshakeTypeBitWidth(inType);

  if (width == 0) {
    // This is the first time we encounter a signal of this type, consider its
    // width as the reference one for its category
    width = inputWidth;
    return success();
  }
  if (width != inputWidth) {
    return memInput.getUsers().begin()->emitError()
           << "Inconsistent bitwidths in inputs, expected signal with " << width
           << " bits but got signal with " << inputWidth << " bits.";
  }
  return success();
}

//===----------------------------------------------------------------------===//
// MemoryControllerOp
//===----------------------------------------------------------------------===//

static handshake::ChannelType wrapChannel(Type type) {
  assert(ChannelType::isSupportedSignalType(type) && "unsupported data type");
  return handshake::ChannelType::get(type);
}

void MemoryControllerOp::build(OpBuilder &odsBuilder, OperationState &odsState,
                               Value memRef, Value memStart, ValueRange inputs,
                               Value ctrlEnd, ArrayRef<unsigned> blocks,
                               unsigned numLoads) {
  // Memory operands
  odsState.addOperands({memRef, memStart});
  odsState.addOperands(inputs);
  odsState.addOperands(ctrlEnd);

  // Data outputs (get their type from memref)
  MemRefType memrefType = cast<MemRefType>(memRef.getType());
  MLIRContext *ctx = odsBuilder.getContext();
  odsState.types.append(numLoads, wrapChannel(memrefType.getElementType()));
  odsState.types.push_back(handshake::ControlType::get(ctx));

  // Set "connectedBlocks" attribute
  SmallVector<int> blocksAttribute;
  for (unsigned size : blocks)
    blocksAttribute.push_back(size);
  odsState.addAttribute("connectedBlocks",
                        odsBuilder.getI32ArrayAttr(blocksAttribute));
}

/// Attempts to derive the ports for a memory controller. Fails if some of the
/// ports fails to be identified.
static LogicalResult getMCPorts(MCPorts &mcPorts) {
  unsigned nextBlockIdx = 0, resIdx = 0;
  std::optional<unsigned> currentBlockID;
  GroupMemoryPorts *currentGroup = nullptr;
  ValueRange memResults = mcPorts.memOp->getResults();
  SmallVector<unsigned> blocks = mcPorts.getMCOp().getMCBlocks();

  // Moves forward in our list of blocks, checking that we do not overflow it.
  auto getNextBlockID = [&]() -> LogicalResult {
    if (nextBlockIdx == blocks.size())
      return mcPorts.memOp.emitError()
             << "MC connects to more blocks than it declares.";
    currentBlockID = blocks[nextBlockIdx++];
    return success();
  };

  // Iterate over all memory inputs and figure out which ports are connected to
  // the memory controller
  auto inputIter = llvm::enumerate(mcPorts.memOp->getOperands());
  auto currentIt = inputIter.begin();

  // Skip the memref and memory start signals as well as the control end signal
  ++(++currentIt);
  unsigned lastIterOprd = mcPorts.memOp->getNumOperands() - 1;
  for (; currentIt != inputIter.end(); ++currentIt) {
    auto input = *currentIt;
    if (input.index() == lastIterOprd)
      break;
    Operation *portOp = backtrackToMemInput(input.value());

    // Identify the block the input operation belongs to
    unsigned portOpBlock = 0;
    if (portOp) {
      auto ctrlBlock =
          dyn_cast_if_present<IntegerAttr>(portOp->getAttr(BB_ATTR_NAME));
      if (ctrlBlock) {
        portOpBlock = ctrlBlock.getUInt();
      } else if (isa<handshake::LoadOp, handshake::StoreOp>(portOp)) {
        return portOp->emitError() << "Input operation of memory interface "
                                      "does not belong to any basic block.";
      }
    }

    // Checks wheter an access port belongs to the correct block
    auto checkAccessPort = [&]() -> LogicalResult {
      if (portOpBlock != *currentBlockID)
        return mcPorts.memOp->emitError()
               << "Access port belongs to block " << portOpBlock
               << ", but expected it to be part of block " << *currentBlockID;
      return success();
    };

    auto handleLoad = [&](handshake::LoadOp loadOp) -> LogicalResult {
      if (failed(checkAndSetBitwidth(input.value(), mcPorts.addrWidth)) ||
          failed(checkAndSetBitwidth(memResults[resIdx], mcPorts.dataWidth)))
        return failure();

      if (!currentGroup || portOpBlock != *currentBlockID) {
        // If this is the first input or if the load belongs to a different
        // block, allocate a new data stucture for the block's memory ports
        // (without control)
        if (failed(getNextBlockID()))
          return failure();
        mcPorts.groups.emplace_back();
        currentGroup = &mcPorts.groups.back();
      }

      if (failed(checkAccessPort()))
        return failure();

      // Add a load port to the group
      currentGroup->accessPorts.push_back(
          LoadPort(loadOp, input.index(), resIdx++));
      return success();
    };

    auto handleStore = [&](handshake::StoreOp storeOp) -> LogicalResult {
      auto dataInput = *(++currentIt);
      if (failed(checkAndSetBitwidth(input.value(), mcPorts.addrWidth)) ||
          failed(checkAndSetBitwidth(dataInput.value(), mcPorts.dataWidth)))
        return failure();

      // All basic blocks with at least one store access must have a control
      // input, so the block's memory ports must already be defined and point to
      // the same block
      if (!currentGroup)
        return storeOp.emitError() << "Store port must be preceeded by control "
                                      "port.";

      if (failed(checkAccessPort()))
        return failure();

      // Add a store port to the block
      currentGroup->accessPorts.push_back(StorePort(storeOp, input.index()));
      return success();
    };

    auto handleLSQ = [&](handshake::LSQOp lsqOp) -> LogicalResult {
      auto stAddrInput = *(++currentIt);
      auto stDataInput = *(++currentIt);
      if (failed(checkAndSetBitwidth(input.value(), mcPorts.addrWidth)) ||
          failed(checkAndSetBitwidth(memResults[resIdx], mcPorts.dataWidth)) ||
          failed(checkAndSetBitwidth(stAddrInput.value(), mcPorts.addrWidth)) ||
          failed(checkAndSetBitwidth(stDataInput.value(), mcPorts.dataWidth)))
        return failure();

      // Add the port to the list of ports from other memory
      // interfaces
      mcPorts.interfacePorts.push_back(
          LSQLoadStorePort(lsqOp, input.index(), resIdx++));
      return success();
    };

    auto handleControl = [&](Operation *ctrlOp) -> LogicalResult {
      if (failed(checkAndSetBitwidth(input.value(), mcPorts.ctrlWidth)) ||
          failed(getNextBlockID()))
        return failure();

      // Allocate a new data stucture for the group's memory ports
      mcPorts.groups.emplace_back(ControlPort(ctrlOp, input.index()));
      currentGroup = &mcPorts.groups.back();
      return success();
    };

    LogicalResult res = failure();
    if (!portOp) {
      // Control signal may come directly from function arguments
      res = handleControl(portOp);
    } else {
      res = llvm::TypeSwitch<Operation *, LogicalResult>(portOp)
                .Case<handshake::LoadOp>(handleLoad)
                .Case<handshake::StoreOp>(handleStore)
                .Case<handshake::LSQOp>(handleLSQ)
                .Default(handleControl);
    }

    // Forward failure when parsing parts
    if (failed(res))
      return failure();
  }

  // Check that all blocks have been accounted for
  if (nextBlockIdx != blocks.size())
    return mcPorts.memOp->emitError()
           << "MC declares more blocks than it connects to.";
  // Check that all memory results have been accounted for
  if (resIdx != memResults.size() - 1)
    return mcPorts.memOp->emitError()
           << "When identifying memory ports, some memory results were "
              "unnacounted for, this is not normal!";
  return success();
}

LogicalResult MemoryControllerOp::verify() {
  // Blocks must be unique
  SmallVector<unsigned> blocks = getMCBlocks();
  if (blocks.empty())
    return emitError() << "Memory controller must have at least one block.";
  DenseSet<unsigned> uniqueBlocks;
  for (unsigned blockID : blocks) {
    if (auto [_, newBlock] = uniqueBlocks.insert(blockID); !newBlock)
      return emitError() << "Block IDs must be unique but ID " << blockID
                         << " was found at least twice in the list.";
  }

  // Try to get the memort ports: this will catch most issues
  MCPorts mcPorts(*this);
  if (failed(getMCPorts(mcPorts)) || failed(verifyMemOp(mcPorts)))
    return failure();

  // If there is a port to another memory interface it must be to an LSQ
  if (!mcPorts.interfacePorts.empty()) {
    if (!isa<LSQLoadStorePort>(mcPorts.interfacePorts.front()))
      return emitError()
             << "The only memory interface port the memory controller "
                "supports is to an LSQ.";
  }
  return success();
}

dynamatic::MCPorts MemoryControllerOp::getPorts() {
  MCPorts mcPorts(*this);
  if (failed(getMCPorts(mcPorts)))
    assert(false && "failed to identify memory ports");
  return mcPorts;
}

size_t MemoryControllerOp::getNumLoadPorts() {
  MCPorts mcPorts = getPorts();
  const FuncMemoryPorts &ports = mcPorts;
  size_t numLoads = 0;
  for (const GroupMemoryPorts &blockPorts : ports.groups) {
    for (const MemoryPort &accessPort : blockPorts.accessPorts) {
      if (std::optional<LoadPort> loadPort = dyn_cast<LoadPort>(accessPort)) {
        ++numLoads;
      }
    }
  }
  return numLoads;
}

std::optional<LoadPort> MemoryControllerOp::getLoadPort(size_t index) {
  MCPorts mcPorts = getPorts();
  const FuncMemoryPorts &ports = mcPorts;
  size_t loadIdx = 0;
  for (const GroupMemoryPorts &blockPorts : ports.groups) {
    for (const MemoryPort &accessPort : blockPorts.accessPorts) {
      if (std::optional<LoadPort> loadPort = dyn_cast<LoadPort>(accessPort)) {
        if (loadIdx == index) {
          return loadPort;
        }
        ++loadIdx;
      }
    }
  }
  return std::nullopt;
}

MemoryControllerSlotNamer
MemoryControllerOp::getLoadPortSlotNamer(size_t index) {
  size_t nLoads = getNumLoadPorts();
  assert(index < nLoads);
  auto name = getOperation()->getAttrOfType<::mlir::StringAttr>(
      NameAnalysis::ATTR_NAME);
  assert(name && "name required for memory controller slot namer");
  MemoryControllerSlotNamer ret(MemoryControllerSlotNamer::PortType::Load,
                                name.str(), index);
  return ret;
}

//===----------------------------------------------------------------------===//
// LSQOp
//===----------------------------------------------------------------------===//

static void buildLSQGroupSizes(OpBuilder &odsBuilder, OperationState &odsState,
                               ArrayRef<unsigned> groupSizes) {
  SmallVector<int> sizesAttribute;
  for (unsigned size : groupSizes)
    sizesAttribute.push_back(size);
  odsState.addAttribute(LSQOp::getGroupSizesAttrName(odsState.name).strref(),
                        odsBuilder.getI32ArrayAttr(sizesAttribute));
}

void LSQOp::build(OpBuilder &odsBuilder, OperationState &odsState, Value memref,
                  Value memStart, ValueRange inputs, Value ctrlEnd,
                  ArrayRef<unsigned> groupSizes, unsigned numLoads) {
  // Memory operands
  odsState.addOperands({memref, memStart});
  odsState.addOperands(inputs);
  odsState.addOperands(ctrlEnd);

  // Data outputs (get their type from memref)
  MemRefType memrefType = cast<MemRefType>(memref.getType());
  MLIRContext *ctx = odsBuilder.getContext();
  odsState.types.append(numLoads, wrapChannel(memrefType.getElementType()));
  odsState.types.push_back(handshake::ControlType::get(ctx));
  buildLSQGroupSizes(odsBuilder, odsState, groupSizes);
}

void LSQOp::build(OpBuilder &odsBuilder, OperationState &odsState,
                  handshake::MemoryControllerOp mcOp, ValueRange inputs,
                  ArrayRef<unsigned> groupSizes, unsigned numLoads) {
  // Memory operands
  odsState.addOperands(inputs);

  // Data outputs (get their type from memref)
  MemRefType memrefType = mcOp.getMemRefType();
  MLIRContext *ctx = odsBuilder.getContext();
  Type dataType = wrapChannel(memrefType.getElementType());
  odsState.types.append(numLoads, dataType);

  // Add results for load/store address and store data
  Type addrType = handshake::ChannelType::getAddrChannel(ctx);
  odsState.types.append(2, addrType);
  odsState.types.push_back(dataType);

  // The LSQ is a slave interface in this case (the MC is the master), so it
  // doesn't produce a completion signal

  buildLSQGroupSizes(odsBuilder, odsState, groupSizes);
}

ParseResult LSQOp::parse(OpAsmParser &parser, OperationState &result) {
  SmallVector<OpAsmParser::UnresolvedOperand> operands;
  SmallVector<Type> resultTypes, operandTypes;
  llvm::SMLoc allOperandLoc = parser.getCurrentLocation();

  // Parse reference to memory region
  if (parser.parseLSquare())
    return failure();
  if (parser.parseOptionalKeyword("MC")) {
    // We expect something of the form "memref operand : memref type"
    OpAsmParser::UnresolvedOperand memrefOperand;
    Type memrefType;
    if (parser.parseOperand(memrefOperand) || parser.parseColon() ||
        parser.parseType(memrefType))
      return failure();
    operands.push_back(memrefOperand);
    operandTypes.push_back(memrefType);
  }
  if (parser.parseRSquare())
    return failure();

  // Parse memory operands
  if (parser.parseLParen() || parser.parseOperandList(operands) ||
      parser.parseRParen())
    return failure();

  // Parse group sizes and other attributes
  if (parser.parseOptionalAttrDict(result.attributes))
    return failure();

  // Parse operand and result types (function type)
  FunctionType funType;
  if (parser.parseColonType(funType))
    return failure();
  llvm::copy(funType.getInputs(), std::back_inserter(operandTypes));
  llvm::copy(funType.getResults(), std::back_inserter(resultTypes));

  // Set result types and resolve operand types
  result.addTypes(resultTypes);
  if (parser.resolveOperands(operands, operandTypes, allOperandLoc,
                             result.operands))
    return failure();
  return success();
}

void LSQOp::print(OpAsmPrinter &p) {
  // Print reference to memory region
  bool connectsToMC = isConnectedToMC();
  if (connectsToMC) {
    p << "[MC] ";
  } else {
    Value memref = getInputs().front();
    p << "[" << memref << " : " << memref.getType() << "] ";
  }

  // Print memory operands
  ValueRange inputs = getOperands();
  if (!connectsToMC) {
    // Skip the memref if present
    inputs = inputs.drop_front();
  }
  p << "(";
  for (Value oprd : inputs.drop_back(1))
    p << oprd << ", ";
  p << inputs.back() << ") ";

  // Print group sizes and other attributes
  p.printOptionalAttrDict((*this)->getAttrs());

  // Print result types
  p << " : ";
  p.printFunctionalType(inputs.getTypes(), getResults().getTypes());
}

/// Attempts to derive the ports for an LSQ. Fails if some of the ports fails to
/// be identified.
static LogicalResult getLSQPorts(LSQPorts &lsqPorts) {
  unsigned nextGroupIdx = 0, resIdx = 0;
  std::optional<unsigned> currentGroupRemaining;
  GroupMemoryPorts *currentGroup = nullptr;
  ValueRange memResults = lsqPorts.memOp->getResults();
  SmallVector<unsigned> groupSizes = lsqPorts.getLSQOp().getLSQGroupSizes();

  auto checkGroupIsValid = [&]() -> LogicalResult {
    if (!currentGroupRemaining)
      return lsqPorts.memOp->emitError()
             << "Access port must be precedeed by control port to start group";
    if (*currentGroupRemaining == 0)
      return lsqPorts.memOp->emitError()
             << "There are more access ports in group " << nextGroupIdx - 1
             << " than what the LSQ declares.";
    return success();
  };

  // Iterate over all memory inputs and figure out which ports are connected to
  // the memory controller
  auto inputIter = llvm::enumerate(lsqPorts.memOp->getOperands());
  auto currentIt = inputIter.begin();
  auto iterEnd = inputIter.end();

  unsigned lastIterOprd = lsqPorts.memOp->getNumOperands();
  if (lsqPorts.memOp.isMasterInterface()) {
    // Skip the memref and memory start signals as well as the ctrl end signal
    ++(++currentIt);
    --lastIterOprd;
  }
  for (; currentIt != iterEnd; ++currentIt) {
    auto input = *currentIt;
    if (input.index() == lastIterOprd)
      break;

    auto handleLoad = [&](handshake::LoadOp loadOp) -> LogicalResult {
      if (failed(checkAndSetBitwidth(input.value(), lsqPorts.addrWidth)) ||
          failed(checkAndSetBitwidth(memResults[resIdx], lsqPorts.dataWidth)) ||
          failed(checkGroupIsValid()))
        return failure();

      // Add a load port to the group
      currentGroup->accessPorts.push_back(
          LoadPort(loadOp, input.index(), resIdx++));
      --(*currentGroupRemaining);
      return success();
    };

    auto handleStore = [&](handshake::StoreOp storeOp) -> LogicalResult {
      auto dataInput = *(++currentIt);
      if (failed(checkAndSetBitwidth(input.value(), lsqPorts.addrWidth)) ||
          failed(checkAndSetBitwidth(dataInput.value(), lsqPorts.dataWidth)) ||
          failed(checkGroupIsValid()))
        return failure();

      // Add a store port to the group and decrement our group size by one
      currentGroup->accessPorts.push_back(StorePort(storeOp, input.index()));
      --(*currentGroupRemaining);
      return success();
    };

    auto handleMC = [&](handshake::MemoryControllerOp mcOp) -> LogicalResult {
      if (failed(checkAndSetBitwidth(input.value(), lsqPorts.dataWidth)) ||
          failed(checkAndSetBitwidth(memResults[resIdx], lsqPorts.addrWidth)) ||
          failed(checkAndSetBitwidth(memResults[resIdx + 1],
                                     lsqPorts.addrWidth)) ||
          failed(
              checkAndSetBitwidth(memResults[resIdx + 2], lsqPorts.dataWidth)))
        return failure();

      // Add the port to the list of ports from other memory interfaces
      lsqPorts.interfacePorts.push_back(
          MCLoadStorePort(mcOp, resIdx, input.index()));
      resIdx += 3;
      return success();
    };

    auto handleControl = [&](Operation *ctrlOp) -> LogicalResult {
      if (failed(checkAndSetBitwidth(input.value(), lsqPorts.ctrlWidth)))
        return failure();

      // Moves forward in our list of groups, checking that we do not overflow
      // it and that the previous one (if any) was completed
      if (nextGroupIdx == groupSizes.size())
        return lsqPorts.memOp.emitError()
               << "LSQ has more groups than it declares.";
      if (currentGroupRemaining && *currentGroupRemaining != 0)
        return lsqPorts.memOp.emitError()
               << "Group " << nextGroupIdx - 1 << " is missing "
               << *currentGroupRemaining
               << " access ports compared to what the LSQ declares.";
      currentGroupRemaining = groupSizes[nextGroupIdx++];

      // Allocate a new data stucture for the group's memory ports
      lsqPorts.groups.emplace_back(ControlPort(ctrlOp, input.index()));
      currentGroup = &lsqPorts.groups.back();
      return success();
    };

    Operation *portOp = backtrackToMemInput(input.value());
    LogicalResult res = failure();
    if (!portOp) {
      // Control signal may come directly from function arguments
      res = handleControl(portOp);
    } else {
      res = llvm::TypeSwitch<Operation *, LogicalResult>(portOp)
                .Case<handshake::LoadOp>(handleLoad)
                .Case<handshake::StoreOp>(handleStore)
                .Case<handshake::MemoryControllerOp>(handleMC)
                .Default(handleControl);
    }

    // Forward failure when parsing parts
    if (failed(res))
      return failure();
  }

  // Check that all groups have been accounted for
  if (nextGroupIdx != groupSizes.size())
    return lsqPorts.memOp->emitError()
           << "LSQ declares more groups than it connects to.";
  // Check that all memory results have been accounted for
  unsigned expectedResIdx = memResults.size();
  if (lsqPorts.memOp.isMasterInterface())
    expectedResIdx -= 1;
  if (resIdx != expectedResIdx) {
    return lsqPorts.memOp->emitError()
           << "Some memory results were unnacounted for when identifying ports";
  }
  return success();
}

LogicalResult LSQOp::verify() {
  // Group sizes must be strictly greater than 0
  SmallVector<unsigned> sizes = getLSQGroupSizes();
  if (sizes.empty())
    return emitError() << "LSQ needs to have at least one group.";
  for (unsigned size : sizes) {
    if (size == 0)
      return emitError() << "Group sizes must be stricly greater than 0.";
  }

  // Try to get the memort ports: this will catch most issues
  LSQPorts lsqPorts(*this);
  if (failed(getLSQPorts(lsqPorts)) || failed(verifyMemOp(lsqPorts)))
    return failure();

  // If there is a port to another memory interface it must be to an LSQ
  if (!lsqPorts.interfacePorts.empty()) {
    if (!isa<MCLoadStorePort>(lsqPorts.interfacePorts.front()))
      return emitError() << "The only memory interface port the LSQ supports "
                            "is to a memory controller.";
  }
  return success();
}

dynamatic::LSQPorts LSQOp::getPorts() {
  LSQPorts lsqPorts(*this);
  if (failed(getLSQPorts(lsqPorts)))
    assert(false && "failed to identify memory ports");
  return lsqPorts;
}

handshake::MemoryControllerOp LSQOp::getConnectedMC() {
  auto storeDataUsers = getResults().back().getUsers();
  if (storeDataUsers.empty())
    return nullptr;
  return dyn_cast_if_present<dynamatic::handshake::MemoryControllerOp>(
      *storeDataUsers.begin());
}

SmallVector<Value> LSQOp::getControlPaths(Operation *ctrlOp) {
  // Compute the set of group allocation signals to the LSQ
  DenseSet<Value> lsqGroupAllocs;
  LSQPorts ports = getPorts();
  ValueRange lsqInputs = getOperands();
  for (LSQGroup &group : ports.getGroups())
    lsqGroupAllocs.insert(lsqInputs[group->ctrlPort->getCtrlInputIndex()]);

  // Accumulate all outputs of the control operation that are part of the memory
  // control network; there are typically at most two for any given LSQ
  SmallVector<Value> resultsToAlloc;
  // Control channels to explore, starting from the control operation's results
  SmallVector<Value, 4> controlNet;
  // Control operations already explored from the control operation's results
  // (to avoid looping in the dataflow graph)
  SmallPtrSet<Operation *, 4> controlOps;

  for (OpResult res : ctrlOp->getResults()) {
    // We only care for control-only channels
    if (!isa<handshake::ControlType>(res.getType()))
      continue;

    // Reset the list of control channels to explore and the list of control
    // operations that we have already visited
    controlNet.clear();
    controlOps.clear();

    controlNet.push_back(res);
    controlOps.insert(ctrlOp);
    do {
      Value val = controlNet.pop_back_val();
      auto users = val.getUsers();
      assert(std::distance(users.begin(), users.end()) == 1 &&
             "IR is not materialized");
      Operation *succOp = *users.begin();

      if (lsqGroupAllocs.contains(val)) {
        // We have reached a group allocation to the same LSQ, stop the search
        // along this path
        resultsToAlloc.push_back(res);
        break;
      }

      // Make sure that we do not loop forever over the same control operations
      if (auto [_, newOp] = controlOps.insert(succOp); !newOp)
        continue;

      llvm::TypeSwitch<Operation *, void>(succOp)
          .Case<handshake::ConditionalBranchOp, handshake::BranchOp,
                handshake::MergeOp, handshake::MuxOp, handshake::ForkOp,
                handshake::LazyForkOp, handshake::BufferOp>([&](auto) {
            // If the successor just propagates the control path, add
            // all its results to the list of control channels to
            // explore
            llvm::copy(succOp->getResults(), std::back_inserter(controlNet));
          })
          .Case<handshake::ControlMergeOp>(
              [&](handshake::ControlMergeOp cmergeOp) {
                // Only the control merge's data output forwards the input
                controlNet.push_back(cmergeOp.getResult());
              });
    } while (!controlNet.empty());
  }

  return resultsToAlloc;
}

//===----------------------------------------------------------------------===//
// Specific port kinds
//===----------------------------------------------------------------------===//

dynamatic::FuncMemoryPorts
dynamatic::getMemoryPorts(handshake::MemoryOpInterface memOp) {
  if (auto mcOp = dyn_cast<handshake::MemoryControllerOp>((Operation *)memOp)) {
    MCPorts mcPorts(mcOp);
    if (failed(getMCPorts(mcPorts)))
      assert(false && "failed to identify memory ports");
    return mcPorts;
  }
  if (auto lsqOp = dyn_cast<handshake::LSQOp>((Operation *)memOp)) {
    LSQPorts lsqPorts(lsqOp);
    if (failed(getLSQPorts(lsqPorts)))
      assert(false && "failed to identify memory ports");
    return lsqPorts;
  }
  llvm_unreachable("unknown memory interface type");
}

handshake::MemoryOpInterface dynamatic::findMemInterface(Value val) {
  llvm::SmallDenseSet<Operation *, 2> explore(val.getUsers().begin(),
                                              val.getUsers().end());
  llvm::SmallDenseSet<Operation *, 2> visited;
  for (Operation *op : explore) {
    if (auto [_, newOp] = visited.insert(op); !newOp)
      continue;
    if (auto memOp = dyn_cast<handshake::MemoryOpInterface>(op))
      return memOp;
    if (isa<handshake::ExtSIOp, handshake::ExtUIOp, handshake::TruncIOp,
            handshake::ForkOp, handshake::LazyForkOp>(op))
      explore.insert(op->getUsers().begin(), op->getUsers().end());
  }
  return nullptr;
}

MemoryPort::MemoryPort(Operation *portOp, ArrayRef<unsigned> oprdIndices,
                       ArrayRef<unsigned> resIndices, Kind kind)
    : portOp(portOp), oprdIndices(oprdIndices), resIndices(resIndices),
      kind(kind) {}

ControlPort::ControlPort(Operation *ctrlOp, unsigned ctrlInputIdx)
    : MemoryPort(ctrlOp, {ctrlInputIdx}, {}, Kind::CONTROL) {}

LoadPort::LoadPort(handshake::LoadOp loadOp, unsigned addrInputIdx,
                   unsigned dataOutputIdx)
    : MemoryPort(loadOp, {addrInputIdx}, {dataOutputIdx}, Kind::LOAD) {}

handshake::LoadOp LoadPort::getLoadOp() const {
  return cast<handshake::LoadOp>(portOp);
}

StorePort::StorePort(handshake::StoreOp storeOp, unsigned addrInputIdx)
    : MemoryPort(storeOp, {addrInputIdx, addrInputIdx + 1}, {}, Kind::STORE) {}

handshake::StoreOp StorePort::getStoreOp() const {
  return cast<handshake::StoreOp>(portOp);
}

LSQLoadStorePort::LSQLoadStorePort(dynamatic::handshake::LSQOp lsqOp,
                                   unsigned loadAddrInputIdx,
                                   unsigned loadDataOutputIdx)
    : MemoryPort(lsqOp,
                 {loadAddrInputIdx, loadAddrInputIdx + 1, loadAddrInputIdx + 2},
                 {loadDataOutputIdx}, Kind::LSQ_LOAD_STORE) {}

handshake::LSQOp LSQLoadStorePort::getLSQOp() const {
  return cast<handshake::LSQOp>(portOp);
}

MCLoadStorePort::MCLoadStorePort(dynamatic::handshake::MemoryControllerOp mcOp,
                                 unsigned loadAddrOutputIdx,
                                 unsigned loadDataInputIdx)
    : MemoryPort(
          mcOp, {loadDataInputIdx},
          {loadAddrOutputIdx, loadAddrOutputIdx + 1, loadAddrOutputIdx + 2},
          Kind::MC_LOAD_STORE) {}

handshake::MemoryControllerOp MCLoadStorePort::getMCOp() const {
  return cast<handshake::MemoryControllerOp>(portOp);
}

//===----------------------------------------------------------------------===//
// GroupMemoryPorts
//===----------------------------------------------------------------------===//

GroupMemoryPorts::GroupMemoryPorts(ControlPort ctrlPort) : ctrlPort(ctrlPort) {}

unsigned GroupMemoryPorts::getNumInputs() const {
  unsigned numInputs = hasControl() ? 1 : 0;
  for (const MemoryPort &port : accessPorts) {
    if (isa<LoadPort>(port))
      numInputs += 1;
    else if (isa<StorePort>(port))
      numInputs += 2;
  }
  return numInputs;
}

unsigned GroupMemoryPorts::getNumResults() const {
  unsigned numResults = 0;
  for (const MemoryPort &port : accessPorts) {
    // There is one data output per load port
    if (isa<LoadPort>(port))
      numResults += 1;
  }
  return numResults;
}

size_t GroupMemoryPorts::getFirstOperandIndex() const {
  if (ctrlPort)
    return (*ctrlPort).getCtrlInputIndex();
  for (const MemoryPort &port : accessPorts) {
    if (auto indices = port.getOprdIndices(); !indices.empty())
      return indices.front();
  }
  return std::string::npos;
}

size_t GroupMemoryPorts::getLastOperandIndex() const {
  for (const MemoryPort &port : llvm::reverse(accessPorts)) {
    if (auto indices = port.getOprdIndices(); !indices.empty())
      return indices.back();
  }
  if (ctrlPort)
    return (*ctrlPort).getCtrlInputIndex();
  return std::string::npos;
}

size_t GroupMemoryPorts::getFirstResultIndex() const {
  for (const MemoryPort &port : accessPorts) {
    if (auto indices = port.getResIndices(); !indices.empty())
      return indices.front();
  }
  return std::string::npos;
}

size_t GroupMemoryPorts::getLastResultIndex() const {
  for (const MemoryPort &port : llvm::reverse(accessPorts)) {
    if (auto indices = port.getResIndices(); !indices.empty())
      return indices.front();
  }
  return std::string::npos;
}

//===----------------------------------------------------------------------===//
// FuncMemoryPorts (and children)
//===----------------------------------------------------------------------===//

mlir::ValueRange FuncMemoryPorts::getGroupInputs(unsigned groupIdx) {
  assert(groupIdx < groups.size() && "index higher than number of groups");
  size_t firstIdx = groups[groupIdx].getFirstOperandIndex();
  if (firstIdx == std::string::npos)
    return {};
  size_t lastIdx = groups[groupIdx].getLastOperandIndex();
  return memOp->getOperands().slice(firstIdx, lastIdx - firstIdx + 1);
}

mlir::ValueRange FuncMemoryPorts::getGroupResults(unsigned groupIdx) {
  assert(groupIdx < groups.size() && "index higher than number of groups");
  size_t firstIdx = groups[groupIdx].getFirstResultIndex();
  if (firstIdx == std::string::npos)
    return {};
  size_t lastIdx = groups[groupIdx].getLastResultIndex();
  return memOp->getResults().slice(firstIdx, lastIdx - firstIdx + 1);
}

namespace {
using FGetIndices = std::function<ArrayRef<unsigned>(const MemoryPort &)>;
} // namespace

static ValueRange getInterfaceValueRange(const FuncMemoryPorts &ports,
                                         ValueRange allValues,
                                         const FGetIndices &fGetIndices) {
  size_t firstIdx = std::string::npos;
  for (const MemoryPort &port : ports.interfacePorts) {
    if (auto indices = fGetIndices(port); !indices.empty()) {
      firstIdx = indices.front();
      break;
    }
  }
  if (firstIdx == std::string::npos)
    return {};

  for (const MemoryPort &port : llvm::reverse(ports.interfacePorts)) {
    if (auto indices = fGetIndices(port); !indices.empty())
      return allValues.slice(firstIdx, indices.back() - firstIdx + 1);
  }
  llvm_unreachable("no last index, this is impossible");
  return {};
}

ValueRange FuncMemoryPorts::getInterfacesInputs() {
  return getInterfaceValueRange(*this, memOp->getOperands(),
                                &MemoryPort::getOprdIndices);
}

ValueRange FuncMemoryPorts::getInterfacesResults() {
  return getInterfaceValueRange(*this, memOp->getResults(),
                                &MemoryPort::getResIndices);
}

MCBlock::MCBlock(GroupMemoryPorts *group, unsigned blockID)
    : blockID(blockID), group(group) {}

MCPorts::MCPorts(handshake::MemoryControllerOp mcOp) : FuncMemoryPorts(mcOp) {}

handshake::MemoryControllerOp MCPorts::getMCOp() const {
  return cast<handshake::MemoryControllerOp>(memOp);
}

MCBlock MCPorts::getBlock(unsigned blockIdx) {
  return MCBlock(&groups[blockIdx], getMCOp().getMCBlocks()[blockIdx]);
}

SmallVector<MCBlock> MCPorts::getBlocks() {
  SmallVector<MCBlock> mcBlocks;
  SmallVector<unsigned> blockIDs = getMCOp().getMCBlocks();
  for (auto [ports, id] : llvm::zip(groups, blockIDs))
    mcBlocks.emplace_back(&ports, id);
  return mcBlocks;
}

LSQLoadStorePort MCPorts::getLSQPort() const {
  assert(connectsToLSQ() && "no LSQ connected");
  std::optional<LSQLoadStorePort> lsqPort =
      dyn_cast<LSQLoadStorePort>(interfacePorts.front());
  assert(lsqPort && "lsq load/store port undefined");
  return *lsqPort;
}

LSQGroup::LSQGroup(GroupMemoryPorts *group, unsigned groupID)
    : groupID(groupID), group(group) {}

SmallVector<LSQGroup> LSQPorts::getGroups() {
  SmallVector<LSQGroup> lsqGroups;
  for (auto [idx, ports] : llvm::enumerate(groups))
    lsqGroups.emplace_back(&ports, idx);
  return lsqGroups;
}

LSQPorts::LSQPorts(handshake::LSQOp lsqOp) : FuncMemoryPorts(lsqOp) {}

handshake::LSQOp LSQPorts::getLSQOp() const {
  return cast<handshake::LSQOp>(memOp);
}

MCLoadStorePort LSQPorts::getMCPort() const {
  assert(connectsToMC() && "no MC connected");
  std::optional<MCLoadStorePort> mcPort =
      dyn_cast<MCLoadStorePort>(interfacePorts.front());
  assert(mcPort && "mc load/store port undefined");
  return *mcPort;
}

//===----------------------------------------------------------------------===//
// EndOp
//===----------------------------------------------------------------------===//

LogicalResult EndOp::verify() {
  // Number of operands must match number of function results
  TypeRange oprdTypes = getOperandTypes();
  TypeRange resTypes = getParentOp().getFunctionType().getResults();
  if (oprdTypes.size() != resTypes.size()) {
    return emitError() << "number of operands must match number of "
                          "function results, expected "
                       << resTypes.size() << " but got " << oprdTypes.size();
  }

  // Operand types must match function result types
  for (auto [idx, types] :
       llvm::enumerate(llvm::zip_equal(oprdTypes, resTypes))) {
    auto &[oprd, res] = types;
    if (oprd != res) {
      return emitError() << "operand " << idx << "'s type must match result "
                         << idx << "'s type, expected " << res << " but got "
                         << oprd;
    }
  }

  return success();
}

//===----------------------------------------------------------------------===//
// BundleOp
//===----------------------------------------------------------------------===//

ParseResult BundleOp::parse(OpAsmParser &parser, OperationState &result) {
  SmallVector<OpAsmParser::UnresolvedOperand, 4> signals;
  Type dataflowType;
  MLIRContext *ctx = parser.getContext();
  llvm::SMLoc operandLoc = parser.getCurrentLocation();

  if (parser.parseOperandList(signals) ||
      parser.parseOptionalAttrDict(result.attributes) || parser.parseColon() ||
      parser.parseKeyword("_") || parser.parseKeyword("to") ||
      parseHandshakeType(parser, dataflowType))
    return failure();
  result.addTypes(dataflowType);

  // Determine the type of all input signals and of all upstream signals based
  // on the first result's type
  SmallVector<Type, 4> signalTypes;
  llvm::TypeSwitch<Type, void>(dataflowType)
      .Case<ChannelType>([&](ChannelType channelType) {
        signalTypes.push_back(ControlType::get(ctx));
        signalTypes.push_back(channelType.getDataType());
        for (const ExtraSignal &extra : channelType.getExtraSignals()) {
          if (extra.downstream)
            signalTypes.push_back(extra.type);
          else
            result.addTypes(extra.type);
        }
      })
      .Case<ControlType>([&](auto) {
        IntegerType i1Type = IntegerType::get(ctx, 1);
        signalTypes.push_back(i1Type);
        result.addTypes(i1Type);
      });

  return parser.resolveOperands(signals, signalTypes, operandLoc,
                                result.operands);
}

void BundleOp::print(OpAsmPrinter &p) {
  p << " " << getOperands() << " ";
  p.printOptionalAttrDict((*this)->getAttrs());
  p << " : _ to ";
  printHandshakeType(p, getChannelLike().getType());
}

/// Common verifier for `handshake::BundleOp` and `handshake::UnbundleOp`
/// operations, which have the same semantics. Emits an error and fails if the
/// operation under verification has inconsistent operands/results; succeeds
/// otherwise.
static LogicalResult
verifyBundlingOp(Type channelLikeType, ValueRange upstreams,
                 ValueRange downstreams, bool isBundleOp,
                 function_ref<InFlightDiagnostic()> emitError) {
  // Define some keyword for error reporting based on whether the operation is a
  // bundle or unbundle
  StringRef downStr, upStr, actionStr;
  if (isBundleOp) {
    downStr = "operand";
    upStr = "result";
    actionStr = "bundling";
  } else {
    downStr = "result";
    upStr = "operand";
    actionStr = "unbundling";
  }

  if (auto channelType = dyn_cast<handshake::ChannelType>(channelLikeType)) {
    // The first and second downstream values must be the channel's control and
    // the data type, respectively
    if (downstreams.size() < 2) {
      return emitError() << "not enough " << downStr << "s, " << actionStr
                         << " a !handshake.channel should "
                            "produce at least two "
                         << downStr << "s";
    }
    if (!isa<handshake::ControlType>(downstreams.front().getType())) {
      return emitError()
             << "type mistmatch between expected !handshake.control type and "
                "operation's first "
             << downStr << " (" << downstreams.front().getType() << ")";
    }
    downstreams = downstreams.drop_front();
    if (channelType.getDataType() != downstreams.front().getType()) {
      return emitError() << "type mismatch between channel's data type ("
                         << channelType.getDataType()
                         << ") and operation's second " << downStr << " ("
                         << downstreams.front().getType() << ")";
    }
    downstreams = downstreams.drop_front();

    // The channel's extra signals must be reflected in number and types in the
    // operation's operands and results depending on their direction
    auto downstreamIt = downstreams.begin();
    auto upstreamIt = upstreams.begin();
    for (const ExtraSignal &extra : channelType.getExtraSignals()) {
      auto handleExtraSignal = [&](auto &it, ValueRange values,
                                   StringRef valueType,
                                   unsigned valOffset) -> LogicalResult {
        if (it == values.end()) {
          return emitError()
                 << "not enough " << valueType
                 << "s, no value for extra signal '" << extra.name << "'";
        }
        if (extra.type != (*it).getType()) {
          unsigned valIdx = std::distance(values.begin(), it) + valOffset;
          return emitError()
                 << "type mismatch between extra signal '" << extra.name
                 << "' (" << extra.type << ") and " << valIdx << "-th "
                 << valueType << " (" << (*it).getType() << ")";
        }
        ++it;
        return success();
      };

      if (extra.downstream) {
        if (failed(handleExtraSignal(downstreamIt, downstreams, downStr, 2)))
          return failure();
      } else {
        if (failed(handleExtraSignal(upstreamIt, upstreams, upStr, 1)))
          return failure();
      }
    }
    if (downstreamIt != downstreams.end()) {
      return emitError()
             << "too many extra downstream values provided, expected "
             << std::distance(downstreams.begin(), downstreamIt) << " but got "
             << downstreams.size();
    }
    if (upstreamIt != upstreams.end()) {
      return emitError() << "too many extra upstream values provided, expected "
                         << std::distance(upstreams.begin(), upstreamIt)
                         << " but got " << upstreams.size();
    }
  } else {
    assert(isa<handshake::ControlType>(channelLikeType) && "expected control");
    OpBuilder builder(channelLikeType.getContext());
    IntegerType i1Type = builder.getIntegerType(1);
    if (upstreams.size() != 1 || upstreams.front().getType() != i1Type)
      return emitError() << "expected single i1 " << upStr << " for ready";
    if (downstreams.size() != 1 || downstreams.front().getType() != i1Type)
      return emitError() << "expected single i1 " << downStr << " for valid";
  }

  return success();
}

void BundleOp::build(OpBuilder &odsBuilder, OperationState &odsState,
                     Value ctrl, Value data, ValueRange downstreams,
                     ChannelType channelType) {
  assert(isa<handshake::ControlType>(ctrl.getType()) &&
         "expected !handshake.control");
  assert(cast<handshake::ControlType>(ctrl.getType()).getNumExtraSignals() ==
             0 &&
         "expected ctrl to have no extra signals");
  assert(handshake::ChannelType::isSupportedSignalType(data.getType()) &&
         "unsupported data type");
  assert(downstreams.size() == channelType.getNumDownstreamExtraSignals() &&
         "incorrect number of extra downstream signals");

  odsState.addOperands({ctrl, data});
  odsState.addOperands(downstreams);

  // The operation produces the bundled channel type as well as any upstream
  // signal in the channel separately (in the order in which they are declared
  // by the channel)
  odsState.addTypes(channelType);
  for (const ExtraSignal &extra : channelType.getExtraSignals()) {
    if (!extra.downstream)
      odsState.addTypes(extra.type);
  }
}

LogicalResult BundleOp::verify() {
  return verifyBundlingOp(getChannelLike().getType(), getUpstreams(),
                          getSignals(), true, [&]() { return emitError(); });
}

//===----------------------------------------------------------------------===//
// UnbundleOp
//===----------------------------------------------------------------------===//

ParseResult UnbundleOp::parse(OpAsmParser &parser, OperationState &result) {
  SmallVector<OpAsmParser::UnresolvedOperand, 4> operands;
  OpAsmParser::UnresolvedOperand &channelLike = operands.emplace_back();
  Type dataflowType;
  MLIRContext *ctx = parser.getContext();
  llvm::SMLoc operandLoc = parser.getCurrentLocation();

  // Parse operands
  if (parser.parseOperand(channelLike))
    return failure();
  if (!parser.parseOptionalLSquare()) {
    if (parser.parseOperandList(operands) || parser.parseRSquare())
      return failure();
  }

  // Parse attribute dictionarry and type
  if (parser.parseOptionalAttrDict(result.attributes) || parser.parseColon() ||
      parseHandshakeType(parser, dataflowType) || parser.parseKeyword("to") ||
      parser.parseKeyword("_"))
    return failure();

  // Determine the type of all output signals and of all upstream signals based
  // on the first operand's type
  SmallVector<Type, 4> operandTypes;
  operandTypes.push_back(dataflowType);
  llvm::TypeSwitch<Type, void>(dataflowType)
      .Case<ChannelType>([&](ChannelType channelType) {
        result.addTypes({ControlType::get(ctx), channelType.getDataType()});
        for (const ExtraSignal &extra : channelType.getExtraSignals()) {
          if (extra.downstream)
            result.addTypes(extra.type);
          else
            operandTypes.push_back(extra.type);
        }
      })
      .Case<ControlType>([&](auto) {
        IntegerType i1Type = IntegerType::get(ctx, 1);
        result.addTypes(i1Type);
        operandTypes.push_back(i1Type);
      });

  return parser.resolveOperands(operands, operandTypes, operandLoc,
                                result.operands);
}

void UnbundleOp::print(OpAsmPrinter &p) {
  p << " " << getChannelLike() << " ";
  if (OperandRange upstreams = getUpstreams(); !upstreams.empty())
    p << "[ " << upstreams << " ] ";
  p.printOptionalAttrDict((*this)->getAttrs());
  p << " : ";
  printHandshakeType(p, getChannelLike().getType());
  p << " to _ ";
}

LogicalResult UnbundleOp::inferReturnTypes(
    MLIRContext *context, std::optional<Location> location, ValueRange operands,
    DictionaryAttr attributes, mlir::OpaqueProperties properties,
    mlir::RegionRange regions,
    SmallVectorImpl<mlir::Type> &inferredReturnTypes) {

  Type channelLikeType = operands.front().getType();
  if (auto channelType = dyn_cast<handshake::ChannelType>(channelLikeType)) {
    inferredReturnTypes.push_back(handshake::ControlType::get(context));
    inferredReturnTypes.push_back(channelType.getDataType());
    // All downstream extra signals get unbundled after the control/data
    for (const ExtraSignal &extra : channelType.getExtraSignals()) {
      if (extra.downstream)
        inferredReturnTypes.push_back(extra.type);
    }
  } else {
    assert(isa<handshake::ControlType>(channelLikeType) && "expected control");
    OpBuilder builder(context);
    inferredReturnTypes.push_back(builder.getIntegerType(1));
  }

  return success();
}

LogicalResult UnbundleOp::verify() {
  return verifyBundlingOp(getChannelLike().getType(), getUpstreams(),
                          getSignals(), false, [&]() { return emitError(); });
}

//===----------------------------------------------------------------------===//
// CmpFOp
//===----------------------------------------------------------------------===//

LogicalResult
CmpFOp::inferReturnTypes(MLIRContext *context, std::optional<Location> location,
                         ValueRange operands, DictionaryAttr attributes,
                         mlir::OpaqueProperties properties,
                         mlir::RegionRange regions,
                         SmallVectorImpl<mlir::Type> &inferredReturnTypes) {
  OpBuilder builder(context);
  inferredReturnTypes.push_back(ChannelType::get(
      builder.getIntegerType(1),
      // We can assume that
      // - operand[0] exists
      // - operand[0] is a channel type
      // - all operands have the same extra signals
      // Note that this cast throws an error if the assumption is not met
      cast<ChannelType>(operands[0].getType()).getExtraSignals()));
  return success();
}

//===----------------------------------------------------------------------===//
// CmpIOp
//===----------------------------------------------------------------------===//

LogicalResult
CmpIOp::inferReturnTypes(MLIRContext *context, std::optional<Location> location,
                         ValueRange operands, DictionaryAttr attributes,
                         mlir::OpaqueProperties properties,
                         mlir::RegionRange regions,
                         SmallVectorImpl<mlir::Type> &inferredReturnTypes) {
  OpBuilder builder(context);
  inferredReturnTypes.push_back(ChannelType::get(
      builder.getIntegerType(1),
      // We can assume that
      // - operand[0] exists
      // - operand[0] is a channel type
      // - all operands have the same extra signals
      // Note that this cast throws an error if the assumption is not met
      cast<ChannelType>(operands[0].getType()).getExtraSignals()));
  return success();
}

bool CmpIOp::isSignedComparison() {
  switch (getPredicate()) {
  case CmpIPredicate::slt:
  case CmpIPredicate::sle:
  case CmpIPredicate::sgt:
  case CmpIPredicate::sge:
    return true;
  default:
    return false;
  }
}

//===----------------------------------------------------------------------===//
// ExtSIOp
//===----------------------------------------------------------------------===//

/// Folds an extension operation if it is preceeded by another extension
/// operation of the same type of if its operand/result types are the same.
template <typename Op>
static OpFoldResult foldExtOp(Op op) {
  if (auto defExtOp = op.getIn().template getDefiningOp<Op>()) {
    // Bypass the preceeding extension operation
    op.getInMutable().assign(defExtOp.getIn());
    return op.getOut();
  }

  unsigned srcWidth = op.getIn().getType().getDataBitWidth();
  unsigned dstWidth = op.getOut().getType().getDataBitWidth();
  if (srcWidth == dstWidth)
    return op.getIn();
  return nullptr;
}

OpFoldResult ExtSIOp::fold(FoldAdaptor adaptor) { return foldExtOp(*this); }

/// Extension operations can only extend to a channel with a wider data type and
/// identical extra signals.
template <typename Op>
static LogicalResult verifyExtOp(Op op) {
  ChannelType srcType = op.getIn().getType();
  ChannelType dstType = op.getOut().getType();

  if (srcType.getDataBitWidth() > dstType.getDataBitWidth()) {
    return op.emitError() << "result channel's data type "
                          << dstType.getDataType()
                          << " must be wider than operand type "
                          << srcType.getDataType();
  }
  return success();
}

LogicalResult ExtSIOp::verify() { return verifyExtOp(*this); }

//===----------------------------------------------------------------------===//
// ExtUIOp
//===----------------------------------------------------------------------===//

OpFoldResult ExtUIOp::fold(FoldAdaptor adaptor) { return foldExtOp(*this); }

LogicalResult ExtUIOp::verify() { return verifyExtOp(*this); }

//===----------------------------------------------------------------------===//
// TruncIOp
//===----------------------------------------------------------------------===//

OpFoldResult TruncIOp::fold(FoldAdaptor adaptor) {
  if (auto defTruncOp = getIn().getDefiningOp<TruncIOp>()) {
    // Bypass the preceeding truncation operation
    getInMutable().assign(defTruncOp.getIn());
    return getResult();
  }

  Operation *defOp = getIn().getDefiningOp();
  if (isa_and_present<ExtSIOp, ExtUIOp>(defOp)) {
    Value src = defOp->getOperand(0);
    unsigned srcWidth = cast<ChannelType>(src.getType()).getDataBitWidth();
    unsigned dstWidth = getOut().getType().getDataBitWidth();
    if (srcWidth > dstWidth) {
      // Bypass the preceeding extension operation
      getInMutable().assign(src);
      return getResult();
    }
    if (srcWidth == dstWidth) {
      // Bypass the preceeding extension operation and the truncation
      return src;
    }
    // The extension followed by the truncation amounts to a narrower
    // extension, which a folder cannot create: a folded result must have the
    // type of the result it replaces. `ArithExtToTruncOpt` (in the bitwidth
    // optimization pass) rewrites this case.
    return nullptr;
  }

  // Identical operand and result types mean that the trunc is a no-op
  unsigned srcWidth = getIn().getType().getDataBitWidth();
  unsigned dstWidth = getOut().getType().getDataBitWidth();
  if (srcWidth == dstWidth)
    return getIn();
  return nullptr;
}

LogicalResult TruncIOp::verify() {
  ChannelType srcType = getIn().getType();
  ChannelType dstType = getOut().getType();

  if (srcType.getDataBitWidth() < dstType.getDataBitWidth()) {
    return emitError() << "result channel's data type " << dstType.getDataType()
                       << " must be narrower than operand type "
                       << srcType.getDataType();
  }
  return success();
}

//===----------------------------------------------------------------------===//
// Memory Controller GetOperandName and GetResultName Utilities
//===----------------------------------------------------------------------===//

/// Load/Store base signal names common to all memory interfaces
static constexpr llvm::StringLiteral MEMREF("memref"), MEM_START("memStart"),
    MEM_END("memEnd"), CTRL_END("ctrlEnd"), CTRL("ctrl"), LD_ADDR("ldAddr"),
    LD_DATA("ldData"), ST_ADDR("stAddr"), ST_DATA("stData");

static inline std::string getArrayElemName(const Twine &name, unsigned idx) {
  return name.str() + "_" + std::to_string(idx);
}

inline static StringRef getIfControlOprd(MemoryOpInterface memOp,
                                         unsigned idx) {
  if (!memOp.isMasterInterface())
    return "";
  switch (idx) {
  case 0:
    return MEMREF;
  case 1:
    return MEM_START;
  default:
    return idx == memOp->getNumOperands() - 1 ? CTRL_END : "";
  }
}

static StringRef getIfControlRes(MemoryOpInterface memOp, unsigned idx) {
  if (memOp.isMasterInterface() && idx == memOp->getNumResults() - 1)
    return MEM_END;
  return "";
}

/// Common operand naming logic for memory controllers and LSQs.
inline static std::string getMemOperandName(const FuncMemoryPorts &ports,
                                            unsigned idx) {
  // Iterate through all memory ports to find out the type of the operand
  unsigned ctrlIdx = 0, loadIdx = 0, storeIdx = 0;
  for (const GroupMemoryPorts &blockPorts : ports.groups) {
    if (blockPorts.hasControl()) {
      if (idx == blockPorts.ctrlPort->getCtrlInputIndex())
        return getArrayElemName(CTRL, ctrlIdx);
      ++ctrlIdx;
    }
    for (const MemoryPort &accessPort : blockPorts.accessPorts) {
      if (std::optional<LoadPort> loadPort = dyn_cast<LoadPort>(accessPort)) {
        if (loadPort->getAddrInputIndex() == idx)
          return getArrayElemName(LD_ADDR, loadIdx);
        ++loadIdx;
      } else {
        std::optional<StorePort> storePort = cast<StorePort>(accessPort);
        if (storePort->getAddrInputIndex() == idx)
          return getArrayElemName(ST_ADDR, storeIdx);
        if (storePort->getDataInputIndex() == idx)
          return getArrayElemName(ST_DATA, storeIdx);
        ++storeIdx;
      }
    }
  }

  return "";
}

/// Common result naming logic for memory controllers and LSQs.
static std::string getMemResultName(FuncMemoryPorts &ports, unsigned idx) {
  // Iterate through all memory ports to find out the type of the
  // operand
  unsigned loadIdx = 0;
  for (const GroupMemoryPorts &blockPorts : ports.groups) {
    for (const MemoryPort &accessPort : blockPorts.accessPorts) {
      if (std::optional<LoadPort> loadPort = dyn_cast<LoadPort>(accessPort)) {
        if (loadPort->getDataOutputIndex() == idx)
          return getArrayElemName(LD_DATA, loadIdx);
        ++loadIdx;
      }
    }
  }
  return "";
}

std::string LSQOp::getOperandName(unsigned idx) {

  assert(idx < getOperation()->getNumOperands() && "index too high");

  if (StringRef name = getIfControlOprd(*this, idx); !name.empty())
    return name.str();

  // Try to get the operand name from the regular ports
  LSQPorts lsqPorts = getPorts();
  if (std::string name = getMemOperandName(lsqPorts, idx); !name.empty())
    return name;

  // Get the operand name from a port to a memory controller
  assert(lsqPorts.connectsToMC() && "expected LSQ to connect to MC");
  assert(lsqPorts.getMCPort().getLoadDataInputIndex() == idx &&
         "unknown LSQ/MC operand");
  return "ldDataFromMC";
}

std::string LSQOp::getResultName(unsigned idx) {
  assert(idx < getOperation()->getNumResults() && "index too high");

  if (StringRef name = getIfControlRes(*this, idx); !name.empty())
    return name.str();

  // Try to get the operand name from the regular ports
  LSQPorts lsqPorts = getPorts();
  if (std::string name = getMemResultName(lsqPorts, idx); !name.empty())
    return name;

  // Get the operand name from a port to a memory controller
  assert(lsqPorts.connectsToMC() && "expected LSQ to connect to MC");
  MCLoadStorePort mcPort = lsqPorts.getMCPort();
  if (mcPort.getLoadAddrOutputIndex() == idx)
    return "ldAddrToMC";
  if (mcPort.getStoreAddrOutputIndex() == idx)
    return "stAddrToMC";
  assert(mcPort.getStoreDataOutputIndex() == idx && "unknown LSQ/MC result");
  return "stDataToMC";
}

std::string MemoryControllerOp::getOperandName(unsigned idx) {
  assert(idx < getOperation()->getNumOperands() && "index too high");

  if (StringRef name = getIfControlOprd(*this, idx); !name.empty())
    return name.str();

  // Try to get the operand name from the regular ports
  MCPorts mcPorts = getPorts();
  if (std::string name = getMemOperandName(mcPorts, idx); !name.empty())
    return name;

  // Get the operand name from a port to an LSQ
  assert(mcPorts.connectsToLSQ() && "expected MC to connect to LSQ");
  LSQLoadStorePort lsqPort = mcPorts.getLSQPort();
  if (lsqPort.getLoadAddrInputIndex() == idx)
    return getArrayElemName(LD_ADDR, mcPorts.getNumPorts<LoadPort>());
  if (lsqPort.getStoreAddrInputIndex() == idx)
    return getArrayElemName(ST_ADDR, mcPorts.getNumPorts<StorePort>());
  assert(lsqPort.getStoreDataInputIndex() == idx && "unknown MC/LSQ operand");
  return getArrayElemName(ST_DATA, mcPorts.getNumPorts<StorePort>());
}

std::string MemoryControllerOp::getResultName(unsigned idx) {
  assert(idx < getOperation()->getNumResults() && "index too high");

  if (StringRef name = getIfControlRes(*this, idx); !name.empty())
    return name.str();

  // Try to get the operand name from the regular ports
  MCPorts mcPorts = getPorts();
  if (std::string name = getMemResultName(mcPorts, idx); !name.empty())
    return name;

  // Get the operand name from a port to an LSQ
  assert(mcPorts.connectsToLSQ() && "expected MC to connect to LSQ");
  LSQLoadStorePort lsqPort = mcPorts.getLSQPort();
  assert(lsqPort.getLoadDataOutputIndex() == idx && "unknown MC/LSQ result");
  return getArrayElemName(LD_DATA, mcPorts.getNumPorts<LoadPort>());
}

#define GET_OP_CLASSES
#include "dynamatic/Dialect/Handshake/Handshake.cpp.inc"
