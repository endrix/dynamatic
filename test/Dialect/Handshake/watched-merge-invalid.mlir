// RUN: dynamatic-opt %s --split-input-file --verify-diagnostics

// The watched merge's refusals, one function each.

// An input at least.
handshake.func @noInput(...) -> !handshake.channel<i8>
    attributes {argNames = [], resNames = ["o"]} {
  // expected-error @below {{expects at least one input}}
  %o = watched_merge : <i8>
  end %o : <i8>
}

// -----

// The inputs are of the output's type: the custom form gives them the one
// type it states.
// expected-note @below {{prior use here}}
handshake.func @otherWidth(%a: !handshake.channel<i8>, %b: !handshake.channel<i4>, ...)
    -> (!handshake.channel<i8>, !handshake.control<>, !handshake.control<>)
    attributes {argNames = ["a", "b"], resNames = ["o", "la", "lb"]} {
  // expected-error @below {{use of value '%b' expects different type than prior uses: '!handshake.channel<i8>' vs '!handshake.channel<i4>'}}
  %o, %l:2 = watched_merge %a, %b : <i8>
  end %o, %l#0, %l#1 : <i8>, <>, <>
}

// -----

// The same in the generic form, where the types are stated one by one.
handshake.func @genericWidth(%a: !handshake.channel<i8>, %b: !handshake.channel<i4>, ...)
    -> (!handshake.channel<i8>, !handshake.control<>, !handshake.control<>)
    attributes {argNames = ["a", "b"], resNames = ["o", "la", "lb"]} {
  // expected-error @below {{input 1 is '!handshake.channel<i4>', but the output is '!handshake.channel<i8>': the inputs are of the output's type}}
  %o, %l:2 = "handshake.watched_merge"(%a, %b)
      : (!handshake.channel<i8>, !handshake.channel<i4>)
      -> (!handshake.channel<i8>, !handshake.control<>, !handshake.control<>)
  end %o, %l#0, %l#1 : <i8>, <>, <>
}

// -----

// A control an input: no more, no fewer.
handshake.func @oneLeft(%a: !handshake.channel<i8>, %b: !handshake.channel<i8>, ...)
    -> (!handshake.channel<i8>, !handshake.control<>)
    attributes {argNames = ["a", "b"], resNames = ["o", "la"]} {
  // expected-error @below {{has 2 inputs but 1 `left` controls: one an input}}
  %o, %l = "handshake.watched_merge"(%a, %b)
      : (!handshake.channel<i8>, !handshake.channel<i8>)
      -> (!handshake.channel<i8>, !handshake.control<>)
  end %o, %l : <i8>, <>
}

// -----

// No extra signal on the tokens.
handshake.func @extraSignal(%a: !handshake.channel<i8, [spec: i1]>, %b: !handshake.channel<i8, [spec: i1]>, ...)
    -> (!handshake.channel<i8, [spec: i1]>, !handshake.control<>, !handshake.control<>)
    attributes {argNames = ["a", "b"], resNames = ["o", "la", "lb"]} {
  // expected-error @below {{carries no extra signal, but its output is '!handshake.channel<i8, [spec: i1]>'}}
  %o, %l:2 = watched_merge %a, %b : <i8, [spec: i1]>
  end %o, %l#0, %l#1 : <i8, [spec: i1]>, <>, <>
}

// -----

// Nor on a `left`.
handshake.func @extraLeft(%a: !handshake.channel<i8>, ...)
    -> (!handshake.channel<i8>, !handshake.control<[spec: i1]>)
    attributes {argNames = ["a"], resNames = ["o", "la"]} {
  // expected-error @below {{carries no extra signal, but a `left` is '!handshake.control<[spec: i1]>'}}
  %o, %l = "handshake.watched_merge"(%a)
      : (!handshake.channel<i8>) -> (!handshake.channel<i8>, !handshake.control<[spec: i1]>)
  end %o, %l : <i8>, <[spec: i1]>
}
