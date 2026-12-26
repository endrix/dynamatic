// RUN: dynamatic-opt %s --verify-diagnostics

// expected-error @+1 {{expected no argument after '...'}}
handshake.func @argumentAfterEllipsis(%a: <i32>, ..., %start: <>) -> (end: <>) {
  end %start : <>
}
