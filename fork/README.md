# Prototyping fork notes

`user/jackell/proposals` is the integration branch of
[JoeCitizen/DirectXShaderCompiler](https://github.com/JoeCitizen/DirectXShaderCompiler),
a fork of [microsoft/DirectXShaderCompiler](https://github.com/microsoft/DirectXShaderCompiler).
We use it to prototype HLSL and DXIL features and measure them before
proposing them upstream.

Each feature goes through these steps:

1. Implement it on a topic branch in this fork, behind the preview shader model
   (see [GATING.md](GATING.md)).
2. Build it (see [DROPS.md](DROPS.md)) and measure it.
3. Write the spec proposal: [hlsl-specs](https://github.com/microsoft/hlsl-specs)
   for HLSL, DirectX-Specs for D3D.
4. When the proposal is accepted and the fork owner approves, upstream the
   topic branch to microsoft/DirectXShaderCompiler.

Everything under `fork/` and the `toolname` in
`utils/version/latest-release.json` are fork-only. They never go upstream.

## Rules

- Push only to the fork branches listed below. Never push to
  microsoft/DirectXShaderCompiler.
- Don't open PRs against microsoft repositories until the proposal is accepted
  and the fork owner approves.
- Don't rebase, amend or force-push a pushed branch. Merge forward with a normal
  merge commit and a normal push, so the history survives.
- Every fork feature must be gated, so compiles to a released shader model match
  upstream. See [GATING.md](GATING.md).

## Branches

| Branch | Based on | Contents | Goes upstream? |
|---|---|---|---|
| `user/jackell/proposals` | microsoft `main` | Integration: `main` with every topic branch merged in, plus the fork-only files (`fork/`, `toolname`). Builds are made from it. | Never |
| `user/jackell/gather-level` | microsoft `main` | GatherLevel: `Gather*Level` methods and the `TextureGather*Level` ops. | Yes, once accepted |
| `user/jackell/fma32` | microsoft `main` | Single-precision fused `fma` ([hlsl-specs#31](https://github.com/microsoft/hlsl-specs/issues/31)). | Yes, once accepted |

A topic branch holds only one proposal's upstreamable change: no `fork/` files
and no other proposal. Fork-specific choices that upstream will change (opcode
numbers, the ExperimentalOps gap, top-down feature-flag bits) are marked
`PROPOSAL-FORK` in comments. Before an upstream PR:

1. Start a fresh branch from microsoft `main`.
2. Bring the topic's net diff across.
3. Replace each `PROPOSAL-FORK` choice with the number upstream assigns.

The current fork-wide allocations are in [GATING.md](GATING.md#allocations).

## Remotes

```powershell
git remote add origin    https://github.com/JoeCitizen/DirectXShaderCompiler.git   # the fork
git remote add microsoft https://github.com/microsoft/DirectXShaderCompiler.git    # upstream, fetch only
git remote set-url --push microsoft no-push   # can't push upstream by accident
```

## Merge forward

Merge forward at least weekly, and before every build. Merge `main` into each
topic branch, then merge `main` and the topics into the integration branch:

```powershell
git fetch microsoft main
git fetch origin

# 1. Each topic branch.
foreach ($topic in 'user/jackell/gather-level', 'user/jackell/fma32') {
  git switch $topic                 # first time: git switch -c $topic --track origin/$topic
  git merge --no-ff microsoft/main  # resolve, regenerate, build, test (see below)
  git push origin $topic
}

# 2. The integration branch.
git switch user/jackell/proposals         # first time: git switch -c user/jackell/proposals --track origin/user/jackell/proposals
git merge --no-ff microsoft/main
git merge --no-ff user/jackell/gather-level user/jackell/fma32
git push origin user/jackell/proposals
```

### Resolving conflicts

- **`utils/hct/hctdb.py`, ExperimentalOps table.** Upstream appends its preview
  ops after `ReservedE`. Keep upstream's ops first, then shrink the
  `ReservedUpstreamGap` count by the number of ops upstream added, so the fork's
  ops stay at `0x80000080` and above. If upstream ever reaches index `0x80`,
  stop: moving the fork block renumbers ops that downstream consumers already
  decode.
- **Shader flags** (`DxilShaderFlags.h`, `DxilConstants.h`). Upstream allocates
  new bits bottom-up, and the fork allocates top-down (see
  [GATING.md](GATING.md#allocations)). Keep both and shrink the alignment
  padding. Stop if the two ranges would meet.
- **Generated sources** (`DxilConstants.h`, `DxilOperations.cpp`,
  `DxilShaderModel.*`, `DxilInstructions.h`, `DxilCounters.*`, `HlslIntrinsicOp.h`,
  `hlsl_intrinsic_opcodes.json`, `docs/DXIL.rst`, ...). Don't merge these by
  hand. Resolve the inputs (`hctdb.py`, `hctdb_instrhelp.py`,
  `hctdb_inst_docs.txt`, `gen_intrin_main.txt`), take either side of each
  generated file, then regenerate from a build configured with
  `-DHLSL_COPY_GENERATED_SOURCES=ON` (needs clang-format 17):

  ```powershell
  ninja -C <build> HCTGen
  git status   # commit the regenerated files with the merge
  ```

  `docs/DXIL.rst` instruction remarks come from `utils/hct/hctdb_inst_docs.txt`.
  Edit that file, not the generated `.rst`.
- **`utils/version/latest-release.json`.** Take upstream's `version` and `sha`,
  and keep the fork's `"toolname": "dxcoob-proposals"`.
- **When upstream releases the current preview shader model** (for example, SM
  6.11 becomes released and `experimental_sm` moves to 6.12), the fork ops move
  with `experimental_sm`. Shaders compiled for the old preview target with fork
  ops then fail validation. Preview models are unstable by design. Tell
  downstream users before merging that change.

## Identifying a fork build

`utils/version/latest-release.json` sets `"toolname": "dxcoob-proposals"`. The
tool name and commit appear in `llvm.ident` in every shader the fork compiles,
for example `dxcoob-proposals 1.10.2611.<n> (<commit>)`, so a DXIL blob shows which
compiler built it. Otherwise the version numbers follow upstream's
`gen_version.py` rules.
