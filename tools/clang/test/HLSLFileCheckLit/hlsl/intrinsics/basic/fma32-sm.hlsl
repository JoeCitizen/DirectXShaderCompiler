// REQUIRES: dxil-1-11
// RUN: not %dxc -T cs_6_10 %s 2>&1 | FileCheck %s
// RUN: %dxc -T cs_6_10 -DDOUBLE_ONLY %s | FileCheck %s -check-prefix=DBL

// fma(float) needs the preview shader model; fma(double) and calls whose
// arguments are all literals still resolve to the double overload.

// CHECK: error: intrinsic fma potentially used by ''main'' requires shader model 6.11 or greater
// CHECK: error: intrinsic fma potentially used by ''main'' requires shader model 6.11 or greater

// DBL-DAG: call double @dx.op.tertiary.f64(i32 47, double
// DBL-DAG: call void @dx.op.rawBufferStore.f64(i32 140, %dx.types.Handle %{{[0-9]+}}, i32 1, i32 0, double 5.000000e+00,

RWStructuredBuffer<float> O : register(u0);
RWStructuredBuffer<double> OD : register(u1);

[numthreads(1, 1, 1)]
void main() {
#ifndef DOUBLE_ONLY
  O[0] = fma(O[1], O[2], O[3]);
  O[1] = fma(O[1], 2.0, O[3]);
#endif
  OD[0] = fma(OD[1], OD[2], OD[3]);
  OD[1] = fma(1.0, 2.0, 3.0);
}
