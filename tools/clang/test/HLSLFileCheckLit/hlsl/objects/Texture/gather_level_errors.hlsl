// REQUIRES: dxil-1-11
// RUN: not %dxc -T cs_6_10 %s 2>&1 | FileCheck %s -check-prefix=SM610
// RUN: not %dxc -T cs_6_11 -DBAD %s 2>&1 | FileCheck %s -check-prefix=BAD

// PROPOSAL-FORK: GatherLevel methods are only available at the preview shader
// model (6.11), have no offset overloads, need a comparison sampler for the
// Cmp forms, and the raw form only exists on Texture2D/Texture2DArray of
// single-component unsigned integers.

// SM610: error: intrinsic Texture2D<vector<float, 4> >::GatherLevel potentially used by ''main'' requires shader model 6.11 or greater
// SM610: error: intrinsic Texture2DArray<vector<float, 4> >::GatherLevelRed potentially used by ''main'' requires shader model 6.11 or greater
// SM610: error: intrinsic TextureCube<vector<float, 4> >::GatherCmpLevelAlpha potentially used by ''main'' requires shader model 6.11 or greater
// SM610: error: intrinsic Texture2D<unsigned int>::GatherRawLevel potentially used by ''main'' requires shader model 6.11 or greater

Texture2D<float4> T2 : register(t0);
Texture2DArray<float4> T2A : register(t1);
TextureCube<float4> TC : register(t2);
Texture2D<uint> R32 : register(t3);
SamplerState S : register(s0);
SamplerComparisonState SC : register(s1);
RWStructuredBuffer<float4> Out : register(u0);
RWStructuredBuffer<uint4> OutU : register(u1);

[numthreads(8, 1, 1)]
void main(uint3 tid : SV_DispatchThreadID) {
  float2 uv = tid.xy / 8.0;
#ifndef BAD
  Out[tid.x] = T2.GatherLevel(S, uv, 1.0);
  Out[tid.x + 1] = T2A.GatherLevelRed(S, float3(uv, 0), 1.0);
  Out[tid.x + 2] = TC.GatherCmpLevelAlpha(SC, float3(uv, 1), 0.5, 1.0);
  OutU[tid.x] = R32.GatherRawLevel(S, uv, 1.0);
#else
  // BAD-DAG: error: cannot GatherRawLevel from resource containing float4
  OutU[tid.x] = T2.GatherRawLevel(S, uv, 1.0);
  // BAD-DAG: error: no matching member function for call to 'GatherLevel'
  Out[tid.x] = T2.GatherLevel(S, uv, 1.0, int2(1, 1));
  // BAD-DAG: error: no matching member function for call to 'GatherCmpLevel'
  Out[tid.x + 1] = T2.GatherCmpLevel(S, uv, 0.5, 1.0);
  // BAD-DAG: error: no member named 'GatherRawLevel' in 'TextureCube<vector<float, 4> >'
  Out[tid.x + 2] = TC.GatherRawLevel(S, float3(uv, 1), 1.0);
#endif
}
