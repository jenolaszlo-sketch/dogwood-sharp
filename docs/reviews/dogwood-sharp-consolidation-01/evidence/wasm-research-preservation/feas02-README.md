# CEDAR-DOGWOOD-WASM-FEAS-02 experimental environment

Extends `CedarDogwoodWasmResearch-01` (RESEARCH-01 evidence is preserved unchanged; new logs
are prefixed `feas02-`). Canonical repositories (`C:\Users\Laszlos\source\repos\CedarSharp`,
`D:\projects\dogwood-sharp`) are **unchanged** — verify with `git status` /
`git worktree list` there. No branches/worktrees created, nothing published.

## Layout

- `managed/CedarSharp/` — experimental copy of `CedarSharp/src/CedarSharp` (net10.0).
  FEAS02-only changes, all marked `FEAS02`: browser-wasm branch in `NativeBridge.Platform()` /
  `NativeBridge.BrowserLoad()`, and new `BrowserAssetIntegrity.cs`. Public API unchanged.
- `managed/DogwoodSharp/` — experimental copy of `dogwood-sharp/src/DogwoodSharp`. FEAS02-only:
  browser branch in `NativeBridge.Platform()` / `BrowserLoad()` + `BrowserAssetIntegrity.cs`.
- `managed/DogwoodSharp.CedarSharp/` — experimental copy of the adapter; the `CedarSharp`
  PackageReference is replaced by a project reference to the experimental CedarSharp copy.
  Assembly names kept (`CedarSharp`, `DogwoodSharp`, `DogwoodSharp.CedarSharp`) so the
  `InternalsVisibleTo` graph is preserved.
- `scenario/` — `Feas02Scenario`: the shared combined-execution scenario (used by BOTH the
  browser app and the native console, so both run identical code through the managed
  libraries) + `PlaygroundInputGuard` (F4 minimal input protection).
- `app/` — `Feas02App`: standalone Blazor WASM (net10.0), both Rust staticlibs as
  `NativeFileReference`s, `<base href="./" />` for repo-relative hosting. No server project.
- `native/` — `Feas02Native`: win-x64 console running the same scenario against the pinned
  staging DLLs (CedarSharp via `CEDARSHARP_NATIVE_PATH`, DogwoodSharp via
  `runtimes/win-x64/native` beside the app), full production manifest+hash verification.
- `tools/` — `Write-IntegrityManifest.ps1` (post-publish browser integrity manifest),
  `serve_subpath.py` (GitHub-Pages-style subpath static server), `probe-run.js` (Chrome probe),
  `compare-results.js` (browser-vs-native results diff, `env.*` keys ignored).

## Reproduction

```powershell
$env:NUGET_PACKAGES="D:\nuget-packages"
# 0. Rust staticlibs already built in RESEARCH-01 (reuse; do not rebuild):
#    D:\temp\cdw-cedar-target\...\libcedarsharp_native.a   (cargo +1.94.0, --locked)
#    D:\temp\cdw-dogwood-target\...\libdogwoodsharp_bridge.a (cargo +1.99.1, --locked)

# 1. native comparison (win-x64, pinned staging DLLs)
dotnet build feas02\native\Feas02Native.csproj -c Release -o D:\temp\feas02-native-build
dotnet D:\temp\feas02-native-build\Feas02Native.dll D:\temp\feas02-native-results.json

# 2. browser app publish (patched emsdk tools path as in RESEARCH-01)
cd feas02\app
dotnet publish -c Release -p:EmscriptenSdkToolsPath=D:\temp\emsdk-tools-patched\ -o D:\temp\feas02-publish

# 3. post-publish: write the browser integrity manifest into wwwroot
pwsh feas02\tools\Write-IntegrityManifest.ps1 -Wwwroot D:\temp\feas02-publish\wwwroot

# 4. serve + probe (root hosting and GitHub-Pages-style subpath hosting)
python poc\serve.py D:\temp\feas02-publish\wwwroot 5290            # background
New-Item -ItemType Directory -Force D:\temp\feas02-site\playground | Out-Null
Copy-Item D:\temp\feas02-publish\wwwroot\* D:\temp\feas02-site\playground\ -Recurse -Force
python feas02\tools\serve_subpath.py D:\temp\feas02-site 5291 playground   # background; serves /playground/* with .br/.gz negotiation
node feas02\tools\probe-run.js "http://127.0.0.1:5290/run" 300000 logs\feas02-browser-root-full.log
node feas02\tools\probe-run.js "http://127.0.0.1:5291/playground/run" 300000 logs\feas02-browser-subpath-compressed.log
node feas02\tools\probe-run.js "http://127.0.0.1:5290/run?integrity=identity" 300000 logs\feas02-browser-identity-1.log
node feas02\tools\probe-run.js "http://127.0.0.1:5290/run?deep=500" 120000 logs\feas02-browser-rawdeep-500.log  # guard bypassed: tab expected to die

# 5. diff browser vs native results (env.* ignored; 77 keys -> ALL MATCH)
node feas02\tools\compare-results.js D:\temp\feas02-native-results.json logs\feas02-browser-root-full.log
```

## Browser-load mechanism (why the DllImport declarations exist)

The wasm SDK builds the PInvoke table only from `[DllImport]` attributes in the app's
assemblies, so `NativeLibrary.Load("libcedarsharp_native")` + `GetExport` cannot see the
statically linked bridge symbols. Each experimental bridge therefore carries private
`[DllImport]` declarations for its own exports (`cedarsharp_abi_version/call_v1/free_v1`,
`dogwoodsharp_abi_version/call_v1/free_v1`) and the browser path calls those directly.
Because Mono wasm cannot block on async waits, the host prefetches the integrity manifest
(and, in full mode, the fingerprinted `dotnet.native.<hash>.wasm`) with `HttpClient` and
hands the bytes to the bridges via the internal `BrowserAssetIntegrity.SyncAssetFetcher`
seam (`feas02/app/Pages/Run.razor`).

## F2 toolchain experiments (evidence: `logs/feas02-f2-*.log`)

- `cargo +1.99.1 check --locked --target wasm32-unknown-emscripten` on the cedar bridge copy:
  **succeeds** (cedar-policy 4.13.0 has no MSRV above 1.99.1).
- `cargo +1.94.0 check --locked ...` on the dogwood bridge copy: **fails** —
  `dogwoodsharp-bridge@0.1.0 requires rustc 1.99.1` (its own `rust-version` pin).
- Conclusion: a common toolchain (1.99.1) is *buildable*, but the CedarSharp managed bridge
  pins `ExpectedRust = "1.94.0"` and the bridge reports the actual compiler; rebuilding Cedar
  with 1.99.1 would fail that identity check, and changing the pin would misrepresent the
  compiler. Selected strategy: keep each staticlib on its own pinned toolchain (provenance
  recorded in `feas02-native-integrity.json`) and link both into one app.
