// RUN: dynamatic-opt %s --split-input-file --verify-diagnostics

// One rate per reader: a take request without one has no tokens to wait for.
handshake.func @rateCount(%in: !handshake.channel<i8>, %t0: !handshake.control<>,
                          %t1: !handshake.control<>, ...)
    -> (!handshake.channel<i8>, !handshake.control<>)
    attributes {argNames = ["in", "t0", "t1"], resNames = ["o", "k"]} {
  // expected-error @below {{has 2 take requests but 1 rates: one rate per reader}}
  %o, %k = view_queue %in take(%t0, %t1) {numSlots = 2 : i64, rates = array<i64: 1>} : <i8>
  end %o, %k : <i8>, <>
}

// -----

// A take the queue could never hold would wait forever.
handshake.func @rateAboveSlots(%in: !handshake.channel<i8>, %t: !handshake.control<>, ...)
    -> (!handshake.channel<i24>, !handshake.control<>)
    attributes {argNames = ["in", "t"], resNames = ["o", "k"]} {
  // expected-error @below {{reader 0 takes 3 tokens, but a take is of 1 to numSlots (2) tokens}}
  %o, %k = view_queue %in take(%t) {numSlots = 2 : i64, rates = array<i64: 3>} : <i8>
  end %o, %k : <i24>, <>
}

// -----

// A rate of no tokens has no type; the parser refuses it before the types
// are made.
handshake.func @rateZero(%in: !handshake.channel<i8>, %t: !handshake.control<>, ...)
    -> (!handshake.channel<i8>, !handshake.control<>)
    attributes {argNames = ["in", "t"], resNames = ["o", "k"]} {
  // expected-error @below {{a reader's rate of 0 tokens of 8 bits}}
  %o, %k = view_queue %in take(%t) {numSlots = 2 : i64, rates = array<i64: 0>} : <i8>
  end %o, %k : <i8>, <>
}

// -----

handshake.func @serialNotAReader(%in: !handshake.channel<i8>, %t: !handshake.control<>, ...)
    -> (!handshake.channel<i8>, !handshake.control<>)
    attributes {argNames = ["in", "t"], resNames = ["o", "k"]} {
  // expected-error @below {{'serial' lists readers, in increasing order}}
  %o, %k = view_queue %in take(%t) {numSlots = 2 : i64, rates = array<i64: 1>,
                                    serial = array<i64: 1>} : <i8>
  end %o, %k : <i8>, <>
}

// -----

// Waiting for the whole rate is what a serial take does before its first
// token; a take of all its tokens at once waits for them anyway.
handshake.func @wholeNotSerial(%in: !handshake.channel<i8>, %t: !handshake.control<>, ...)
    -> (!handshake.channel<i16>, !handshake.control<>)
    attributes {argNames = ["in", "t"], resNames = ["o", "k"]} {
  // expected-error @below {{reader 0 waits for its whole rate, which only a serial take does: it is not in 'serial'}}
  %o, %k = view_queue %in take(%t) {numSlots = 2 : i64, rates = array<i64: 2>,
                                    waitWhole = array<i64: 0>} : <i8>
  end %o, %k : <i16>, <>
}

// -----

// The view counts the tokens no take has been promised. An ask is not a
// reader: beside no take it leaves the queue with no reader.
handshake.func @askNoReader(%x: !handshake.channel<i8>, %a: !handshake.control<>, ...)
    -> !handshake.channel<i2>
    attributes {argNames = ["x", "a"], resNames = ["v"]} {
  // expected-error @below {{has no reader that takes: its writer is plain, and a plain FIFO is a handshake.queue}}
  %v = view_queue %x ask(%a) {numSlots = 2 : i64} : <i8>
  end %v : <i2>
}

// -----

handshake.func @peekPastSlots(%in: !handshake.channel<i8>, %t: !handshake.control<>,
                              %a: !handshake.control<>, ...)
    -> (!handshake.channel<i8>, !handshake.control<>, !handshake.channel<i26>)
    attributes {argNames = ["in", "t", "a"], resNames = ["o", "k", "v"]} {
  // expected-error @below {{peeks at 3 tokens, more than its 2 slots}}
  %o, %k, %v = view_queue %in take(%t) ask(%a)
      {numSlots = 2 : i64, rates = array<i64: 1>, peek = 3 : i64} : <i8>
  end %o, %k, %v : <i8>, <>, <i26>
}

// -----

handshake.func @peekNoAsk(%in: !handshake.channel<i8>, %t: !handshake.control<>, ...)
    -> (!handshake.channel<i8>, !handshake.control<>)
    attributes {argNames = ["in", "t"], resNames = ["o", "k"]} {
  // expected-error @below {{peeks at tokens only in the answer to an ask}}
  %o, %k = view_queue %in take(%t) {numSlots = 2 : i64, rates = array<i64: 1>,
                                    peek = 1 : i64} : <i8>
  end %o, %k : <i8>, <>
}

// -----

// No reader that takes: the writer is plain, so the queue is a plain FIFO,
// which handshake.queue is.
handshake.func @noReader(%x: !handshake.channel<i8>, %start: !handshake.control<>, ...)
    -> !handshake.control<>
    attributes {argNames = ["x", "start"], resNames = ["end"]} {
  // expected-error @below {{has no reader that takes: its writer is plain, and a plain FIFO is a handshake.queue}}
  view_queue %x {numSlots = 2 : i64} : <i8>
  end %start : <>
}

// -----

// The writer has no round: a firing's pushes wait at `ins` under its
// handshake, and nothing reserves the room.
handshake.func @reservation(%x: !handshake.channel<i8>, %t: !handshake.control<>,
                            %r: !handshake.control<>, ...)
    -> (!handshake.channel<i8>, !handshake.control<>)
    attributes {argNames = ["x", "t", "r"], resNames = ["o", "k"]} {
  // expected-error @below {{expected ':'}}
  %o, %k = view_queue %x take(%t) reserve(%r) {numSlots = 2 : i64, rates = array<i64: 1>} : <i8>
  end %o, %k : <i8>, <>
}

// -----

handshake.func @extraSignal(%x: !handshake.channel<i8, [spec: i1]>, %t: !handshake.control<>, ...)
    -> (!handshake.channel<i8, [spec: i1]>, !handshake.control<>)
    attributes {argNames = ["x", "t"], resNames = ["o", "k"]} {
  // expected-error @below {{carries no extra signal, but its pushes are '!handshake.channel<i8, [spec: i1]>'}}
  %o, %k = view_queue %x take(%t) {numSlots = 2 : i64, rates = array<i64: 1>} : <i8, [spec: i1]>
  end %o, %k : <i8, [spec: i1]>, <>
}

// -----

// The generic form states the types; they must be the attributes' (here the
// reader takes two tokens at once, 16 bits, not 8).
handshake.func @genericTypes(%in: !handshake.channel<i8>, %t: !handshake.control<>, ...)
    -> (!handshake.channel<i8>, !handshake.control<>)
    attributes {argNames = ["in", "t"], resNames = ["o", "k"]} {
  // expected-error @below {{results must be '!handshake.channel<i16>', '!handshake.control<>' for its attributes and pushes of type '!handshake.channel<i8>'}}
  %q:2 = "handshake.view_queue"(%in, %t) <{numSlots = 2 : i64,
      rates = array<i64: 2>,
      operandSegmentSizes = array<i32: 1, 1, 0>,
      resultSegmentSizes = array<i32: 1, 1, 0>}>
      : (!handshake.channel<i8>, !handshake.control<>)
      -> (!handshake.channel<i8>, !handshake.control<>)
  end %q#0, %q#1 : <i8>, <>
}

// -----

// No slot is a view (numSlots = 0); fewer is nothing.
handshake.func @negativeSlots(%in: !handshake.channel<i8>, %t: !handshake.control<>, ...)
    -> (!handshake.channel<i8>, !handshake.control<>)
    attributes {argNames = ["in", "t"], resNames = ["o", "k"]} {
  // expected-error @below {{expects 'numSlots', an integer of 0 or more}}
  %o, %k = view_queue %in take(%t) {numSlots = -1 : i64, rates = array<i64: 1>} : <i8>
  end %o, %k : <i8>, <>
}

// -----

// With no slot the token stays on `ins` until a take passes it on: one token
// a take.
handshake.func @noSlotRate(%in: !handshake.channel<i8>, %t: !handshake.control<>, ...)
    -> (!handshake.channel<i16>, !handshake.control<>)
    attributes {argNames = ["in", "t"], resNames = ["o", "k"]} {
  // expected-error @below {{reader 0 takes 2 tokens, but a view with no slot passes one token a take}}
  %o, %k = view_queue %in take(%t) {numSlots = 0 : i64, rates = array<i64: 2>} : <i8>
  end %o, %k : <i16>, <>
}

// -----

handshake.func @noSlotSerial(%in: !handshake.channel<i8>, %t0: !handshake.control<>,
                             %t1: !handshake.control<>, ...)
    -> (!handshake.channel<i8>, !handshake.channel<i8>, !handshake.control<>,
        !handshake.control<>)
    attributes {argNames = ["in", "t0", "t1"], resNames = ["o0", "o1", "k0", "k1"]} {
  // expected-error @below {{reader 1 takes serially, but a view with no slot passes one token a take}}
  %o:2, %k:2 = view_queue %in take(%t0, %t1) {numSlots = 0 : i64,
      rates = array<i64: 1, 1>, serial = array<i64: 1>} : <i8>
  end %o#0, %o#1, %k#0, %k#1 : <i8>, <i8>, <>, <>
}

// -----

handshake.func @noSlotWhole(%in: !handshake.channel<i8>, %t: !handshake.control<>, ...)
    -> (!handshake.channel<i8>, !handshake.control<>)
    attributes {argNames = ["in", "t"], resNames = ["o", "k"]} {
  // expected-error @below {{reader 0 waits for its whole rate, but a view with no slot passes one token a take}}
  %o, %k = view_queue %in take(%t) {numSlots = 0 : i64, rates = array<i64: 1>,
      serial = array<i64: 0>, waitWhole = array<i64: 0>} : <i8>
  end %o, %k : <i8>, <>
}

// -----

// With no slot the view shows at most the token on `ins`.
handshake.func @noSlotPeek(%in: !handshake.channel<i8>, %t: !handshake.control<>,
                           %a: !handshake.control<>, ...)
    -> (!handshake.channel<i8>, !handshake.control<>, !handshake.channel<i17>)
    attributes {argNames = ["in", "t", "a"], resNames = ["o", "k", "v"]} {
  // expected-error @below {{peeks at 2 tokens, but a view with no slot shows at most the token on 'ins'}}
  %o, %k, %v = view_queue %in take(%t) ask(%a)
      {numSlots = 0 : i64, rates = array<i64: 1>, peek = 2 : i64} : <i8>
  end %o, %k, %v : <i8>, <>, <i17>
}

// -----

handshake.func @twoAsks(%in: !handshake.channel<i8>, %t: !handshake.control<>,
                        %a: !handshake.control<>, %b: !handshake.control<>, ...)
    -> (!handshake.channel<i8>, !handshake.control<>, !handshake.channel<i2>)
    attributes {argNames = ["in", "t", "a", "b"], resNames = ["o", "k", "v"]} {
  // expected-error @below {{'ask' takes one operand}}
  %o, %k, %v = view_queue %in take(%t) ask(%a, %b) {numSlots = 2 : i64, rates = array<i64: 1>} : <i8>
  end %o, %k, %v : <i8>, <>, <i2>
}

// -----

handshake.func @controlPushes(%x: !handshake.control<>, %t: !handshake.control<>, ...)
    -> (!handshake.control<>, !handshake.control<>)
    attributes {argNames = ["x", "t"], resNames = ["o", "k"]} {
  // expected-error @below {{the pushes are a channel, not '!handshake.control<>'}}
  %o, %k = view_queue %x take(%t) {numSlots = 2 : i64, rates = array<i64: 1>} : <>
  end %o, %k : <>, <>
}
