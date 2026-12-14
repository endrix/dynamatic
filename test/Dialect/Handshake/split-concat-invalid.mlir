// RUN: dynamatic-opt %s --split-input-file --verify-diagnostics

// What the verifiers of handshake.split and handshake.concat refuse.

handshake.func @splitOutside(%x: !handshake.channel<i8>, ...) -> !handshake.channel<i4>
    attributes {argNames = ["x"], resNames = ["a"]} {
  // expected-error @below {{'handshake.split' op output 0 is bits [5, 9) of a token of 8 bits: a window lies inside the token}}
  %a = split %x {offsets = array<i64: 5>} : <i8> to <i4>
  end %a : <i4>
}

// -----

handshake.func @splitNegative(%x: !handshake.channel<i8>, ...) -> !handshake.channel<i4>
    attributes {argNames = ["x"], resNames = ["a"]} {
  // expected-error @below {{'handshake.split' op output 0 is bits [-1, 3) of a token of 8 bits: a window lies inside the token}}
  %a = split %x {offsets = array<i64: -1>} : <i8> to <i4>
  end %a : <i4>
}

// -----

handshake.func @splitOffsets(%x: !handshake.channel<i8>, ...) -> (!handshake.channel<i4>, !handshake.channel<i4>)
    attributes {argNames = ["x"], resNames = ["a", "b"]} {
  // expected-error @below {{'handshake.split' op has 2 outputs but 1 offsets: one an output}}
  %a, %b = split %x {offsets = array<i64: 0>} : <i8> to <i4>, <i4>
  end %a, %b : <i4>, <i4>
}


// -----

handshake.func @splitFloat(%x: !handshake.channel<f32>, ...) -> !handshake.channel<i4>
    attributes {argNames = ["x"], resNames = ["a"]} {
  // expected-error @below {{'handshake.split' op splits an integer channel with no extra signal, not '!handshake.channel<f32>'}}
  %a = split %x {offsets = array<i64: 0>} : <f32> to <i4>
  end %a : <i4>
}

// -----

handshake.func @splitExtra(%x: !handshake.channel<i8, [spec: i1]>, ...) -> !handshake.channel<i4>
    attributes {argNames = ["x"], resNames = ["a"]} {
  // expected-error @below {{'handshake.split' op splits an integer channel with no extra signal, not '!handshake.channel<i8, [spec: i1]>'}}
  %a = split %x {offsets = array<i64: 0>} : <i8, [spec: i1]> to <i4>
  end %a : <i4>
}

// -----

handshake.func @concatWidth(%a: !handshake.channel<i4>, %b: !handshake.channel<i4>, ...) -> !handshake.channel<i9>
    attributes {argNames = ["a", "b"], resNames = ["c"]} {
  // expected-error @below {{'handshake.concat' op puts 8 bits side by side into a token of 9: the token is as wide as its inputs together}}
  %c = concat %a, %b : <i4>, <i4> to <i9>
  end %c : <i9>
}

// -----

handshake.func @concatFloat(%a: !handshake.channel<i4>, %b: !handshake.channel<f32>, ...) -> !handshake.channel<i36>
    attributes {argNames = ["a", "b"], resNames = ["c"]} {
  // expected-error @below {{'handshake.concat' op input 1 is '!handshake.channel<f32>': an input is an integer channel with no extra signal}}
  %c = concat %a, %b : <i4>, <f32> to <i36>
  end %c : <i36>
}
