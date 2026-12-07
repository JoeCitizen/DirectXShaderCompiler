// REQUIRES: dxil-1-11
// RUN: %dxc -T cs_6_11 %s | FileCheck %s
// RUN: %dxc -T cs_6_11 -enable-16bit-types -DHALF %s | FileCheck %s -check-prefix=HALF

// PROPOSAL-FORK: GatherLevel (gather with an explicit LOD) lowers to the
// ExperimentalOps TextureGather*Level ops (0x80000080..0x80000082):
// - the LOD is the last operand and is kept even when it's a literal 0.0;
// - offsets are 0 (or undef where the resource has none);
// - the channel operand selects Red/Green/Blue/Alpha;
// - any use sets the GatherLevel feature flag; the raw form also sets
//   Advanced Texture Ops.

// CHECK: Note: shader requires additional functionality:
// CHECK: Advanced Texture Ops
// CHECK: Gather with explicit LOD

// Texture2D: all channel forms, then status, then a literal 0.0 LOD.
// CHECK: [[LOD:%[0-9]+]] = bitcast i32 %{{[0-9]+}} to float
// CHECK: call %dx.types.ResRet.f32 @dx.op.textureGatherLevel.f32(i32 -2147483520, %dx.types.Handle %{{[0-9]+}}, %dx.types.Handle %{{[0-9]+}}, float %{{[0-9]+}}, float %{{[0-9]+}}, float undef, float undef, i32 0, i32 0, i32 0, float [[LOD]])
// CHECK: call %dx.types.ResRet.f32 @dx.op.textureGatherLevel.f32(i32 -2147483520, {{.*}}, i32 0, i32 0, i32 0, float [[LOD]])
// CHECK: call %dx.types.ResRet.f32 @dx.op.textureGatherLevel.f32(i32 -2147483520, {{.*}}, i32 0, i32 0, i32 1, float [[LOD]])
// CHECK: call %dx.types.ResRet.f32 @dx.op.textureGatherLevel.f32(i32 -2147483520, {{.*}}, i32 0, i32 0, i32 2, float [[LOD]])
// CHECK: call %dx.types.ResRet.f32 @dx.op.textureGatherLevel.f32(i32 -2147483520, {{.*}}, i32 0, i32 0, i32 3, float [[LOD]])
// CHECK: [[S:%[0-9]+]] = call %dx.types.ResRet.f32 @dx.op.textureGatherLevel.f32(i32 -2147483520, {{.*}}, i32 0, i32 0, i32 0, float [[LOD]])
// CHECK: [[ST:%[0-9]+]] = extractvalue %dx.types.ResRet.f32 [[S]], 4
// CHECK: call i1 @dx.op.checkAccessFullyMapped.i32(i32 71, i32 [[ST]])
// CHECK: call %dx.types.ResRet.f32 @dx.op.textureGatherLevel.f32(i32 -2147483520, {{.*}}, i32 0, i32 0, i32 0, float 0.000000e+00)

// Texture2D comparison gathers.
// CHECK: call %dx.types.ResRet.f32 @dx.op.textureGatherCmpLevel.f32(i32 -2147483519, {{.*}}, float undef, float undef, i32 0, i32 0, i32 0, float 5.000000e-01, float [[LOD]])
// CHECK: call %dx.types.ResRet.f32 @dx.op.textureGatherCmpLevel.f32(i32 -2147483519, {{.*}}, i32 0, i32 0, i32 0, float 5.000000e-01, float [[LOD]])
// CHECK: call %dx.types.ResRet.f32 @dx.op.textureGatherCmpLevel.f32(i32 -2147483519, {{.*}}, i32 0, i32 0, i32 1, float 5.000000e-01, float [[LOD]])
// CHECK: call %dx.types.ResRet.f32 @dx.op.textureGatherCmpLevel.f32(i32 -2147483519, {{.*}}, i32 0, i32 0, i32 2, float 5.000000e-01, float [[LOD]])
// CHECK: call %dx.types.ResRet.f32 @dx.op.textureGatherCmpLevel.f32(i32 -2147483519, {{.*}}, i32 0, i32 0, i32 3, float 5.000000e-01, float [[LOD]])
// CHECK: call %dx.types.ResRet.f32 @dx.op.textureGatherCmpLevel.f32(i32 -2147483519, {{.*}}, i32 0, i32 0, i32 0, float 5.000000e-01, float [[LOD]])

// Texture2DArray: three coordinates.
// CHECK: call %dx.types.ResRet.f32 @dx.op.textureGatherLevel.f32(i32 -2147483520, {{.*}}, float %{{[0-9]+}}, float %{{[0-9]+}}, float %{{[0-9]+}}, float undef, i32 0, i32 0, i32 1, float [[LOD]])
// CHECK: call %dx.types.ResRet.f32 @dx.op.textureGatherCmpLevel.f32(i32 -2147483519, {{.*}}, float %{{[0-9]+}}, float undef, i32 0, i32 0, i32 2, float 5.000000e-01, float [[LOD]])

// TextureCube: no offsets.
// CHECK: call %dx.types.ResRet.f32 @dx.op.textureGatherLevel.f32(i32 -2147483520, {{.*}}, float %{{[0-9]+}}, float undef, i32 undef, i32 undef, i32 3, float [[LOD]])
// CHECK: call %dx.types.ResRet.f32 @dx.op.textureGatherCmpLevel.f32(i32 -2147483519, {{.*}}, float undef, i32 undef, i32 undef, i32 0, float 5.000000e-01, float [[LOD]])

// TextureCubeArray: four coordinates, no offsets.
// CHECK: call %dx.types.ResRet.f32 @dx.op.textureGatherLevel.f32(i32 -2147483520, {{.*}}, float %{{[0-9]+}}, float %{{[0-9]+}}, float %{{[0-9]+}}, float 2.000000e+00, i32 undef, i32 undef, i32 2, float [[LOD]])
// CHECK: call %dx.types.ResRet.f32 @dx.op.textureGatherCmpLevel.f32(i32 -2147483519, {{.*}}, float %{{[0-9]+}}, float 2.000000e+00, i32 undef, i32 undef, i32 0, float 5.000000e-01, float [[LOD]])

// Raw gathers on Texture2D and Texture2DArray.
// CHECK: call %dx.types.ResRet.i32 @dx.op.textureGatherRawLevel.i32(i32 -2147483518, {{.*}}, float undef, float undef, i32 0, i32 0, float [[LOD]])
// CHECK: call %dx.types.ResRet.i32 @dx.op.textureGatherRawLevel.i32(i32 -2147483518, {{.*}}, float %{{[0-9]+}}, float undef, i32 0, i32 0, float [[LOD]])
// CHECK: call %dx.types.ResRet.i64 @dx.op.textureGatherRawLevel.i64(i32 -2147483518, {{.*}}, float undef, float undef, i32 0, i32 0, float 0.000000e+00)

// HALF: call %dx.types.ResRet.f16 @dx.op.textureGatherLevel.f16(i32 -2147483520,
// HALF: call %dx.types.ResRet.f16 @dx.op.textureGatherCmpLevel.f16(i32 -2147483519,
// HALF: call %dx.types.ResRet.i16 @dx.op.textureGatherRawLevel.i16(i32 -2147483518,

#ifdef HALF
Texture2D<half4> H2 : register(t10);
Texture2D<uint16_t> R16 : register(t11);
SamplerState S : register(s0);
SamplerComparisonState SC : register(s1);
RWStructuredBuffer<half4> OutH : register(u0);
RWStructuredBuffer<uint16_t4> OutR : register(u1);
cbuffer CB { float Lod; }

[numthreads(8, 1, 1)]
void main(uint3 tid : SV_DispatchThreadID) {
  float2 uv = tid.xy / 8.0;
  OutH[tid.x] = H2.GatherLevel(S, uv, Lod);
  OutH[tid.x + 1] = H2.GatherCmpLevel(SC, uv, 0.5, Lod);
  OutR[tid.x] = R16.GatherRawLevel(S, uv, Lod);
}
#else
Texture2D<float4> T2 : register(t0);
Texture2DArray<float4> T2A : register(t1);
TextureCube<float4> TC : register(t2);
TextureCubeArray<float4> TCA : register(t3);
Texture2D<uint> R32 : register(t4);
Texture2DArray<uint> R32A : register(t5);
Texture2D<uint64_t> R64 : register(t6);
SamplerState S : register(s0);
SamplerComparisonState SC : register(s1);
RWStructuredBuffer<float4> Out : register(u0);
RWStructuredBuffer<uint4> OutU : register(u1);
RWStructuredBuffer<uint64_t4> OutU64 : register(u2);

[numthreads(8, 1, 1)]
void main(uint3 tid : SV_DispatchThreadID) {
  float2 uv = tid.xy / 8.0;
  float3 uvw = float3(uv, tid.z);
  float4 dir = float4(uvw, 2.0);
  float Lod = asfloat(tid.z | 0x3f000000);
  uint status;
  uint i = tid.x * 32;

  Out[i++] = T2.GatherLevel(S, uv, Lod);
  Out[i++] = T2.GatherLevelRed(S, uv, Lod);
  Out[i++] = T2.GatherLevelGreen(S, uv, Lod);
  Out[i++] = T2.GatherLevelBlue(S, uv, Lod);
  Out[i++] = T2.GatherLevelAlpha(S, uv, Lod);
  Out[i++] = T2.GatherLevel(S, uv, Lod, status) + CheckAccessFullyMapped(status);
  Out[i++] = T2.GatherLevel(S, uv, 0.0);

  Out[i++] = T2.GatherCmpLevel(SC, uv, 0.5, Lod);
  Out[i++] = T2.GatherCmpLevelRed(SC, uv, 0.5, Lod);
  Out[i++] = T2.GatherCmpLevelGreen(SC, uv, 0.5, Lod);
  Out[i++] = T2.GatherCmpLevelBlue(SC, uv, 0.5, Lod);
  Out[i++] = T2.GatherCmpLevelAlpha(SC, uv, 0.5, Lod);
  Out[i++] = T2.GatherCmpLevel(SC, uv, 0.5, Lod, status) + status;

  Out[i++] = T2A.GatherLevelGreen(S, uvw, Lod);
  Out[i++] = T2A.GatherCmpLevelBlue(SC, uvw, 0.5, Lod);

  Out[i++] = TC.GatherLevelAlpha(S, uvw, Lod);
  Out[i++] = TC.GatherCmpLevel(SC, uvw, 0.5, Lod);

  Out[i++] = TCA.GatherLevelBlue(S, dir, Lod);
  Out[i++] = TCA.GatherCmpLevelRed(SC, dir, 0.5, Lod);

  OutU[tid.x] = R32.GatherRawLevel(S, uv, Lod);
  OutU[tid.x + 1] = R32A.GatherRawLevel(S, uvw, Lod, status) + status;
  OutU64[tid.x] = R64.GatherRawLevel(S, uv, 0.0);
}
#endif
