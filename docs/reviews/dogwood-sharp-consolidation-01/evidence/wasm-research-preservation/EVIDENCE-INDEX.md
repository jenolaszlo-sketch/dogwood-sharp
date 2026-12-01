# Evidence Index (logs under `C:\Users\Laszlos\source\repos\CedarDogwoodWasmResearch-01\logs\`)

| Log | What it proves |
|---|---|
| `cedar-wasm-build-1.log`, `cedar-wasm-build-2.log` | Real CedarSharp bridge compiles to `wasm32-unknown-emscripten` staticlib (Rust 1.94.0, `--locked`); build 2 adds the RESEARCH-ONLY panic export |
| `dogwood-wasm-build-1.log`, `dogwood-wasm-build-2.log` | Real DogwoodSharp bridge staticlib (Rust 1.99.1, `--locked`); build 2 adds panic export |
| `dogwood-cargo-tree.log` | dependency graph contains `stacker 0.1.25` / `psm 0.1.32` |
| `poc-app-publish-4.log`, `poc-browser-6.log` | minimal POC: DllImport/NativeLibrary.Load+GetExport, UTF-8, buffer free, panic→status 3, invalid UTF-8→status 1 — all in Chrome |
| `cedar-app-publish-1..3.log` | cedar Blazor app links `libcedarsharp_native.a` into `dotnet.native.wasm` (9,061,188 B) |
| `cedar-browser-1.log` | first full cedar browser run: abi=1, version/authorize allow+deny/validate/parse, status 2 and 1 paths, 100 repeats, NativeLibrary path |
| `cedar-browser-2.log`, `cedar-browser-3.log` | rerun incl. **panic containment: first=3 second=3, then normal call OK** |
| `cedar-browser-deep-{10,100,200,300,500,1000,2000,8000,32000}.log` | wasm stack behavior: ≤300 OK; ≥500 `Maximum call stack size exceeded` (tab dies) |
| `dogwood-app-publish-3..6.log` | dogwood app publishes; publish-3 fails at final wasm-opt (missing `--enable-nontrapping-float-to-int`), fixed from publish-4 |
| `dogwood-browser-1..3.log` | dogwood browser runs: identity/parse/validate/lower/export full payloads, status 3/5 paths, 100 repeats, NativeLibrary path, **panic containment first=7 second=7 then OK** |
| `dogwood-browser-deep-2000.log` | dogwood deep parse on wasm → same graceful `"nesting exceeds the maximum depth of 32"` as native |
| `combined-app-publish-1.log` | both staticlibs in one app link cleanly → single 21,474,401 B `dotnet.native.wasm` |
| `native-baseline-1.log`, `native-baseline-deep*.log` | native win-x64: authorize ~2 ms, lower ~5 ms; deep authorize crashes at depth 100 on 1 MiB main thread, survives 2000 on 256 MiB thread, crashes at 32000; dogwood deep parse → depth-32 diagnostic |

## FEAS-02 additions (2026-12-01, commission CEDAR-DOGWOOD-WASM-FEAS-02)

| Log | What it proves |
|---|---|
| `feas02-native-build-4.log`, `feas02-native-run-2.log` | native win-x64 baseline for the shared FEAS-02 scenario against pinned staging DLLs (results in `D:\temp\feas02-native-results.json`) |
| `feas02-f2-dogwood-on-194.log`, `feas02-f2-cedar-on-1991.log` | F2: dogwood bridge refuses rustc 1.94.0 (requires 1.99.1); cedar bridge compiles under 1.99.1 but that would falsify the pinned `ExpectedRust = "1.94.0"` identity → keep two pinned toolchains |
| `feas02-app-publish-3..7.log` | combined Blazor WASM publishes: both staticlibs link into one `dotnet.native.wasm` (21,397,202 B raw / 3,837,692 B brotli); publish-6 failed on unregistered DllImports, fixed in publish-7 |
| `feas02-integrity-manifest-1..3.log` | post-publish browser integrity manifest (identity fields + fingerprinted wasm SHA-256 + staticlib provenance hashes) |
| `feas02-browser-root-full.log` | F1: full combined scenario in Chrome at root path — identities (cedar rust 1.94.0, dogwood rust 1.99.1, both wasm32-unknown-emscripten), allow/deny/allow-with-errors, validate/check, error containment, dogwood lower hashes, adapter allow/deny/fail-closed, guard rejects, 51 interleaved + 400 repeats OK; wall 3,055 ms |
| `feas02-browser-subpath-1.log`, `feas02-browser-subpath-compressed.log` | F5: same app under `/playground/` subpath (GitHub Pages-style, with precompressed negotiation): works, wasm transferSize 3,837,992 B brotli |
| `feas02-browser-identity-1.log` | F5 latency A/B: `?integrity=identity` skips the wasm re-hash → wall 1,249 ms, scenario 607 ms |
| `feas02-browser-rawdeep-500.log` | F4 raw demo: guard bypassed, depth-500 policy → `MONO_WASM: Maximum call stack size exceeded`, tab unrecoverable (upstream issue, see `FEAS02-UPSTREAM-STACK-EXHAUSTION.md`) |
| `feas02-diff-1.log`, `feas02-diff-subpath.log`, `feas02-diff-identity.log` | browser-vs-native diff of all three browser runs: 77 keys (env.* ignored) **ALL MATCH** (after documented normalizations: determining-list order, BCL message wording) |
| `feas02-serve-root.log`, `feas02-serve-subpath.log` | static file servers used (root :5290, subpath :5291); no server-side evaluation |
