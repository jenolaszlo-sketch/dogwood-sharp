# Approach Comparison

Approaches considered for running CedarSharp/DogwoodSharp (wrapped Rust bridges) in a browser on .NET 10 WebAssembly.

## A — Static native linking (`wasm32-unknown-emscripten` staticlib + `NativeFileReference`) — **EXECUTED, WORKS**

- Rust bridge built as `crate-type = ["staticlib"]` for `wasm32-unknown-emscripten` (experimental copies only; canonical `Cargo.toml` untouched), linked by the .NET wasm-tools/Emscripten 3.1.56 into `dotnet.native.wasm` via `NativeFileReference` + `EmccExportedFunction`.
- Managed side calls via `DllImport("<file stem>")` or `NativeLibrary.Load("<file stem>")` + `GetExport` + `delegate* unmanaged[Cdecl]` — **both verified in Chrome 158** for the real CedarSharp and DogwoodSharp bridges (authorize/validate/parse/lower/export all correct; panic containment status 3/7 preserved with `panic="unwind"`).
- Preserves managed API and the C ABI unchanged; Rust identity (target string, rustVersion, cedar/dogwood versions) flows through the existing version/identity ops.
- Costs: staticlib + wasm size (8.6–14.5 MiB raw per engine, ~2–2.8 MiB brotli); build-time quirks (wasm-opt flag set, `--enable-nontrapping-float-to-int` for rhai); small managed-bridge branch needed for browser platform detection/manifest handling (see `COMPATIBILITY-FINDINGS.md`).

## B — Separate Rust WASM modules via wasm-bindgen — **NOT PURSUED (rejected by analysis)**

- Would require rewriting both bridges' C ABI into wasm-bindgen exports and rewriting the managed P/Invoke layer — a **material implementation change** of the native ABI contract, which the task forbids. `wasm32-unknown-unknown` has `panic-strategy: abort`, so it cannot preserve `catch_unwind` either. Classification: Architectural blocker relative to the constraints.

## C — Combined single Rust static library (or two `NativeFileReference`s in one app) — **EXECUTED, LINKS, NOT RECOMMENDED**

- Two `NativeFileReference`s (cedar + dogwood staticlibs) linked into one 20.5 MiB `dotnet.native.wasm` without duplicate-symbol errors (Rust symbols are crate-disambiguated; only the distinct `#[no_mangle]` exports matter).
- But it duplicates cedar-policy-core 4.13.0 **and** 4.11.0 plus psm/stacker, and the pinned identity checks conflict (Cedar `ExpectedRust = "1.94.0"` vs Dogwood `1.99.1` — one combined crate cannot satisfy both). Classification: Configuration-only to build, but a material packaging/identity headache → prefer one engine per app, or a deliberately unified Rust toolchain decision by the owners.

## D — Server-side .NET 10 Blazor fallback — **EXECUTED AS BASELINE, WORKS (not browser)**

- Native win-x64 staging DLLs loaded via `NativeLibrary.Load(path)` in a console app: identity/authorize/lower all correct (~2–5 ms/call). This is the zero-change path if browser delivery is not approved. Note: native deep-nesting input can kill the **server process** (stack overflow), whereas in the browser only the tab dies — an argument in favor of the browser sandbox for adversarial input.

## Verdict

Approach A is feasible and was proven in a real browser with the real bridges. D remains the trivial fallback. B is out of scope by constraint. C links but is wasteful and conflicts with pinned identities.
