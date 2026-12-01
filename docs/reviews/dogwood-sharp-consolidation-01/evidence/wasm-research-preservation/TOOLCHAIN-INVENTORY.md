# Toolchain Inventory (as executed on 2026-12-01)

| Component | Version / value |
|---|---|
| OS | Windows 10.0.26200 x64; `C:` free 6.11 GB, `D:` free 258.38 GB (build caches on `D:`) |
| .NET SDK | 10.0.401 |
| .NET runtimes | 10.0.12 (Microsoft.AspNetCore.Components.WebAssembly 10.0.12) |
| wasm-tools workload | 10.0.115 / packs 10.0.100–10.0.15 |
| Emscripten (in .NET runtime pack `Microsoft.NET.Runtime.Emscripten.3.1.56.*` 10.0.15) | **3.1.56** |
| Binaryen / wasm-opt | **117** (flag mismatch worked around via patched tools copy at `D:\temp\emsdk-tools-patched`) |
| Mono browser-wasm runtime pack | 10.0.15 (`libmonosgen-2.0.a`, `libmono-wasm-eh-wasm.a`, …) |
| Node | v24.21.0 (used by emscripten compiler.mjs; Playwright probes via `cmd /c`) |
| Python | 3.14.8 (static file server `poc/serve.py`) |
| Browser (executed) | Chrome 158.0.8127.88 headless (`C:\Program Files\Google\Chrome\Application\chrome.exe`) via playwright-core in `D:\temp\pw` |
| Browser (installed, untested) | Edge 158.0.4370.45 |
| Rust toolchains | 1.89.0, **1.94.0** (CedarSharp pin), **1.99.1** (DogwoodSharp pin), stable |
| Rust target | `wasm32-unknown-emscripten` installed for 1.94.0 and 1.99.1; target spec: `singlethread: true`, `dynamic-linking: true`, `only-cdylib: true`, no `panic-strategy` key (defaults to unwind; rustc adds `-fwasm-exceptions`) |
| Linker flags observed (wasm-ld) | `-z stack-size=5242880` (5 MiB wasm stack), `--max-memory=2147483648`, `--initial-memory=33554432`, `-mllvm -wasm-enable-eh -mllvm -exception-model=wasm -mllvm -wasm-enable-sjlj`, `-lc++-except -lc++abi-except -lunwind-except -lcompiler_rt-wasm-sjlj`, `--export-table --growable-table` |
| Key MSBuild seams | `NativeFileReference`, `EmccExportedFunction`, `WasmBuildNative`, `WasmOptConfigurationFlags` (`WasmApp.Common.targets:912` `_RunWasmOptPostLink`), `EmscriptenSdkToolsPath`, `WasmInitialHeapSize` |

## Pinned dependency identities (unchanged, `--locked`)

- CedarSharp native: `cedar-policy = "=4.13.0"` (features ipaddr/decimal/datetime), `panic = "unwind"`, `lto = "thin"`, `codegen-units = 1`, Rust 1.94.0; `Cargo.lock` sha256 `38f989f82af269e77ff41d80aa22560661070a7b0372dc73c8e27f2e3b71f962` (matches shipped manifest).
- DogwoodSharp bridge: `cedar-policy-core = "=4.11.0"`, `dogwood-language` git rev `929f49e7305534ac61ef06cf8e47269c596dc851` (v1.1.2), edition 2024, Rust 1.99.1; `Cargo.lock` sha256 `ec9015575a33925d15033a5fff763b660427ad6ef52e762b2ff65d4dded1e2aa` (matches shipped manifest).
- Shipped win-x64 artifacts verified against manifests: `cedarsharp_native.dll` sha256 `efa39f0413ca2e6eb6ad7884f033bbae6021d91a58be3aaac26cb86b35784b32` (= manifest), 8,290,304 B; `dogwoodsharp_bridge.dll` sha256 `94811767dc92488b2f47ef6d6434677c03798eb9d0e7f26fc56f47610131bda5` (= manifest).

## Authoritative references (fetched 2026-12-01 unless noted)

- Microsoft Learn, *ASP.NET Core Blazor WebAssembly native dependencies*: `NativeFileReference` items (`.o`/`.a`/`.bc`/`.wasm`) are linked by the .NET WebAssembly build tools into the runtime; p/invoke by library name; `browser-wasm` RID packaging for NuGet. https://learn.microsoft.com/en-us/aspnet/core/blazor/webassembly-native-dependencies
- rustc book, *`wasm32-unknown-emscripten` platform support*: Tier 2; cross-compilable; enables `-fwasm-exceptions` by default unless `-Cpanic=abort`; ABI-compatibility warning recommending `-Zbuild-std` with the exact local Emscripten when using prebuilt std. https://doc.rust-lang.org/rustc/platform-support/wasm32-unknown-emscripten.html
- dotnet/runtime `src/mono/wasm/build/WasmApp.Common.targets` (local pack `Microsoft.NET.Runtime.WebAssembly.Sdk\10.0.15`): `_RunWasmOptPostLink` and `WasmOptConfigurationFlags`.
- Cedar upstream: on wasm, `stacker::remaining_stack()` is `None` for `target_os = "emscripten"`, so Cedar assumes sufficient stack (source comment + `stack_size_check()` unwrap_or(REQUIRED_STACK_SPACE)); `psm` ships a precompiled `wasm32.o`.
