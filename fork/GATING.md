# Gating fork features

**Rule:** a fork feature is visible only when the shader targets the current
**preview shader model** (today **SM 6.11**). Compiles to a released shader
model (≤ 6.10 today) produce the same code as upstream `main`. Only the version
string differs (see [README.md](README.md#identifying-a-fork-build)). A shader
gets fork behaviour only if it opts in by targeting the preview model.

This uses upstream's existing experimental-feature mechanism and adds no fork
switch. Each proposal can therefore go upstream unchanged, apart from its
numbers.

## The mechanism

| Layer | What gates it | Where |
|---|---|---|
| Preview SM | `ShaderModel::IsPreReleaseShaderModel()`: above the highest released model, up to the highest recognised. Today, released = 6.10 and highest = 6.11. | `include/dxc/DXIL/DxilShaderModel.h`, `lib/DXIL/DxilShaderModel.cpp` |
| HLSL surface | Each new intrinsic or method overload is declared with `[[min_sm=6.11]]` in `utils/hct/gen_intrin_main.txt`. Sema attaches an availability attribute to *that overload only*, so a lower target gets a diagnostic and existing overloads, such as `fma(double)`, don't change. | `tools/clang/lib/Sema/SemaHLSL.cpp` (`AddHLSLIntrinsicAttr`) |
| New DXIL ops | New ops go in the `ExperimentalOps` table (ID `0x8000`), with `shader_model = experimental_sm` in `hctdb.py`. The validator rejects any non-core-table op unless the module's shader model is preview (`InstrExpDXILOpCodeRequiresExpSM`). Upstream `dxil.dll` doesn't know the ops at all. | `utils/hct/hctdb.py` (`populate_ExperimentalOps`), `lib/DxilValidation/DxilValidation.cpp` |
| New overloads of core ops | Overload legality doesn't depend on the shader model, so the fork adds an explicit validator check: the new overload requires a preview shader model. Upstream `dxil.dll` rejects the overload as illegal. | `lib/DxilValidation/DxilValidation.cpp` |
| Container hash | The validator signs preview-model shaders with the **`PREVIEW_BYPASS`** hash. A D3D12 runtime accepts them only with `D3D12ExperimentalShaderModels` enabled. | `tools/clang/tools/dxcvalidator/dxcvalidator.cpp` (`HashAndUpdateOrCopy`) |
| Required-feature flag | A feature that needs a device cap sets a required-feature bit in the shader's feature info (SFI0). A runtime that doesn't recognise the bit fails PSO creation. | `include/dxc/DXIL/DxilConstants.h`, `lib/DXIL/DxilShaderFlags.cpp` |

### Allocations

Upstream allocates numbers bottom-up, and the fork allocates them top-down or in
a reserved block, so merge-forward never renumbers anything already in use.
Mark each fork allocation `PROPOSAL-FORK` in code.

| Space | Upstream grows from | Fork range | Allocated |
|---|---|---|---|
| ExperimentalOps opcode (`0x8000xxxx`) | index 35 up. Indices 35–127 are reserved for upstream as `ReservedUpstreamGap*`. | `0x80000080`–`0x8000008F` | `0x80000080` TextureGatherLevel, `0x80000081` TextureGatherCmpLevel, `0x80000082` TextureGatherRawLevel |
| SFI0 required-feature bit (`ShaderFeatureInfo_*`, bits 0–39) | bit 34 up | bit 39 down | bit 39 (`0x8000000000`) GatherLevel |
| DXIL metadata shader-flags bit (`ShaderFlags`, raw 64-bit) | bit 42 up | bit 63 down | bit 63 GatherLevel |
| Core op overloads | n/a | n/a | `Fma` (op 47) + `f32` (single-precision `fma`), guarded by `Instr.FmaOverloadRequiresExpSM` |

Downstream consumers decode these numbers, so treat changes to them as
breaking.

### Consequences

- **Ship the fork `dxcompiler.dll` and `dxil.dll` together.** Upstream
  `dxil.dll` rejects fork ops and overloads. Never pair the fork compiler with
  an upstream validator.
- **A preview target changes more than the feature.** Any target ≥ 6.9 keeps
  native vectors through lowering (`IsSM69Plus()`: vector overloads of
  element-wise ops, vector loads and stores, no scalarisation), and there's no
  switch to turn that off. Raising a 6.6 shader to 6.11 therefore changes its
  DXIL even when it uses no fork feature. Two things follow:
  - DXIL consumers must accept SM 6.9+ long-vector DXIL, not just the new ops.
  - **A/B measurements must keep the shader model fixed.** The control arm is the
    same 6.11 compile with the feature off, not a 6.6 compile.
- **Preview models are unstable.** When upstream releases 6.11, the fork's
  features move to the next preview model. Recompile with the new target.

## Adding a gated feature (checklist)

1. **`gen_intrin_main.txt`:** new overloads with `[[min_sm=6.11]]` (use `rn`,
   `ro` and similar attributes as usual).
2. **`hctdb.py`:** new ops go in `populate_ExperimentalOps`, after the gap, at
   the next fork index. Set `shader_model` with `experimental_sm` in
   `populate_categories_and_models_ExperimentalOps`. To widen a core op, add the
   overload and the validator check. Instruction remarks for `docs/DXIL.rst`
   go in `hctdb_inst_docs.txt`.
3. **Regenerate:** `ninja -C <build> HCTGen` (built with
   `-DHLSL_COPY_GENERATED_SOURCES=ON`).
4. **Lowering:** `lib/HLSL/HLOperationLower.cpp`. Add SPIR-V in
   `tools/clang/lib/SPIRV/SpirvEmitter.cpp`, or give a clear diagnostic.
5. **Shader flags:** `lib/DXIL/DxilShaderFlags.cpp`. Take a top-down fork bit if
   the feature needs a device cap.
6. **Validation:** `lib/DxilValidation/DxilValidation.cpp`, plus rules in
   `hctdb.py` `build_valrules`.
7. **Tests:**
   - lit/FileCheck in `tools/clang/test/HLSLFileCheckLit` (the `HLSLFileCheck`
     tree only runs under TAEF), for codegen and Sema diagnostics, including
     the lower-SM diagnostic;
   - validator `.ll` tests for every rule in `tools/clang/test/LitDXILValidation`;
   - a check that a released-SM compile is unchanged.

   Run the full clang lit suite and the TAEF `ClangHLSLTests` suite before
   pushing.
8. **Records:** the allocation table above.

## Opting in from an engine

1. **Compiler.** Point the engine's DXC at a fork build (`dxcompiler.dll` and
   `dxil.dll` from the same build).
2. **Target.** Compile the permutations that use a fork feature at `*_6_11`,
   per shader or for the whole platform.
3. **Source.** Select the HLSL path with an engine macro set only for those
   compiles. The HLSL can also check `__SHADER_TARGET_MAJOR` /
   `__SHADER_TARGET_MINOR`.
4. **Runtime.** Call `D3D12EnableExperimentalFeatures` with
   `D3D12ExperimentalShaderModels` (plus the feature's own experimental feature,
   if it has a cap) before creating the device. Use the permutation only if the
   cap query says so; otherwise use the existing path.
5. **Measurement.** Use three settings:
   - today's build;
   - the 6.11 compile with the feature off (the control);
   - the 6.11 compile with the feature on.

   Report the third against the second. The first must stay bit-identical to
   today's build.
