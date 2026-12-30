// RUN: dynamatic-opt --handshake-optimize-bitwidths --remove-operation-names %s | FileCheck %s

// A value goes round a loop through 32 if-else diamonds that forward it
// unchanged. Backtracking along every path takes 2^32 walks.

// CHECK-LABEL:   handshake.func @cycleThroughDiamonds(
// CHECK:           mux %{{.*}} {{\[}}%{{.*}}, %{{.*}}] : <i1>, [<i8>, <i8>] to <i8>
// CHECK-COUNT-32:  merge %{{.*}}, %{{.*}} : <i8>
// CHECK:           %[[EXT:.*]] = extsi %{{.*}} : <i8> to <i32>
// CHECK-NEXT:      end %[[EXT]] : <i32>
handshake.func @cycleThroughDiamonds(%arg0: !handshake.channel<i8>, %index: !handshake.channel<i1>, %cond: !handshake.channel<i1>, %start: !handshake.control<>) -> !handshake.channel<i32> {
  %ext = extsi %arg0 : <i8> to <i32>
  %head = mux %index [%ext, %back] : <i1>, [<i32>, <i32>] to <i32>
  %t0, %f0 = cond_br %cond, %head : <i1>, <i32>
  %m0 = merge %t0, %f0 : <i32>
  %t1, %f1 = cond_br %cond, %m0 : <i1>, <i32>
  %m1 = merge %t1, %f1 : <i32>
  %t2, %f2 = cond_br %cond, %m1 : <i1>, <i32>
  %m2 = merge %t2, %f2 : <i32>
  %t3, %f3 = cond_br %cond, %m2 : <i1>, <i32>
  %m3 = merge %t3, %f3 : <i32>
  %t4, %f4 = cond_br %cond, %m3 : <i1>, <i32>
  %m4 = merge %t4, %f4 : <i32>
  %t5, %f5 = cond_br %cond, %m4 : <i1>, <i32>
  %m5 = merge %t5, %f5 : <i32>
  %t6, %f6 = cond_br %cond, %m5 : <i1>, <i32>
  %m6 = merge %t6, %f6 : <i32>
  %t7, %f7 = cond_br %cond, %m6 : <i1>, <i32>
  %m7 = merge %t7, %f7 : <i32>
  %t8, %f8 = cond_br %cond, %m7 : <i1>, <i32>
  %m8 = merge %t8, %f8 : <i32>
  %t9, %f9 = cond_br %cond, %m8 : <i1>, <i32>
  %m9 = merge %t9, %f9 : <i32>
  %t10, %f10 = cond_br %cond, %m9 : <i1>, <i32>
  %m10 = merge %t10, %f10 : <i32>
  %t11, %f11 = cond_br %cond, %m10 : <i1>, <i32>
  %m11 = merge %t11, %f11 : <i32>
  %t12, %f12 = cond_br %cond, %m11 : <i1>, <i32>
  %m12 = merge %t12, %f12 : <i32>
  %t13, %f13 = cond_br %cond, %m12 : <i1>, <i32>
  %m13 = merge %t13, %f13 : <i32>
  %t14, %f14 = cond_br %cond, %m13 : <i1>, <i32>
  %m14 = merge %t14, %f14 : <i32>
  %t15, %f15 = cond_br %cond, %m14 : <i1>, <i32>
  %m15 = merge %t15, %f15 : <i32>
  %t16, %f16 = cond_br %cond, %m15 : <i1>, <i32>
  %m16 = merge %t16, %f16 : <i32>
  %t17, %f17 = cond_br %cond, %m16 : <i1>, <i32>
  %m17 = merge %t17, %f17 : <i32>
  %t18, %f18 = cond_br %cond, %m17 : <i1>, <i32>
  %m18 = merge %t18, %f18 : <i32>
  %t19, %f19 = cond_br %cond, %m18 : <i1>, <i32>
  %m19 = merge %t19, %f19 : <i32>
  %t20, %f20 = cond_br %cond, %m19 : <i1>, <i32>
  %m20 = merge %t20, %f20 : <i32>
  %t21, %f21 = cond_br %cond, %m20 : <i1>, <i32>
  %m21 = merge %t21, %f21 : <i32>
  %t22, %f22 = cond_br %cond, %m21 : <i1>, <i32>
  %m22 = merge %t22, %f22 : <i32>
  %t23, %f23 = cond_br %cond, %m22 : <i1>, <i32>
  %m23 = merge %t23, %f23 : <i32>
  %t24, %f24 = cond_br %cond, %m23 : <i1>, <i32>
  %m24 = merge %t24, %f24 : <i32>
  %t25, %f25 = cond_br %cond, %m24 : <i1>, <i32>
  %m25 = merge %t25, %f25 : <i32>
  %t26, %f26 = cond_br %cond, %m25 : <i1>, <i32>
  %m26 = merge %t26, %f26 : <i32>
  %t27, %f27 = cond_br %cond, %m26 : <i1>, <i32>
  %m27 = merge %t27, %f27 : <i32>
  %t28, %f28 = cond_br %cond, %m27 : <i1>, <i32>
  %m28 = merge %t28, %f28 : <i32>
  %t29, %f29 = cond_br %cond, %m28 : <i1>, <i32>
  %m29 = merge %t29, %f29 : <i32>
  %t30, %f30 = cond_br %cond, %m29 : <i1>, <i32>
  %m30 = merge %t30, %f30 : <i32>
  %t31, %f31 = cond_br %cond, %m30 : <i1>, <i32>
  %m31 = merge %t31, %f31 : <i32>
  %back, %exit = cond_br %cond, %m31 : <i1>, <i32>
  end %exit : <i32>
}
