// RUN: dynamatic-opt %s --lower-handshake-to-hw | FileCheck %s

// The value is a string with as many bits as the constant, of any bitwidth

// 4096
// CHECK-DAG: hw.parameters = {DATA_WIDTH = 65 : ui32, VALUE = "00000000000000000000000000000000000000000000000000001000000000000"}
// -1
// CHECK-DAG: hw.parameters = {DATA_WIDTH = 65 : ui32, VALUE = "11111111111111111111111111111111111111111111111111111111111111111"}
// 42
// CHECK-DAG: hw.parameters = {DATA_WIDTH = 8 : ui32, VALUE = "00101010"}
// -42
// CHECK-DAG: hw.parameters = {DATA_WIDTH = 8 : ui32, VALUE = "11010110"}
// 1.5
// CHECK-DAG: hw.parameters = {DATA_WIDTH = 32 : ui32, VALUE = "00111111110000000000000000000000"}
handshake.func @constants(%start: <>) -> (<i65>, <i65>, <i8>, <i8>, <f32>, <>) {
  %f:6 = fork [6] %start : <>
  %0 = constant %f#0 {value = 4096 : i65} : <>, <i65>
  %1 = constant %f#1 {value = -1 : i65} : <>, <i65>
  %2 = constant %f#2 {value = 42 : i8} : <>, <i8>
  %3 = constant %f#3 {value = -42 : i8} : <>, <i8>
  %4 = constant %f#4 {value = 1.5 : f32} : <>, <f32>
  end %0, %1, %2, %3, %4, %f#5 : <i65>, <i65>, <i8>, <i8>, <f32>, <>
}
