# Reproduction

Everything below runs on the existing Windows box; no VMs, no paid services.
All research artifacts live in `C:\Users\Laszlos\source\repos\CedarDogwoodWasmResearch-01`;
large caches on `D:` (`D:\temp\cdw-*-target`, `D:\nuget-packages`, `D:\temp\emsdk-tools-patched`, `D:\temp\pw`, publish outputs `D:\temp\{poc,cedar,dogwood,combined}-publish`).

## 0. Environment prep (once)

```powershell
$env:NUGET_PACKAGES="D:\nuget-packages"
# wasm-opt 117 vs Emscripten 3.1.56 flag mismatch: use a patched tools copy
# (copy of C:\Program Files\dotnet\packs\Microsoft.NET.Runtime.Emscripten.3.1.56.*\10.0.15\tools
#  to D:\temp\emsdk-tools-patched, with emscripten.py BINARYEN_FEATURES filtered to drop
#  --enable-bulk-memory-opt / --enable-call-indirect-overlong)
# and pass -p:EmscriptenSdkToolsPath=D:\temp\emsdk-tools-patched\ on every dotnet publish.
```

## 1. Build the Rust staticlibs (experimental copies; canonical repos untouched)

```powershell
$env:PATH="$env:USERPROFILE\.cargo\bin;$env:PATH"
$env:CARGO_TARGET_DIR="D:\temp\cdw-cedar-target"
cd C:\Users\Laszlos\source\repos\CedarDogwoodWasmResearch-01\cedar-native
cargo +1.94.0 build --release --target wasm32-unknown-emscripten --locked   # logs/cedar-wasm-build-2.log

$env:CARGO_TARGET_DIR="D:\temp\cdw-dogwood-target"
cd C:\Users\Laszlos\source\repos\CedarDogwoodWasmResearch-01\dogwood-native
cargo +1.99.1 build --release --target wasm32-unknown-emscripten --locked   # logs/dogwood-wasm-build-2.log
```

## 2. Publish the probe apps (Blazor WASM, net10.0)

Each app csproj contains e.g.:

```xml
<NativeFileReference Include="D:/temp/cdw-cedar-target/wasm32-unknown-emscripten/release/libcedarsharp_native.a" />
<EmccExportedFunction Include="_cedarsharp_abi_version" />
<EmccExportedFunction Include="_cedarsharp_call_v1" />
<EmccExportedFunction Include="_cedarsharp_free_v1" />
<!-- dogwood app additionally: -->
<WasmOptConfigurationFlags Include="--enable-nontrapping-float-to-int" />
```

```powershell
cd C:\Users\Laszlos\source\repos\CedarDogwoodWasmResearch-01\cedar-app
dotnet publish -c Release -p:EmscriptenSdkToolsPath=D:\temp\emsdk-tools-patched\ -o D:\temp\cedar-publish   # logs/cedar-app-publish-3.log
cd ..\dogwood-app
dotnet publish -c Release -p:EmscriptenSdkToolsPath=D:\temp\emsdk-tools-patched\ -o D:\temp\dogwood-publish # logs/dogwood-app-publish-6.log
```

## 3. Serve and probe in Chrome

```powershell
python poc\serve.py D:\temp\cedar-publish\wwwroot 5190
python poc\serve.py D:\temp\dogwood-publish\wwwroot 5191
cmd /c "node poc\probe-page.js http://127.0.0.1:5190/cedar 240000"        # -> logs/cedar-browser-3.log
cmd /c "node poc\probe-page.js http://127.0.0.1:5191/dogwood 240000"      # -> logs/dogwood-browser-3.log
cmd /c "node poc\probe-page.js http://127.0.0.1:5190/cedar?deep=500 120000"   # stack-overflow probe
cmd /c "node poc\probe-page.js http://127.0.0.1:5191/dogwood?deep=2000 180000"
```

`poc/probe-page.js` uses playwright-core (`D:\temp\pw`) with the installed Chrome,
captures page text, console, pageerrors, request list and wasm resource metrics.

Probe pages: `cedar-app/Pages/CedarProbe.razor`, `dogwood-app/Pages/DogwoodProbe.razor`
(call the bridge via `DllImport` and via `NativeLibrary.Load`+`GetExport`+`delegate* unmanaged`).

## 4. Native baseline (win-x64 comparison)

```powershell
cd C:\Users\Laszlos\source\repos\CedarDogwoodWasmResearch-01\native-baseline
dotnet build -c Release
$dll="bin\Release\net10.0\NativeBaseline.dll"
dotnet $dll cedar 100        # native deep-authorize, one depth per process
dotnet $dll cedarbig 2000    # same on a 256 MiB-stack thread
dotnet $dll dogwood 2000     # native deep parse
```

Loads the pinned staging DLLs (`CedarSharp\native\staging\win-x64\native\cedarsharp_native.dll`,
`D:\projects\dogwood-sharp\artifacts\aot\win-x64\net10.0\runtimes\win-x64\native\dogwoodsharp_bridge.dll`).

## 5. Combined link (Approach C)

`combined-app/CombinedApp.csproj` references both `.a` files; publish as above →
`logs/combined-app-publish-1.log` (links; single `dotnet.native.wasm` 21,474,401 B).
