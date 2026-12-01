# Source Identities

Canonical repositories were **read-only** for this research. All writes went to
`C:\Users\Laszlos\source\repos\CedarDogwoodWasmResearch-01` and `D:\temp`.
No branches or worktrees were created in either canonical repo (verified with
`git worktree list` at the end).

## CedarSharp — canonical

- Path: `C:\Users\Laszlos\source\repos\CedarSharp`
- HEAD: `a25181d17603381e42adde60613f7a49d5309a2b` ("Clarify CedarSharp usage and organize documentation"), branch `main`
- Remote: `https://github.com/jenolaszlo-sketch/cedar-sharp.git`
- Status at end of research (identical to status at start):
  - `M docs/verification.md`
  - `M src/CedarSharp/CedarText.cs` (file mtime 2026-10-01, predates this research)
  - `M tests/CedarSharp.Tests/Program.cs`
  - These are pre-existing user modifications; this research did not touch them.
- Native manifest `native/staging/win-x64/native/cedarsharp-native.json` records
  `sourceCommit 324d3c09fc94ab91464ec340eb81e4b167deb6f5`, which is **not present**
  in the local clone (`git cat-file` fails) — noted as an observation about the
  local clone, not a modification.

## DogwoodSharp — canonical

- Path: `D:\projects\dogwood-sharp`
- HEAD: `298dfd56da8f88405b16ecb67a68d021d0dce610` ("DOGWOOD-SHARP-PUB-FINAL-01-R5: …"), branch `main` — unchanged from start.
- Remote: `https://github.com/jenolaszlo-sketch/dogwood-sharp.git`
- Status: untracked `artifacts-downloaded/`, `console.log`, `dispatch.json`,
  `lifecycle-corrected-reference.json`, `observations-corrected-reference.json`
  (present at start). During the research window, additional local modifications
  appeared in `.github/workflows/publish.yml`, `docs/reviews/.../publication-workflow.lock.json`,
  `scripts/publication/*.ps1` (file mtimes 2026-12-01 00:13–00:30). **No command
  issued by this research wrote to this repository** (only reads: `Get-Content`,
  `git log/status/worktree list`, and `Copy-Item` *from* it into the research
  package). These changes are consistent with a concurrently running publication
  workflow by the owner; flagged here for owner awareness, not attributed to this research.
- Pre-existing linked worktrees (not created here): `C:/Windows/Temp/opencode/d3-qual-01-q1`,
  `D:/dogwood-sharp-qual-r1-work/baseline-tree`, `D:/dogwood-sharp-qual-r2-work/baseline-tree`,
  `D:/q3-independent`.

## Experimental copies used for the wasm builds

- `CedarDogwoodWasmResearch-01/cedar-native` — copy of `CedarSharp/native`; only
  change: `crate-type = ["staticlib"]` (canonical keeps `cdylib,rlib`), plus a
  clearly-marked RESEARCH-ONLY `cedarsharp_research_panic_v1` export added to
  verify `catch_unwind` on wasm. Built with `cargo +1.94.0 build --release --target
  wasm32-unknown-emscripten --locked` → `D:\temp\cdw-cedar-target\...\libcedarsharp_native.a` (14,364,498 B).
- `CedarDogwoodWasmResearch-01/dogwood-native` — copy of `dogwood-sharp/native/dogwoodsharp-bridge`;
  only change: `crate-type = ["staticlib"]` plus RESEARCH-ONLY
  `dogwoodsharp_research_panic_v1`. Built with `cargo +1.99.1 … --locked` →
  `D:\temp\cdw-dogwood-target\...\libdogwoodsharp_bridge.a` (67,276,170 B).
