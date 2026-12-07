// REQUIRES: dxil-1-11
// RUN: %dxc -T cs_6_11 %s | FileCheck %s
// RUN: %dxc -T cs_6_11 -DFLOAT_ONLY %s | FileCheck %s -check-prefix=FLOAT

// Single-precision fma (hlsl-specs#31): fma(float) lowers to DXIL Fma (op 47)
// with an f32 overload. It is fused (one rounding) and never split, including
// under precise. fma(double) and literal-only calls are unchanged.

// fma(float) doesn't need doubles.
// FLOAT-NOT: Double-precision
// FLOAT: call float @dx.op.tertiary.f32(i32 47,

// TwoProduct of a = b = 1 + 2^-12: hi = 1 + 2^-11, and the fused error term
// is exactly 2^-24 (it would be 0 if the multiply were rounded first).
// CHECK: call void @dx.op.rawBufferStore.f32(i32 140, %dx.types.Handle %{{[0-9]+}}, i32 0, i32 0, float 0x3E70000000000000,

// The runtime TwoProduct stays one fused operation; the precise product keeps no fast-math flags.
// CHECK: [[P:%[0-9]+]] = fmul float [[A:%[0-9]+]], [[B:%[0-9]+]]{{$}}
// CHECK: [[NP:%[0-9]+]] = fsub fast float -0.000000e+00, [[P]]
// CHECK: call float @dx.op.tertiary.f32(i32 47, float [[A]], float [[B]], float [[NP]])

// Vectors and matrices use the native-vector overload at this shader model.
// CHECK: call <4 x float> @dx.op.tertiary.v4f32(i32 47, <4 x float>
// CHECK: call <4 x float> @dx.op.tertiary.v4f32(i32 47, <4 x float>

// fma(double) is unchanged.
// CHECK: call double @dx.op.tertiary.f64(i32 47, double

RWStructuredBuffer<float> O : register(u0);
RWStructuredBuffer<float4> O4 : register(u1);
RWStructuredBuffer<float2x2> OM : register(u2);
RWStructuredBuffer<double> OD : register(u3);

[numthreads(1, 1, 1)]
void main() {
  static const float a = 1.000244140625;
  static const float hi = a * a;
  O[0] = fma(a, a, -hi);

  float x = O[1];
  float y = O[2];
  precise float p = x * y;
  O[3] = fma(x, y, -p);

  O4[0] = fma(O4[1], O4[2], O4[3]);
  OM[0] = fma(OM[1], OM[2], OM[3]);

#ifndef FLOAT_ONLY
  OD[0] = fma(OD[1], OD[2], OD[3]);
#endif
}
