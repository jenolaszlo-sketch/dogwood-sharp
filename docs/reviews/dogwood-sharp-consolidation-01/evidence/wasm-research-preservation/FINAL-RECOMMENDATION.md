# Final Recommendation

## Disposition: **A — BROWSER WEBASSEMBLY FEASIBLE**

Basis (executed, not documentary): the *real* CedarSharp bridge (cedar-policy 4.13.0, Rust 1.94.0) and the *real* DogwoodSharp bridge (dogwood 1.1.2 @ 929f49e7, cedar-policy-core 4.11.0, Rust 1.99.1), built as `wasm32-unknown-emscripten` staticlibs with `panic = "unwind"` and statically linked via `NativeFileReference`, ran in Chrome 158 under .NET 10 Blazor WebAssembly and produced correct results for authorize (allow/deny + diagnostics), validate, parse, lower, and export — via both `DllImport` and the production-style `NativeLibrary.Load` + `GetExport` + function-pointer path. Panic containment via `catch_unwind` was verified in-browser (status 3 / status 7, module keeps working); nothing was downgraded to abort. Error statuses (1/2/3/5/7) and Allow-with-errors diagnostics remain distinguishable from bridge failures.

## Recommended direction: **browser-only Blazor WASM**

For a client-side policy playground, ship the engines as statically linked wasm (≈2.0 MB brotli for CedarSharp, ≈2.8 MB for DogwoodSharp on top of the standard runtime). A browser tab crash on adversarial deep input is strictly better isolation than a server-process stack overflow, and Dogwood's explicit depth-32 limit already returns structured errors on wasm exactly as on native.

## Conditions before any production implementation (owner approval required — none of this was implemented)

1. Small managed-bridge adaptation: browser branch in `NativeBridge.Platform()` and a browser path for manifest/hash verification (synthetic manifest + hash of the embedded wasm asset, or identity-op verification); load by library name instead of filesystem path. Classification: *small platform-specific adaptation*.
2. Packaging decision: one engine per app (combined module links but wastes ~20 MiB and conflicts with the pinned Rust-version identity checks), plus `WasmOptConfigurationFlags --enable-nontrapping-float-to-int` for Dogwood and the documented wasm-opt/Emscripten tools pinning.
3. Qualification gaps to close: other browsers (only Chrome executed), `-Zbuild-std` with the exact Emscripten 3.1.56 ABI or documented pinning of the rustup prebuilt std, adversarial-input hardening policy for Cedar (input depth caps), and size budget sign-off.
4. If any of the above is rejected (especially payload size or adversarial-input policy), fall back to **server-side .NET 10 Blazor**, which needs zero changes (verified against the pinned win-x64 artifacts).

See `RESEARCH-REPORT.md` for the full evidence and `COMPATIBILITY-FINDINGS.md` for the classified findings.
