# CedarSharp / DogwoodSharp in the Browser via .NET 10 WebAssembly — Research Report

**Date:** 2026-12-01
**Research package:** `C:\Users\Laszlos\source\repos\CedarDogwoodWasmResearch-01`
**Scope:** bounded feasibility study (~2 h soft budget) of running CedarSharp and DogwoodSharp — including their wrapped Rust bridges — in a browser via .NET 10 Blazor WebAssembly. No canonical repository was modified; no packages published; no playground implemented.

## Disposition (exactly one)

> **A — BROWSER WEBASSEMBLY FEASIBLE** (Approach A: static native linking of `wasm32-unknown-emscripten` staticlibs via `NativeFileReference`, executed end-to-end in a real browser against the *real* CedarSharp and DogwoodSharp native bridges — not docs, not a trivial substitute).

## Recommended direction (exactly one)

> **Browser-only Blazor WASM** for a client-side policy playground, contingent on owner approval of the small, enumerated managed-bridge adaptations in `COMPATIBILITY-FINDINGS.md`. Server-side .NET 10 Blazor remains the zero-change fallback if payload size or adversarial-input policy forbids shipping ~2–4 MB (brotli) of native wasm per engine.

## What was executed (all in Chrome 158 headless via Playwright-core, served over HTTP)

1. **Minimal Rust POC** (`poc/`): Rust 1.99.1 staticlib, `panic = "unwind"`, target `wasm32-unknown-emscripten`, linked via `NativeFileReference` into a Blazor WASM app.
   - `DllImport("libwasm_poc")` works when the library name equals the `.a` file stem; `NativeLibrary.Load("libwasm_poc")` + `GetExport` + `delegate* unmanaged[Cdecl]` calls work.
   - UTF-8 round-trip, owned buffer + `poc_free`, repeated calls: OK.
   - Panic containment: `catch_unwind` returns status 3, message captured, module keeps working. Invalid UTF-8 → status 1 with message.
   - Evidence: `logs/poc-browser-6.log`, `logs/poc-app-publish-4.log`.
2. **Real CedarSharp bridge** (`cedar-native` copy → `libcedarsharp_native.a`, cedar-policy **4.13.0**, Rust **1.94.0**, `--locked`, `panic="unwind"`):
   - ABI 1; version op reports `"target":"wasm32-unknown-emscripten","rustVersion":"1.94.0"`.
   - `authorize` returns correct `allow`/`deny` with full diagnostics; `validate`, policy/schema parse ops correct; unknown op → status 2; malformed envelope → status 1; 100 repeated calls + frees OK; `NativeLibrary.Load`+`GetExport` path OK.
   - Research-only panic export in the experimental copy: `catch_unwind` → status 3 twice, then a normal call succeeds. **panic=unwind guarantee preserved on wasm.**
   - Evidence: `logs/cedar-wasm-build-1/2.log`, `logs/cedar-app-publish-1..3.log`, `logs/cedar-browser-1..3.log`.
3. **Real DogwoodSharp bridge** (`dogwood-native` copy → `libdogwoodsharp_bridge.a`, dogwood-language **1.1.2 @ 929f49e7**, cedar-policy-core **4.11.0**, Rust **1.99.1**, `--locked`, `panic="unwind"`):
   - identity op reports `"target":"wasm32-unknown-emscripten","rustVersion":"1.99.1"`.
   - `parse` (incl. structured syntax diagnostics on invalid source), `validate`, `lower`, `export` all return full correct payloads (lowered Cedar text, Cedar schema JSON+text, rule IDs, collision check).
   - unknown op → status 3 (`UnsupportedOperation`), bad envelope → status 5 (`InvalidEnvelope`); 100 repeats OK; `NativeLibrary` path OK.
   - Panic export → status 7 (`Panic`) twice, module survives.
   - Deep parse (2000 nested parens) → same graceful structured error as native: `"nesting exceeds the maximum depth of 32"`.
   - Evidence: `logs/dogwood-wasm-build-1/2.log`, `logs/dogwood-app-publish-4..6.log`, `logs/dogwood-browser-1..3.log`, `logs/dogwood-browser-deep-2000.log`.
4. **Combined link (Approach C variant):** both staticlibs as two `NativeFileReference`s in one app linked cleanly into a single `dotnet.native.wasm` (21,474,401 B; no duplicate-symbol errors). Wasteful (two cedar-policy-core versions, two psm/stacker copies) and conflicts on the pinned Rust-version identity check (Cedar expects 1.94.0, Dogwood 1.99.1). Evidence: `logs/combined-app-publish-1.log`.
5. **Native-vs-WASM comparison** (`native-baseline/` console app against the pinned win-x64 staging DLLs):
   - Native: cedar authorize allow in ~2 ms; dogwood lower ~5 ms; identity payloads identical except `"target":"x86_64-pc-windows-msvc"`.
   - Deep nesting (`when { (((…))) }`): **native win-x64 on a default 1 MiB main thread hard-crashes (stack overflow) at depth 100**; on a 256 MiB thread it survives depth 2000 but crashes at 32000. **WASM (5 MiB stack, `-z stack-size=5242880`) survives depth 300 but crashes at depth 500** (`RangeError: Maximum call stack size exceeded`, tab dies). So the deep-input crash is **upstream Cedar behavior proportional to stack size, not a wasm regression**; Dogwood is immune on both platforms due to its explicit depth-32 limit.
   - Evidence: `logs/native-baseline-1.log`, `logs/native-baseline-deep.log`, `logs/native-baseline-deep-low.log`, `logs/native-baseline-deep-bigstack.log`, `logs/cedar-browser-deep-*.log`.

## Key measurements

| Artifact | raw wasm | brotli (.br) |
|---|---|---|
| CedarSharp app `dotnet.native.wasm` | 9,061,188 B (8.64 MiB) | 2,040,184 B (1.95 MiB) |
| DogwoodSharp app `dotnet.native.wasm` | 15,213,210 B (14.5 MiB) latest (31.3 MB on an earlier publish) | 2,827,410 B (2.70 MiB) |
| Combined app `dotnet.native.wasm` | 21,474,401 B (20.5 MiB) | 3,834,114 B (3.65 MiB) |

Rust staticlibs: `libcedarsharp_native.a` 14,364,498 B; `libdogwoodsharp_bridge.a` 67,276,170 B. Native win-x64 DLLs for comparison: `cedarsharp_native.dll` 8,290,304 B; `dogwoodsharp_bridge.dll` (sha256 94811767… matches manifest). Browser page load + ~110 native calls: ~0.8–1.1 s wall in headless Chrome on this machine; native authorize ~2 ms/call.

## Evidence classification

- **Verified observations / executed experiments:** everything in the list above; each has a log under `logs/` (see `EVIDENCE-INDEX.md`).
- **Documentation-supported conclusions:** `NativeFileReference` static linking of `.a` archives into the .NET wasm runtime and `DllImport` by library name (Microsoft Learn, Blazor WASM native dependencies — fetched 2026-12-01); `wasm32-unknown-emscripten` is Tier 2, cross-compilable, enables `-fwasm-exceptions` unless `panic=abort`, and warns that prebuilt `std` ABI must match the local Emscripten (rustc book — fetched 2026-12-01).
- **Engineering inferences:** production `NativeBridge` needs a small browser branch (see findings); the wasm-opt/Binaryen flag mismatch is environmental, not fundamental.
- **Untested hypotheses:** Edge/Firefox/Safari execution (only Chrome 158 tested); `-Zbuild-std` with the exact .NET-shipped Emscripten 3.1.56 for a guaranteed ABI match; long-running memory behavior; AOT (`WasmEnableAOT`) interaction with the staticlibs.

## Constraints honored

Canonical repos unchanged (see `SOURCE-IDENTITIES.md` for before/after `git status`); no branches/worktrees created in them; all experiments under `CedarDogwoodWasmResearch-01` with build caches on `D:\temp`; pinned dependency versions preserved (`--locked`; only experimental `Cargo.toml` copies add `crate-type = ["staticlib"]`); no production API or native ABI change; `panic = "unwind"`/`catch_unwind` preserved and *verified in the browser*, not replaced by abort.
