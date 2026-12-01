# CEDAR-DOGWOOD-WASM-FEAS-02 — Final Report

**Date:** 2026-12-01 · **Scope:** close the RESEARCH-01 feasibility gaps for a browser-only
Cedar/Dogwood policy playground · **Canonical repos untouched:** `CedarSharp` and
`dogwood-sharp` were not modified, branched, or worktree'd by this commission (verified with
`git status` / `git worktree list`; only pre-existing user/owner modifications are present).
All FEAS-02 work lives in this research directory (`feas02/`) and uses `D:\temp` caches.
RESEARCH-01 evidence is preserved unchanged; all new logs are prefixed `feas02-`.

---

## Terminal disposition

# **B — FEASIBLE WITH EXPLICIT QUALIFICATIONS**

A browser-only playground (no server-side evaluation) is feasible: the combined
CedarSharp + DogwoodSharp + DogwoodSharp.CedarSharp execution runs in a single Blazor WASM app
in Chrome with results **identical to the native baseline** (77/77 comparable result keys
match), and the app publishes as a static site that works both at a root path and under a
repo-relative subpath (GitHub Pages-style). The qualifications are listed in
§9 — most importantly, a mandatory input guard (upstream Cedar stack exhaustion, recorded
separately in `FEAS02-UPSTREAM-STACK-EXHAUSTION.md`), a ~5.4 MB compressed first-load payload,
and testing limited to Chrome 158 headless over loopback (no public deployment performed).

---

## 1. F1 — Combined execution through both managed libraries + adapter in one Blazor WASM app

One app (`feas02/app/Feas02App`) links both Rust staticlibs into a single
`dotnet.native.wasm` (21,397,202 B raw) and runs the shared scenario
(`feas02/scenario/Scenario.cs`) — the *same code* the native console (`feas02/native`)
runs against the pinned win-x64 staging DLLs.

**Browser run:** `logs/feas02-browser-root-full.log` (root hosting, full integrity
verification). **Native baseline:** `logs/feas02-native-run-2.log` +
`D:\temp\feas02-native-results.json`.
**Diff:** `logs/feas02-diff-1.log`, `logs/feas02-diff-subpath.log`,
`logs/feas02-diff-identity.log` → **77 keys compared (env.* ignored): ALL MATCH** in all
three browser runs. (Two documented platform-variance normalizations in the comparator:
`*.determining` list order is a set with runtime-dependent iteration order; one
`JsonReaderException` *message string* differs in wording between desktop and browser BCL —
the exception type and depth-64 rejection are identical.)

Results (browser = native unless noted):

- **Identities with pinned provenance intact on wasm:** cedar `Cedar 4.13.0 (language 4.5),
  bridge 0.1.0, ABI 1, rust 1.94.0, target wasm32-unknown-emscripten [ipaddr,decimal,datetime]`
  (native: `x86_64-pc-windows-msvc`); dogwood `abi=1 bridge=0.1.0 dogwood=1.1.2@929f49e7
  cedar=4.11.0 rust=1.99.1 target wasm32-unknown-emscripten`. The bridges report the pinned
  toolchains even after cross-compilation — no provenance falsification.
- **CedarSharp authorize:** Allow (clean, determining=[policy0]), Deny (clean), and
  Allow-with-errors (decision Allow, policyErrorCount 1, **cleanAllow false** — stays
  distinguishable from an error-free Allow). Validate/check on valid and invalid policies;
  malformed entities → `JsonReaderException`; oversized context → `ArgumentException`;
  unpaired surrogate → `ArgumentException`. All contained, no bridge failure.
- **DogwoodSharp parse/validate/lower:** 2 rules; `lower` exported + self-contained with
  **bit-identical hashes browser vs native**: `policyTextSha256=a6f628bd…`,
  `schemaJsonSha256=5949d14f…`, ruleIds `policy_0,policy_1`. Deep-2000 parse →
  `"nesting exceeds the maximum depth of 32"` (structured diagnostic, both platforms).
- **Adapter (DogwoodSharp.CedarSharp) evaluation of the lowered bundle:** allow
  (decision Allow, authorized, clean, determining policy_0,policy_1), deny, and
  malformed-context **fail-closed** (`operationFailed=true, stage=RequestConstruction,
  decision=null, authorized=false`).
- **Interleaving/repetition/cleanup:** 51 interleaved cedar+dogwood+adapter calls all OK
  (browser avg 0.37 / 0.87 / 1.85 ms per call; native 0.065 / 0.31 / 0.35 ms — ~5× slower
  under the interpreter, still sub-2 ms). 400 repeated calls in 271 ms (0.68 ms/call) with
  managed heap delta 1,760 B (flat — no per-call managed leak; native buffers released via
  `*_free_v1`). JS heap delta ~1.2 MB is GC-able garbage, no growth trend.
- **No server-side evaluation anywhere:** the only servers used are static file servers;
  all parsing/validation/evaluation happens in the browser tab through the managed libraries.

## 2. F2 — Build strategy (with honest compiler provenance)

Evidence: `logs/feas02-f2-dogwood-on-194.log`, `logs/feas02-f2-cedar-on-1991.log`,
`logs/feas02-app-publish-7.log`.

- Dogwood bridge **refuses rustc 1.94.0**: `dogwoodsharp-bridge@0.1.0 requires rustc 1.99.1`.
- Cedar bridge **compiles under 1.99.1**, but CedarSharp's managed bridge pins
  `ExpectedRust = "1.94.0"` and the bridge reports the actual compiler — rebuilding cedar with
  1.99.1 would fail that identity check, and changing the pin would misrepresent the
  compiler. Rejected for provenance reasons.
- **Selected: one app, two `NativeFileReference` staticlibs, each built with its own pinned
  toolchain** (cedar bridge: cargo +1.94.0 `--locked`; dogwood bridge: cargo +1.99.1
  `--locked`), linked by wasm-ld into one `dotnet.native.wasm`. One link warning
  (`rust_eh_personality` signature mismatch between the two Rust staticlibs) — benign, link
  succeeds and both bridges run. Provenance is recorded in the integrity manifest
  (staticlib SHA-256 + exact cargo commands + cargo.lock hashes).

## 3. F3 — Browser adaptations (experimental managed copies only)

All changes are in `feas02/managed/{CedarSharp,DogwoodSharp,DogwoodSharp.CedarSharp}/`,
marked `FEAS02`, net10.0 only, assembly names unchanged (InternalsVisibleTo graph intact);
the adapter's only change is `PackageReference CedarSharp` → project reference.

- `NativeBridge.cs` (both libs): `OperatingSystem.IsBrowser()` branch → rid `browser-wasm`,
  library loaded by `.a` file stem (`libcedarsharp_native`, `libdogwoodsharp_bridge`).
  Two wasm-runtime constraints discovered and handled:
  1. **The wasm SDK builds the PInvoke table only from `[DllImport]` attributes** in the app's
     assemblies, so `NativeLibrary.Load(name)` + `GetExport` cannot see the statically linked
     bridge symbols (`EntryPointNotFoundException`). Fix: each experimental bridge carries
     private `[DllImport("lib<name>", EntryPoint=…)]` declarations for its 3 exports and the
     browser path calls those directly (probe confirms: `Load("libcedarsharp_native")` →
     cedar exports ok; dogwood exports `EntryPointNotFoundException`, and vice versa).
  2. **Mono wasm cannot block on async waits** (`PlatformNotSupportedException: Cannot wait
     on monitors`) — the manifest/wasm fetch must be handed to the library as pre-fetched
     bytes through an internal `SyncAssetFetcher` seam; the host sets it from
     `HttpClient` prefetch and sets `BrowserAssetIntegrity.BaseUriProvider` from
     `NavigationManager.BaseUri`.
- `BrowserAssetIntegrity.cs` (new, both libs): synthetic `feas02-native-integrity.json`
  (written post-publish by `feas02/tools/Write-IntegrityManifest.ps1`) with per-bridge pinned
  identity fields (dogwood section keeps the exact 14-field production manifest shape,
  reusing `ReadIdentity(manifest:true)`), the served fingerprinted
  `_framework/dotnet.native.<hash>.wasm` SHA-256 (fetched + hashed in the browser; skipped
  with `?integrity=identity`), and a `provenance` section (staticlib SHA-256 + exact cargo
  build commands). Identity fields are checked exactly as strictly as the filesystem path.
- **Public API, buffer contracts, and error containment are unchanged** — same exception
  types and status-code mapping as native (verified by the ALL-MATCH diff).

## 4. F4 — Minimal deep-input protection (upstream issue recorded separately)

`feas02/scenario/PlaygroundInputGuard.cs`: 256 KiB text cap, bracket-nesting depth ≤ 64
(iterative, string/comment-aware scan — parens inside strings accepted), JSON depth ≤ 64
(`JsonDocument`). All representative deep/oversized inputs are **rejected before any native
call**: deep-500 parens policy (depth 65 > 64), 300 KiB policy (307,246 > 262,144 B),
deep-200 JSON entities (depth 64) — and both native modules remain alive afterwards.
Dogwood deep-2000 is additionally caught by the guard *and* by dogwood's own depth-32.
**This is explicitly NOT comprehensive DoS protection.**
Raw bypass demo (`/run?deep=500`, guard off): `logs/feas02-browser-rawdeep-500.log` shows
`MONO_WASM: Maximum call stack size exceeded` (RangeError from recursive wasm frames) and
the tab never completes — the upstream Cedar engine has no depth cap and `stacker` reports
no remaining stack on emscripten. Recorded separately for upstream:
`FEAS02-UPSTREAM-STACK-EXHAUSTION.md` (wasm tab dies ≥ depth ~500; native process dies
~depth 100 on a 1 MiB thread; dogwood immune via depth-32).

## 5. F5 — Static published app, repo-relative hosting, size, latency

Published output: `D:\temp\feas02-publish\wwwroot` (227 files; measured payload from probe
resource metrics, single-fetch basis):

| Payload | Raw | Brotli (`.br`) | Gzip (`.gz`) |
|---|---|---|---|
| `dotnet.native.<hash>.wasm` (both bridges + mono runtime) | 21,397,202 B | 3,837,692 B | 6,218,336 B |
| Whole app, single fetch, uncompressed local server | 26,233,133 B | — | — |
| Whole app, single fetch, brotli-negotiated (GitHub Pages-style) | — | ≈ 5.38 MB | ≈ 8.4 MB |

(The full-integrity run fetches the wasm twice — boot + in-browser hash — 9.24 MB compressed
total; identity mode fetches it once.)

Hosting/latency (headless Chrome 158, loopback static servers, no real CDN):

- **Root hosting** (`poc/serve.py :5290`): `logs/feas02-browser-root-full.log` —
  wall time to completed scenario **3,055 ms**, scenario itself 1,474 ms, full integrity
  (manifest + in-browser SHA-256 of the 21.4 MB wasm).
- **Repo-relative subpath** (`/playground/`, `feas02/tools/serve_subpath.py :5291` with
  GitHub-Pages-style precompressed negotiation):
  `logs/feas02-browser-subpath-1.log` (uncompressed, scenario 1,456 ms) and
  `logs/feas02-browser-subpath-compressed.log` (brotli: wasm transferSize 3,837,992 B,
  document 999 B, nav responseStart 2 ms / DOMContentLoaded 54 ms; scenario 1,556 ms,
  wall 3,311 ms). `<base href="./" />` makes the published app work under any subpath as-is.
- **Identity-only integrity** (`?integrity=identity`, skips the wasm re-hash):
  `logs/feas02-browser-identity-1.log` — wall **1,249 ms**, scenario 607 ms. The wasm
  re-hash + second fetch costs ≈ 1.8 s — for production, verify identity + rely on CDN
  integrity, or stream the hash instead of a full second fetch.
- **Eval latency in browser:** cedar 0.32–0.40 ms, dogwood 0.86–0.91 ms, adapter
  1.84–1.88 ms per call (native: 0.065 / 0.31 / 0.35 ms). JS heap after run ≈ 8.2 MB.
- **No public deployment was performed** (requirement); both servers are local static file
  servers only.

## 6. Recommended playground architecture

1. **Standalone Blazor WASM app (net10.0), no server project**, `<base href="./" />`,
   published to any static host; GitHub Pages project pages work as-is (subpath +
   precompressed `.br`/`.gz` negotiation verified).
2. **One app, two statically linked bridges:** `NativeFileReference` for
   `libcedarsharp_native.a` (cargo +1.94.0 `--locked`) and `libdogwoodsharp_bridge.a`
   (cargo +1.99.1 `--locked`), 6 `EmccExportedFunction`s, one `dotnet.native.wasm`.
3. **Managed libraries:** use the FEAS02 browser branch (upstream it, or ship the experimental
   copies as internal forks) — DllImport registration for the bridge exports + host-supplied
   synchronous asset-bytes seam + `BrowserAssetIntegrity` manifest check (identity always;
   optional streaming wasm re-hash).
4. **Input guard in front of every user input** before any native call (256 KiB / depth 64 /
   JSON depth 64) — mandatory, see §7.
5. **UI flows:** (a) Cedar policy editor → `CedarEngine` validate/authorize directly, showing
   decision, cleanAllow vs policy errors, determining policies; (b) Dogwood editor →
   `DogwoodSharp` parse/validate/lower → `DogwoodSharp.CedarSharp` adapter authorize, showing
   the same decision semantics plus lowering hashes/diagnostics.

## 7. Remaining limitations

- **Upstream Cedar stack exhaustion on deep input is real and unmitigated upstream**
  (`FEAS02-UPSTREAM-STACK-EXHAUSTION.md`): without the guard, a ~1 KB crafted policy kills
  the browser tab (and a server process on a default thread stack). The playground guard is
  minimal and not a comprehensive DoS defense.
- **First-load payload:** ~3.8 MB brotli wasm (~5.4 MB whole app compressed). Fine on
  broadband with caching; noticeable on slow links. The combined wasm is 2.36× the
  cedar-only app because the dogwood bridge staticlib is 67 MB.
- **Integrity re-hash cost:** full in-browser SHA-256 of the 21.4 MB wasm + second fetch
  ≈ 1.8 s; use identity checks + CDN integrity or a streaming hash.
- **Tested platforms:** Chrome 158 headless only, over loopback, against local static
  servers. Firefox/Safari/Edge and real remote hosting (e.g. GitHub Pages CDN) are
  **untested**. .NET browser-wasm supports them, but this commission does not claim it.
- Benign `rust_eh_personality` signature-mismatch warning when linking the two Rust
  staticlibs together.
- Browser eval is ~5× slower than native per call (still sub-2 ms) — fine for a playground.

## 8. Complexity estimate

- Experimental library diffs: ~3 small FEAS02-marked changes per managed lib (browser branch
  in `NativeBridge.cs`, new `BrowserAssetIntegrity.cs`, csproj target); adapter: one
  reference swap. Contained and reviewable.
- App: standard Blazor WASM template + 2 `NativeFileReference` + 6 `EmccExportedFunction`
  + ~60-line host prefetch seam + ~120-line input guard + shared scenario.
- Pipeline: 2 pinned cargo builds + 1 `dotnet publish` + one manifest-writer script.
  Productionizing (upstreaming the browser branch or maintaining forks, real UI, CDN
  deployment) is on the order of **days, not weeks**.

## 9. Qualifications attached to disposition B

1. The input guard (or an equivalent upstream fix) is **mandatory** in any browser-only
   playground — see `FEAS02-UPSTREAM-STACK-EXHAUSTION.md`.
2. First load ≈ 5.4 MB compressed; integrity re-hash of the wasm should be skipped or
   streamed in production.
3. Evidence is Chrome-158-headless + loopback only; other browsers and real CDN hosting are
   untested; nothing was deployed publicly.
4. Two pinned Rust toolchains must be kept (no single-toolchain build without falsifying
   compiler provenance).

## Evidence map (all under `logs/`, RESEARCH-01 entries unchanged)

`feas02-native-build-4.log`, `feas02-native-run-2.log` (native baseline) ·
`feas02-f2-dogwood-on-194.log`, `feas02-f2-cedar-on-1991.log` (F2) ·
`feas02-app-publish-3..7.log` (combined publishes) ·
`feas02-integrity-manifest-{1..3}.log` ·
`feas02-browser-root-full.log`, `feas02-browser-subpath-1.log`,
`feas02-browser-subpath-compressed.log`, `feas02-browser-identity-1.log`,
`feas02-browser-rawdeep-500.log` (browser runs) ·
`feas02-diff-1.log`, `feas02-diff-subpath.log`, `feas02-diff-identity.log` (ALL MATCH) ·
`feas02-serve-root.log`, `feas02-serve-subpath.log`.
Reproduction: `feas02/README.md`. Native results JSON: `D:\temp\feas02-native-results.json`.
