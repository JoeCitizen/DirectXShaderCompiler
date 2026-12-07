# Builds

Builds are Release builds of `dxc.exe`, `dxcompiler.dll`, `dxil.dll` and the
other DXC binaries, made from a pinned `user/jackell/proposals` commit. They're not
code-signed. The build pipeline and its notes are kept outside this public
repository.

What every consumer needs to know:

- **Use `dxcompiler.dll` and `dxil.dll` from the same build.** An upstream
  `dxil.dll` rejects the fork's ops and overloads (see
  [GATING.md](GATING.md#consequences)).
- **Identify the build from `llvm.ident`** in the compiled shader, for example
  `dxcoob-proposals 1.10.2611.<n> (<commit>)`, where the last part is the fork
  commit (see [README.md](README.md#identifying-a-fork-build)).
- **Fork features only exist at the preview shader model** (today `*_6_11`).
  Shaders compiled for released shader models match upstream.

Local build (Windows, Visual Studio + Ninja), the same configuration the builds
use:

```powershell
cmake -S <dxc> -B <build> -G Ninja -C <dxc>\cmake\caches\PredefinedParams.cmake `
  -DCMAKE_BUILD_TYPE=Release -DHLSL_OFFICIAL_BUILD=ON
ninja -C <build> dxc dxcompiler dxildll dxv dxa
```

`-DHLSL_OFFICIAL_BUILD=ON` only affects the version stamp. Build from a clean
checkout of the pinned commit, so the stamp doesn't say `-dirty`.
