; REQUIRES: dxil-1-11
; RUN: not %dxv %s 2>&1 | FileCheck %s

; PROPOSAL-FORK: validation rules for the explicit-LOD gathers
; (TextureGatherLevel/CmpLevel/RawLevel): offsets are reserved (undef or 0),
; the channel must be an immediate in [0, 3], and the raw form only takes
; Texture2D/Texture2DArray.

; CHECK: Function: main: error: gather with an explicit LOD requires offsets that are undef or 0.
; CHECK-NEXT: note: at '%12 = call %dx.types.ResRet.f32 @dx.op.textureGatherLevel.f32(i32 -2147483520,
; CHECK-NEXT: Function: main: error: gather with an explicit LOD requires an immediate channel in the range 0 to 3.
; CHECK-NEXT: note: at '%12 = call %dx.types.ResRet.f32 @dx.op.textureGatherLevel.f32(i32 -2147483520,
; CHECK-NEXT: Function: main: error: gather with an explicit LOD requires an immediate channel in the range 0 to 3.
; CHECK-NEXT: note: at '%26 = call %dx.types.ResRet.i32 @dx.op.textureGatherLevel.i32(i32 -2147483520, {{.*}}, i32 %chan, float %23)'
; CHECK-NEXT: Function: main: error: raw gather with an explicit LOD requires resource declared as texture 2D/2DArray.
; CHECK-NEXT: note: at '%raw = call %dx.types.ResRet.i32 @dx.op.textureGatherRawLevel.i32(i32 -2147483518,
; CHECK-NEXT: Validation failed.
target datalayout = "e-m:e-p:32:32-i1:32-i8:32-i16:32-i32:32-i64:64-f16:32-f32:32-f64:64-n8:16:32:64"
target triple = "dxil-ms-dx"

%dx.types.Handle = type { i8* }
%dx.types.ResBind = type { i32, i32, i32, i8 }
%dx.types.ResourceProperties = type { i32, i32 }
%dx.types.CBufRet.f32 = type { float, float, float, float }
%dx.types.ResRet.f32 = type { float, float, float, float, i32 }
%dx.types.ResRet.i32 = type { i32, i32, i32, i32, i32 }
%"class.Texture2D<vector<float, 4> >" = type { <4 x float>, %"class.Texture2D<vector<float, 4> >::mips_type" }
%"class.Texture2D<vector<float, 4> >::mips_type" = type { i32 }
%"class.TextureCube<unsigned int>" = type { i32 }
%"class.RWStructuredBuffer<vector<float, 4> >" = type { <4 x float> }
%"class.RWStructuredBuffer<vector<unsigned int, 4> >" = type { <4 x i32> }
%CB = type { float }
%struct.SamplerState = type { i32 }

define void @main() {
  %1 = call %dx.types.Handle @dx.op.createHandleFromBinding(i32 217, %dx.types.ResBind { i32 1, i32 1, i32 0, i8 1 }, i32 1, i1 false)  ; CreateHandleFromBinding(bind,index,nonUniformIndex)
  %2 = call %dx.types.Handle @dx.op.createHandleFromBinding(i32 217, %dx.types.ResBind { i32 0, i32 0, i32 0, i8 1 }, i32 0, i1 false)  ; CreateHandleFromBinding(bind,index,nonUniformIndex)
  %3 = call %dx.types.Handle @dx.op.createHandleFromBinding(i32 217, %dx.types.ResBind { i32 1, i32 1, i32 0, i8 0 }, i32 1, i1 false)  ; CreateHandleFromBinding(bind,index,nonUniformIndex)
  %4 = call %dx.types.Handle @dx.op.createHandleFromBinding(i32 217, %dx.types.ResBind zeroinitializer, i32 0, i1 false)  ; CreateHandleFromBinding(bind,index,nonUniformIndex)
  %5 = call %dx.types.Handle @dx.op.createHandleFromBinding(i32 217, %dx.types.ResBind { i32 0, i32 0, i32 0, i8 3 }, i32 0, i1 false)  ; CreateHandleFromBinding(bind,index,nonUniformIndex)
  %6 = call %dx.types.Handle @dx.op.createHandleFromBinding(i32 217, %dx.types.ResBind { i32 0, i32 0, i32 0, i8 2 }, i32 0, i1 false)  ; CreateHandleFromBinding(bind,index,nonUniformIndex)
  %7 = call %dx.types.Handle @dx.op.annotateHandle(i32 216, %dx.types.Handle %6, %dx.types.ResourceProperties { i32 13, i32 4 })  ; AnnotateHandle(res,props)  resource: CBuffer
  %8 = call %dx.types.CBufRet.f32 @dx.op.cbufferLoadLegacy.f32(i32 59, %dx.types.Handle %7, i32 0)  ; CBufferLoadLegacy(handle,regIndex)
  %9 = extractvalue %dx.types.CBufRet.f32 %8, 0
  %10 = call %dx.types.Handle @dx.op.annotateHandle(i32 216, %dx.types.Handle %4, %dx.types.ResourceProperties { i32 2, i32 1033 })  ; AnnotateHandle(res,props)  resource: Texture2D<4xF32>
  %11 = call %dx.types.Handle @dx.op.annotateHandle(i32 216, %dx.types.Handle %5, %dx.types.ResourceProperties { i32 14, i32 0 })  ; AnnotateHandle(res,props)  resource: SamplerState
  %12 = call %dx.types.ResRet.f32 @dx.op.textureGatherLevel.f32(i32 -2147483520, %dx.types.Handle %10, %dx.types.Handle %11, float 2.500000e-01, float 7.500000e-01, float undef, float undef, i32 1, i32 0, i32 4, float %9)  ; TextureGatherLevel(srv,sampler,coord0,coord1,coord2,coord3,offset0,offset1,channel,LOD)
  %13 = extractvalue %dx.types.ResRet.f32 %12, 0
  %14 = insertelement <4 x float> undef, float %13, i64 0
  %15 = extractvalue %dx.types.ResRet.f32 %12, 1
  %16 = insertelement <4 x float> %14, float %15, i64 1
  %17 = extractvalue %dx.types.ResRet.f32 %12, 2
  %18 = insertelement <4 x float> %16, float %17, i64 2
  %19 = extractvalue %dx.types.ResRet.f32 %12, 3
  %20 = insertelement <4 x float> %18, float %19, i64 3
  %21 = call %dx.types.Handle @dx.op.annotateHandle(i32 216, %dx.types.Handle %2, %dx.types.ResourceProperties { i32 4108, i32 16 })  ; AnnotateHandle(res,props)  resource: RWStructuredBuffer<stride=16>
  call void @dx.op.rawBufferVectorStore.v4f32(i32 304, %dx.types.Handle %21, i32 0, i32 0, <4 x float> %20, i32 4)  ; RawBufferVectorStore(uav,index,elementOffset,value0,alignment)
  %22 = call %dx.types.CBufRet.f32 @dx.op.cbufferLoadLegacy.f32(i32 59, %dx.types.Handle %7, i32 0)  ; CBufferLoadLegacy(handle,regIndex)
  %23 = extractvalue %dx.types.CBufRet.f32 %22, 0
  %24 = call %dx.types.Handle @dx.op.annotateHandle(i32 216, %dx.types.Handle %3, %dx.types.ResourceProperties { i32 5, i32 261 })  ; AnnotateHandle(res,props)  resource: TextureCube<U32>
  %25 = call %dx.types.Handle @dx.op.annotateHandle(i32 216, %dx.types.Handle %5, %dx.types.ResourceProperties { i32 14, i32 0 })  ; AnnotateHandle(res,props)  resource: SamplerState
  %chan = fptoui float %23 to i32
  %26 = call %dx.types.ResRet.i32 @dx.op.textureGatherLevel.i32(i32 -2147483520, %dx.types.Handle %24, %dx.types.Handle %25, float 1.000000e+00, float 0.000000e+00, float 0.000000e+00, float undef, i32 undef, i32 undef, i32 %chan, float %23)  ; TextureGatherLevel(srv,sampler,coord0,coord1,coord2,coord3,offset0,offset1,channel,LOD)
  %raw = call %dx.types.ResRet.i32 @dx.op.textureGatherRawLevel.i32(i32 -2147483518, %dx.types.Handle %24, %dx.types.Handle %25, float 1.000000e+00, float 0.000000e+00, float 0.000000e+00, float undef, i32 undef, i32 undef, float %23)
  %rawx = extractvalue %dx.types.ResRet.i32 %raw, 0
  %27 = extractvalue %dx.types.ResRet.i32 %26, 0
  %sum = add i32 %27, %rawx
  %28 = insertelement <4 x i32> undef, i32 %sum, i64 0
  %29 = extractvalue %dx.types.ResRet.i32 %26, 1
  %30 = insertelement <4 x i32> %28, i32 %29, i64 1
  %31 = extractvalue %dx.types.ResRet.i32 %26, 2
  %32 = insertelement <4 x i32> %30, i32 %31, i64 2
  %33 = extractvalue %dx.types.ResRet.i32 %26, 3
  %34 = insertelement <4 x i32> %32, i32 %33, i64 3
  %35 = call %dx.types.Handle @dx.op.annotateHandle(i32 216, %dx.types.Handle %1, %dx.types.ResourceProperties { i32 4108, i32 16 })  ; AnnotateHandle(res,props)  resource: RWStructuredBuffer<stride=16>
  call void @dx.op.rawBufferVectorStore.v4i32(i32 304, %dx.types.Handle %35, i32 0, i32 0, <4 x i32> %34, i32 4)  ; RawBufferVectorStore(uav,index,elementOffset,value0,alignment)
  ret void
}

; Function Attrs: nounwind readonly
declare %dx.types.ResRet.f32 @dx.op.textureGatherLevel.f32(i32, %dx.types.Handle, %dx.types.Handle, float, float, float, float, i32, i32, i32, float) #0

; Function Attrs: nounwind
declare void @dx.op.rawBufferVectorStore.v4f32(i32, %dx.types.Handle, i32, i32, <4 x float>, i32) #1

; Function Attrs: nounwind readonly
declare %dx.types.ResRet.i32 @dx.op.textureGatherLevel.i32(i32, %dx.types.Handle, %dx.types.Handle, float, float, float, float, i32, i32, i32, float) #0

; Function Attrs: nounwind readonly
declare %dx.types.ResRet.i32 @dx.op.textureGatherRawLevel.i32(i32, %dx.types.Handle, %dx.types.Handle, float, float, float, float, i32, i32, float) #0

; Function Attrs: nounwind
declare void @dx.op.rawBufferVectorStore.v4i32(i32, %dx.types.Handle, i32, i32, <4 x i32>, i32) #1

; Function Attrs: nounwind readonly
declare %dx.types.CBufRet.f32 @dx.op.cbufferLoadLegacy.f32(i32, %dx.types.Handle, i32) #0

; Function Attrs: nounwind readnone
declare %dx.types.Handle @dx.op.annotateHandle(i32, %dx.types.Handle, %dx.types.ResourceProperties) #2

; Function Attrs: nounwind readnone
declare %dx.types.Handle @dx.op.createHandleFromBinding(i32, %dx.types.ResBind, i32, i1) #2

attributes #0 = { nounwind readonly }
attributes #1 = { nounwind }
attributes #2 = { nounwind readnone }

!llvm.ident = !{!0}
!dx.version = !{!1}
!dx.valver = !{!1}
!dx.shaderModel = !{!2}
!dx.resources = !{!3}
!dx.entryPoints = !{!17}

!0 = !{!"custom IR"}
!1 = !{i32 1, i32 11}
!2 = !{!"cs", i32 6, i32 11}
!3 = !{!4, !9, !13, !15}
!4 = !{!5, !7}
!5 = !{i32 0, %"class.Texture2D<vector<float, 4> >"* undef, !"", i32 0, i32 0, i32 1, i32 2, i32 0, !6}
!6 = !{i32 0, i32 9}
!7 = !{i32 1, %"class.TextureCube<unsigned int>"* undef, !"", i32 0, i32 1, i32 1, i32 5, i32 0, !8}
!8 = !{i32 0, i32 5}
!9 = !{!10, !12}
!10 = !{i32 0, %"class.RWStructuredBuffer<vector<float, 4> >"* undef, !"", i32 0, i32 0, i32 1, i32 12, i1 false, i1 false, i1 false, !11}
!11 = !{i32 1, i32 16}
!12 = !{i32 1, %"class.RWStructuredBuffer<vector<unsigned int, 4> >"* undef, !"", i32 0, i32 1, i32 1, i32 12, i1 false, i1 false, i1 false, !11}
!13 = !{!14}
!14 = !{i32 0, %CB* undef, !"", i32 0, i32 0, i32 1, i32 4, null}
!15 = !{!16}
!16 = !{i32 0, %struct.SamplerState* undef, !"", i32 0, i32 0, i32 1, i32 0, null}
!17 = !{void ()* @main, !"main", null, !3, !18}
!18 = !{i32 0, i64 -9223372011084972016, i32 4, !19}
!19 = !{i32 1, i32 1, i32 1}
