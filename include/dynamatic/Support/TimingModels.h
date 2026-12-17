//===- TimingModels.h - Parse/Represent comp. timing models -----*- C++ -*-===//
//
// Dynamatic is under the Apache License v2.0 with LLVM Exceptions.
// See https://llvm.org/LICENSE.txt for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
//===----------------------------------------------------------------------===//
//
// This file declares the infrastrucure to parse, represent, and query timing
// models for RTL components, here represented as MLIR operations. The component
// timing characterizations that are at the source of our timing models, notably
// used during buffer placement, can be obtained from external tools. These
// characterizations must then be represented in our JSON data format (needs
// formal documentation!) which can then be deserialized into the C++ data types
// defined in this file.
//
//===----------------------------------------------------------------------===//

#ifndef DYNAMATIC_SUPPORT_TIMINGMODELS_H
#define DYNAMATIC_SUPPORT_TIMINGMODELS_H

#include "dynamatic/Support/LLVM.h"
#include "dynamatic/Support/Utils/Utils.h"
#include "llvm/ADT/StringMap.h"
#include "llvm/ADT/StringSet.h"
#include "llvm/Support/Debug.h"
#include "llvm/Support/JSON.h"
#include <functional>
#include <unordered_map>

namespace dynamatic {

/// Maximum datawidth supported by the timing models.
const unsigned MAX_DATAWIDTH = 64;

/// Gets the datawidth of an operation, for use in determining which data point
/// of a bitwidth-dependent metric to pick.
///
/// TODO: Computations for some of the Handshake operations are shady at best
/// due to unclear semantics that we inherit from legacy Dynamatic. Some
/// conservative choices were made, but we should go back to that and clarify
/// everything at some point.
unsigned getOpDatawidth(Operation *op);

/// Represents a metric of type M that is bitwidth-dependent i.e., whose value
/// changes depending on the bitwidth of the signal it refers to. Internally, it
/// maps any number of the metric's data points (with no specific order) with
/// the bitwidth at which they were measured.
template <typename M>
struct BitwidthDepMetric {
public:
  /// Data points for the metric, mapping a bitwidth with the metric's value at
  /// that bitwidth.
  std::unordered_map<unsigned, M> data;

  /// Determines the value of the metric at the bitwidth that is closest and
  /// greater than or equal to the passed bitwidth. Fails if the bitwidth is
  /// strictly larger than the data point with largest bitwidth; succeeds and
  /// sets the metric's value otherwise. For the returned metric to make any
  /// sense, the metric must be monotonically increasing with respect to the
  /// bitwidth.
  FailureOr<std::reference_wrapper<const M>> select(unsigned bitwidth) const {
    std::optional<unsigned> widthCeil;
    const M *metricCeil = nullptr;

    // Iterate over the available bitwidths and determine which is the closest
    // one above the operation's bitwidth
    for (const auto &[width, metric] : data) {
      if (width >= bitwidth) {
        if (!widthCeil.has_value() || *widthCeil > width) {
          widthCeil = width;
          metricCeil = &metric;
        }
      }
    }

    if (!widthCeil.has_value())
      // If the maximum bitwidth in the model is strictly lower than the
      // operation's data bitwidth, then we do not know what delay to set and
      // we have to fail
      return failure();

    // convert from pointer to a const reference wrapper
    return std::cref(*metricCeil);
  }

  /// Determines the value of the metric at the bitwidth that is closest and
  /// greater than or equal to the passed operation's datawidth. See override's
  /// documentation for more details.
  FailureOr<std::reference_wrapper<const M>> select(Operation *op) const {
    return select(getOpDatawidth(op));
  }

  /// The widest characterised bitwidth; fails only when there is no data
  /// point at all. For a metric that does not grow with the bitwidth (a
  /// unit's latency is its stage count, a generator parameter) the entry at
  /// this bitwidth is the value for any wider operation too.
  FailureOr<unsigned> widestBitwidth() const {
    std::optional<unsigned> widest;
    for (const auto &[width, m] : data)
      if (!widest.has_value() || width > *widest)
        widest = width;
    if (!widest.has_value())
      return failure();
    return *widest;
  }
};

/// Represents a delay-dependent latency: maps any number of internal
/// combinational delays (with no specific order) to the latency measured at
/// that delay.
struct DelayDepMetric {
public:
  /// Data points for the metric, mapping a delay with the metric's value
  std::map<double, double> data;

  /// Computes and returns the metric value for the highest delay that does not
  /// exceed the target period—effectively selecting the fastest implementation
  /// that still meets timing constraints.
  ///
  /// Based on observed trends, higher combinational delays generally correspond
  /// to lower latency, due to deeper pipelining.
  /// This assumption motivates the selection strategy.
  FailureOr<double> selectLatency(double targetPeriod) const {
    std::optional<double> opDelayCeil;
    double metricFloor = 0.0;
    // Find highest delay that's <= targetPeriod
    for (const auto &[opDelay, val] : data) {
      if (opDelay <= targetPeriod) {
        if (!opDelayCeil.has_value() || *opDelayCeil < opDelay) {
          opDelayCeil = opDelay;
          metricFloor = val;
        }
      }
    }

    // If no suitable delay found, fall back to lowest available delay
    if (!opDelayCeil.has_value()) {
      if (data.empty())
        return failure();

      llvm::dbgs()
          << "CRITICAL WARNING: an operator has no known implementation "
          << "capable of running at the requested operating frequency. "
          << "Closest match selected. Consider increasing target clock period "
          << "or adding an appropriate implementation.\n";

      auto minIt = std::min_element(data.begin(), data.end());
      opDelayCeil = minIt->first;
      metricFloor = minIt->second;
    }

    return metricFloor;
  }

  FailureOr<double> selectDelay(double targetPeriod) const {
    std::optional<double> opDelayCeil;
    // Find highest delay that's <= targetPeriod
    for (const auto &[opDelay, val] : data) {
      if (opDelay <= targetPeriod) {
        if (!opDelayCeil.has_value() || *opDelayCeil < opDelay) {
          opDelayCeil = opDelay;
        }
      }
    }

    // If no suitable delay found, fall back to lowest available delay
    if (!opDelayCeil.has_value()) {
      if (data.empty())
        return failure();

      llvm::dbgs()
          << "CRITICAL WARNING: an operator has no known implementation "
          << "capable of running at the requested operating frequency. "
          << "Closest match selected. Consider increasing target clock period "
          << "or adding an appropriate implementation.\n";

      auto minIt = std::min_element(data.begin(), data.end());
      opDelayCeil = minIt->first;
    }

    return *opDelayCeil;
  }
};

/// Represents a metric of type M that is retiming-path-dependent:
/// a unit with multiple independent retiming paths
/// may have different timing info along those paths
/// Lookup is by exact path id; ops with a single retiming path use id 0.
struct PathDepMetric {
public:
  /// Data points for the metric, mapping a retiming-path id to the
  /// bitwidth-dependent timing metric for that path.
  std::unordered_map<unsigned, BitwidthDepMetric<DelayDepMetric>> data;

  /// Returns a reference to the metric stored for the given path id. Fails
  /// if the path id is not present.
  FailureOr<std::reference_wrapper<const BitwidthDepMetric<DelayDepMetric>>>
  select(unsigned pathId) const {
    auto it = data.find(pathId);
    if (it == data.end())
      return failure();
    // convert to const reference wrapper
    return std::cref(it->second);
  }
};

/// Deserializes a JSON value into a BitwidthDepMetric<double>. See
/// ::llvm::json::Value's documentation for a longer description of this
/// function's behavior.
bool fromJSON(const llvm::json::Value &value, BitwidthDepMetric<double> &metric,
              llvm::json::Path path);

/// Deserializes a JSON map keyed by combinational-delay strings into a
/// DelayDepMetric, populating its delay->latency table.
bool fromJSON(const llvm::json::Value &value, DelayDepMetric &metric,
              llvm::json::Path path);

/// Deserializes a JSON map into a BitwidthDepMetric<DelayDepMetric>,
/// deserializing each value with the DelayDepMetric fromJSON above.
bool fromJSON(const llvm::json::Value &value,
              BitwidthDepMetric<DelayDepMetric> &metric, llvm::json::Path path);

/// Deserializes a JSON map keyed by retiming-path id into a per-path timing
/// metric, deserializing each value with the BitwidthDepMetric<DelayDepMetric>
/// overload above.
bool fromJSON(const llvm::json::Value &value,
              PathDepMetric &latAndMaxFreqByPath, llvm::json::Path path);

/// Stores the timing model for an operation's type, usually parsed from a JSON
/// file. It stores the operation's (datawidth-dependent) latencies,
/// (datawidth-dependent) data delays, valid wire delay, and ready wire delay.
/// It also stores that same information for the operation's input ports (as a
/// whole) and output ports (as a whole), accompanied by a number of transparent
/// and opaque buffer slots that may be present at the operation's ports.
struct TimingModel {
public:
  struct PortModel {
    /// Port's data delay, depending on its bitwidth.
    BitwidthDepMetric<double> dataDelay;
    /// Delay of port's valid wire.
    double validDelay = 0.0;
    /// Delay of port's ready wire.
    double readyDelay = 0.0;
    /// The valid and ready delays at every data width the model measured
    /// them at (`validDelay` and `readyDelay` are the "1" entries): a
    /// register's enable, or the select of a slot's multiplexer, fans out
    /// over the data, so they grow with it.
    BitwidthDepMetric<double> validDelays, readyDelays;

    /// The data delay at `bitwidth`: the entry at the smallest width at or
    /// above it; past the widest, the widest, which understates what the
    /// width adds to a register's path (an enable's or a select's fan-out)
    /// but does not leave the register out.
    double dataDelayAt(unsigned bitwidth) const;
    /// The valid delay at `bitwidth`, as `dataDelayAt`; `validDelay` when the
    /// model has it at no width but "1".
    double validDelayAt(unsigned bitwidth) const;
    /// The ready delay at `bitwidth`, as `validDelayAt`.
    double readyDelayAt(unsigned bitwidth) const;
  };

  /// Operation's latency and max frequency (as clock period)
  /// rather than a sensible characterization system
  /// we pretend latency and max frequency info is dependent on
  /// retiming path, bitwidth, and target frequency (as clock period)
  /// (so target clock period is an input,
  /// and max frequency (as clock period) is a value returned)
  ///
  /// This is done with a confusing stack of dictionaries
  /// rather a triplet based key
  /// because the data structures are coupled to more than one system :(
  PathDepMetric latAndMaxFreqByPath;

  /// Operation's data delay, depending on its bitwidth.
  BitwidthDepMetric<double> dataDelay;
  /// Delay of valid wire.
  double validDelay = 0.0;
  /// Delay of ready wire.
  double readyDelay = 0.0;

  /// Input ports' timing model: for a unit with registers, the delay from
  /// an input port into one, its setup included (`inport`).
  PortModel inputModel;
  /// Output ports' timing model: for a unit with registers, the delay from
  /// one to an output port, its clock to output included (`outport`).
  PortModel outputModel;

  /// Combinational delay from any valid input to a ready output pin.
  double validToReady = 0.0;
  /// Combinational delay from the condition input pin to any valid output pin.
  double condToValid = 0.0;
  /// Combinational delay from the condition input pin to any ready output pin.
  double condToReady = 0.0;
  /// Combinational delay from any valid input pin to the condition output pin.
  double validToCond = 0.0;
  /// Combinational delay from any valid input to any data output.
  double validToData = 0.0;
  /// A commit's kill (`handshake.commit`, "VK" and "RK"): the combinational
  /// delay from its valid in, and from its ready out, to its kill. Zero in a
  /// model without them, and for every unit with no kill out. A commit whose
  /// kill comes when its token is first offered has no ready-to-kill path.
  double validToKill = 0.0;
  double readyToKill = 0.0;

  /// Computes the total data delay (input + internal + output delays) for a
  /// specific bitwidth. Fails if the provided bitwidth exceeds the highest data
  /// bitwidth in the model. On success, sets the last argument to the data
  /// delay.
  LogicalResult getTotalDataDelay(unsigned bitwidth, double &delay) const;
};

/// Deserializes a JSON value into a TimingModel. See ::llvm::json::Value's
/// documentation for a longer description of this function's behavior.
bool fromJSON(const llvm::json::Value &jsonValue, TimingModel &model,
              llvm::json::Path path);

/// Deserializes a JSON value into a TimingModel. See ::llvm::json::Value's
/// documentation for a longer description of this function's behavior.
bool fromJSON(const llvm::json::Value &jsonValue, TimingModel::PortModel &model,
              llvm::json::Path path);

/// Input or output of a unit.
/// signal is used to select which CPVar the delay applies to
struct SpecTimingPort {
  std::string name;
  SignalType signal;
};

/// One measurement of an internal delay at one combination of unit parameters
/// currently hardcoded to select only by bitwidth
/// since that's what we actually do
struct SpecTimingDelay {
  unsigned bitwidth;
  double delay;
};

struct SpecTimingDelayList {
  // add a delay
  void addDelay(SpecTimingDelay delay) { delays.push_back(std::move(delay)); }

  // choose delay from list of delays based on bitwidth
  double selectDelay(unsigned bitwidth) const {
    // there must be at least one delay to choose a delay from
    assert(!delays.empty() && "spec timing delays are empty");

    // largest bitwidth and its delay, used as a fallback
    unsigned widthMax = 0;
    double maxDelay = 0.0;

    // delay bitwidth closest
    // that is also larger
    std::optional<unsigned> widthCeil;
    double ceilDelay;

    // single pass over the delays computing both the ceiling and the maximum
    for (const SpecTimingDelay &s : delays) {
      unsigned delayBitwidth = s.bitwidth;

      // check if we have found a closer bitwidth
      // that is also larger
      if (delayBitwidth >= bitwidth &&
          (!widthCeil.has_value() || delayBitwidth < *widthCeil)) {
        widthCeil = delayBitwidth;
        ceilDelay = s.delay;
      }

      // largest bitwidth overall
      if (delayBitwidth >= widthMax) {
        widthMax = delayBitwidth;
        maxDelay = s.delay;
      }
    }

    // use the best bitwidth if one exists, otherwise fall back to the largest
    // delay
    if (widthCeil.has_value())
      return ceilDelay;
    return maxDelay;
  }

private:
  std::vector<SpecTimingDelay> delays;
};

/// One characterised combinational path between two ports of an op,
/// loaded from the spec-timing JSON.
/// Used for ops whose internal timing requires more expressivity
struct SpecTimingPort2Port {
  /// input to the unit
  SpecTimingPort from;

  /// output of the unit
  SpecTimingPort to;

  /// delays by bitwidth
  SpecTimingDelayList delayList;
};

/// port to register delay characterized by bitwidth
struct SpecTimingPort2Reg {
  /// input port
  SpecTimingPort port;

  SpecTimingDelayList delayList;
};

/// register to port delay characterized by bitwidth
struct SpecTimingReg2Port {
  /// output port
  SpecTimingPort port;

  /// delays by bitwidth
  SpecTimingDelayList delayList;
};

/// A full timing model for an operation
/// with full expressivity of
/// internal, input, and output delay
/// for parameterized units
struct SpecTimingModel {
  std::vector<SpecTimingPort2Port> port2port;
  std::vector<SpecTimingPort2Reg> port2reg;
  std::vector<SpecTimingReg2Port> reg2port;
};

/// Holds the timing models for a set of operations (internally identified by
/// their unique timing model key), usually parsed from a JSON file. The class
/// provides accessor methods to quickly get specific information from the
/// underlying timing models, which can also be retrieved in their entirety.
class TimingDatabase {
public:
  /// Inserts a timing model in the database with the provided key
  void insertTimingModel(StringRef timingModelKey, TimingModel &model);

  /// Returns the timing model corresponding to the timing model key,
  /// if any exists
  const TimingModel *getModel(StringRef timingModelKey) const;

  /// Returns the timing model corresponding to the operation, if any exists.
  ///
  /// An operation whose implementation was chosen before placement is looked
  /// up under a key that names that implementation: the sequential divider and
  /// multiplier (`hw.parameters` with `IMPL = "sequential"`, and `STEP`
  /// multiplier bits a cycle) are `handshake.divui.sequential` and
  /// `handshake.muli.sequential.<STEP>`, the way the floating-point units are
  /// `handshake.addf.flopoco`. A variant the model does not hold falls back to
  /// the entry for the implementation, then to the base entry.
  const TimingModel *getModel(Operation *op) const;

  /// Returns the operation's latency for a specific signal type, or failure
  /// if the timing model cannot supply it (with an op-attached warning).
  /// TODO: Currently the latency is always 0 for valid and ready signals, which
  /// may not always be true. Once we have formal timing models we will be able
  /// to return the real latency for those signal types too.
  FailureOr<double> getLatency(Operation *op, SignalType signalType,
                               double targetPeriod, unsigned pathId = 0) const;

  /// Returns the operation's initiation interval in cycles: how often it
  /// accepts a new set of operands. The model has no entry for it: the
  /// units it describes accept one every cycle, and a sequential unit's
  /// entry (keyed by its implementation) carries delays and latency only. A
  /// unit whose implementation was chosen before placement and runs one
  /// operation at a time (hw.parameters IMPL = "sequential") carries the
  /// interval on the op, next to its latency, and that is the number
  /// returned. Every other operation's interval is 1.
  double getInitiationInterval(Operation *op) const;

  LogicalResult getInternalCombinationalDelay(Operation *op,
                                              SignalType signalType,
                                              double &delay,
                                              double targetPeriod) const;

  /// Attempts to get an operation's internal delay for a specific signal type.
  /// On success, sets the last argument to the requested delay.
  LogicalResult getInternalDelay(Operation *op, SignalType signalType,
                                 double &delay) const;

  /// Attempts to get an operation's port delay for a specific signal and port
  /// type. On success, sets the last argument to the requested delay.
  LogicalResult getPortDelay(Operation *op, SignalType signalType,
                             PortType portType, double &delay) const;

  /// Attempts to get an operation's total delay (internal delay + input delay +
  /// output delay) for a specific signal type. On success, sets the last
  /// argument to the requested delay.
  LogicalResult getTotalDelay(Operation *op, SignalType signalType,
                              double &delay) const;

  /// Parses a JSON file whose path is given as argument and adds all the timing
  /// models it contains to the passed timing database.
  static LogicalResult readFromJSON(std::string &jsonPath,
                                    TimingDatabase &timingDB);

  /// Parses a JSON file whose path is given as argument and adds all the
  /// spec timing models it contains to the passed timing database.
  static LogicalResult readSpecTimingFromJSON(std::string &jsonPath,
                                              TimingDatabase &timingDB);

  /// Returns the spec timing model for the given op-name,
  /// or nullptr if none was loaded.
  const SpecTimingModel *getSpecModel(StringRef timingModelKey) const;

  /// Convenience overload returning the spec timing model corresponding to
  /// the op (looked up by op->getName().getStringRef()).
  const SpecTimingModel *getSpecModel(Operation *op) const;

private:
  /// The entry of `baseName` at the size at or above `size`, the smallest
  /// there is one for: a unit whose delays grow with a size is characterized
  /// at several, each an entry `<baseName>.size.<N>`. Past the largest size
  /// characterized, the largest entry, with a remark (once per key). Null
  /// when `size` is zero -- the unit is not sized -- or the model carries no
  /// sized entry for the name, so that the caller falls back to the plain
  /// entry.
  const TimingModel *getSizedModel(StringRef baseName, unsigned size,
                                   Operation *op) const;

  /// Maps from an operation's timing key to their timing model.
  /// Timing keys are generated based on operation name and implementation
  llvm::StringMap<TimingModel> models;

  /// The implementation keys getModel has already reported as missing, so
  /// that the remark is emitted once per key and not once per query.
  mutable llvm::StringSet<> reportedMissingImpls;

  /// Maps from an operation's timing key to their timing model.
  /// for operations which require more expressivity
  llvm::StringMap<SpecTimingModel> specModels;
};

/// Deserializes a JSON value into a TimingDatabase. See ::llvm::json::Value's
/// documentation for a longer description of this function's behavior.
bool fromJSON(const llvm::json::Value &jsonValue, TimingDatabase &timingDB,
              llvm::json::Path path);

} // namespace dynamatic

#endif // DYNAMATIC_SUPPORT_TIMINGMODELS_H
