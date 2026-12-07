// RUN: %dxc -T cs_6_11 -E main -fcgl %s -spirv | FileCheck %s

// fma(float) must be fused, which GLSL.std.450 Fma doesn't guarantee on
// Vulkan, so it uses OpFmaKHR (SPV_KHR_fma). Matrices are done row by row.
// fma(double) keeps using GLSL.std.450 Fma (see intrinsics.fma.hlsl).

// CHECK: OpCapability FMAKHR
// CHECK: OpExtension "SPV_KHR_fma"

RWStructuredBuffer<float> O : register(u0);
RWStructuredBuffer<float3> O3 : register(u1);
RWStructuredBuffer<float2x3> OM : register(u2);

[numthreads(1, 1, 1)]
void main() {
// CHECK: {{%[0-9]+}} = OpFmaKHR %float {{%[0-9]+}} {{%[0-9]+}} {{%[0-9]+}}
  O[0] = fma(O[1], O[2], O[3]);
// CHECK: {{%[0-9]+}} = OpFmaKHR %v3float {{%[0-9]+}} {{%[0-9]+}} {{%[0-9]+}}
  O3[0] = fma(O3[1], O3[2], O3[3]);
// CHECK: [[R0:%[0-9]+]] = OpFmaKHR %v3float {{%[0-9]+}} {{%[0-9]+}} {{%[0-9]+}}
// CHECK: [[R1:%[0-9]+]] = OpFmaKHR %v3float {{%[0-9]+}} {{%[0-9]+}} {{%[0-9]+}}
// CHECK: OpCompositeConstruct %mat2v3float [[R0]] [[R1]]
  OM[0] = fma(OM[1], OM[2], OM[3]);
}
