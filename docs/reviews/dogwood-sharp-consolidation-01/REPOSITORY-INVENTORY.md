# DOGWOOD-SHARP-CONSOLIDATION-01 — Repository and workspace inventory

Date: 2026-12-01
Commission: `DOGWOOD-SHARP-CONSOLIDATION-01`

## 1. Affected repository (canonical)

| Attribute | Value |
|---|---|
| Path | `D:\projects\dogwood-sharp` |
| Git | yes (`.git`) |
| Remote | `origin` → `https://github.com/jenolaszlo-sketch/dogwood-sharp.git` |
| Local branch | `main` at `133d6d4b0e7952a136c1d44414bdc4ba954627e8` |
| Remote branch | `origin/main` at `133d6d4b0e7952a136c1d44414bdc4ba954627e8` |
| Working tree | clean (before consolidation) |
| Linked worktrees | 4 (see §3) |
| Stashes | none |
| Local branches | `main` only |
| Local tags | `v0.1.0-preview.1` |

## 2. Related repositories (inventoried, not modified)

| Path | Remote | State | Disposition |
|---|---|---|---|
| `C:\Users\Laszlos\source\repos\CedarSharp` | `jenolaszlo-sketch/cedar-sharp.git` | on `main`, 3 uncommitted modifications | Related product repository, outside this commission's consolidation authority. Recorded; **not modified**. Its uncommitted modifications are an observation for the owner, not DogwoodSharp consolidation material. |
| `D:\projects\bolt-sharp` | `jenolaszlo-sketch/bolt-sharp.git` | on `main`, clean, already consolidated into maintenance mode | Unrelated product repository. Read-only reference for the maintenance-mode pattern. **Not modified.** |
| `D:\projects\Andirit`, `D:\projects\Gagamba.HcsPoc`, `D:\projects\bolt-sharp-archives`, and all other `D:\` and `C:\Users\Laszlos\source\repos\` entries | various | not inspected beyond listing | Unrelated projects and shared tooling. **Not inspected, not modified.** |

## 3. Linked worktrees (before consolidation)

| Path | HEAD | Type | Modifications | Unique commits |
|---|---|---|---|---|
| `D:/projects/dogwood-sharp` | `133d6d4` `[main]` | canonical | none | — |
| `C:/Windows/Temp/opencode/d3-qual-01-q1` | `ee870e9` (detached) | prunable (directory absent) | n/a | none (ancestor of `origin/main`) |
| `D:/dogwood-sharp-qual-r1-work/baseline-tree` | `141f85e` (detached) | clean | none | none (ancestor of `origin/main`) |
| `D:/dogwood-sharp-qual-r2-work/baseline-tree` | `141f85e` (detached) | clean | none | none (ancestor of `origin/main`) |
| `D:/q3-independent` | `aa31995` (detached) | qualification working copy | 5 modified files; untracked `r5r3-work/` (2.64 GB) | none in commits (ancestor of `origin/main`); **uncommitted modifications were unique** and were preserved before removal |

## 4. Remotes and branches (before consolidation)

Remote branches (11 including `HEAD`):

- `origin/main`
- `origin/publication-state` — authoritative operational journal branch (retained)
- `origin/publication-state-qual-r1`, `-20261128133028`
- `origin/publication-state-qual-r1-corrupt`, `-20261128133028`
- `origin/publication-state-qual-r1-rollback`, `-20261128133028`
- `origin/publication-state-qual-r1-truncated`, `-20261128133028`

Stashes: none.

## 5. Local qualification and research directories (retained, documented)

| Path | Files | Size | Content |
|---|---|---|---|
| `D:\dogwood-sharp-qual-r1-work` | 2 230 | 1 079 MB | R1/REMED-01 qualification scratch, probe outputs and helper scripts |
| `D:\dogwood-sharp-qual-r2-work` | 1 635 | 529 MB | R2 qualification scratch and evidence helpers |
| `D:\dogwood-sharp-qual-r2-f01-work` | 4 830 | 1 916 MB | R2-F01/RESUME qualification scratch and evidence copies |
| `D:\q3-work` | (2 dirs) | — | `dogwood-patched`, `dogwood-pinned` qualification trees |
| `C:\Users\Laszlos\source\repos\CedarDogwoodWasmResearch-01` | 7 407 | 805 MB | WASM research and FEAS-02 material (see WASM-RESEARCH-PRESERVATION.md) |
| `D:\temp\wasmworkload`, `D:\temp\cdw-*`, `D:\temp\feas02-*`, `D:\temp\{cedar,dogwood,combined}-publish` | — | ~2 GB | WASM build scratch and publish outputs |
| `D:\nuget-packages` | local package cache | — | Contains `cedarsharp` (external dependency) cache entries |

These directories are not part of any git repository and do not affect repository state.
Their recoverability was not established for deletion; they are **retained** and documented
(see RETAINED-QUALIFICATIONS.md).

## 6. Untracked material in the canonical working copy (before consolidation)

| Path | Bytes | SHA-256 | Identity |
|---|---|---|---|
| `console.log` | 185 | `b9c4ff8ca11cb9fbdf092c9daf7b45b9964dcfdb313fd557286f0f731997fb58` | R5-R1 differential runner log (net10.0) |
| `dispatch.json` | 140 | `3ced2bc2eb76a601253f21aeebdb03898578e125e36af102f69a0681833ad4dd` | Cross-platform workflow dispatch record |
| `lifecycle-corrected-reference.json` | 12 529 | `d4a61334775a925884d126e05a7d5ae1ec08d3accbea6da455ead0735d24c246` | R5-R1 corrected reference (net10.0) |
| `observations-corrected-reference.json` | 330 399 | `96fcfb863f41ede88fa6a9d69e4f048c2c606bae8135f40766879e74bc7dbb3f` | R5-R1 corrected observations (net10.0) |
| `artifacts-downloaded/console.log` | 184 | `749174a568c090c48c45a5d1f229a6124b730a1683635272130f4ecc7d06485c` | R5-R1 differential runner log (net8.0) |
| `artifacts-downloaded/lifecycle-corrected-reference.json` | 12 511 | `d954a7b03869df46fa2b67653caa965808bdaf3926209b78db304e63c73972df` | R5-R1 corrected reference (net8.0) |
| `artifacts-downloaded/observations-corrected-reference.json` | 330 381 | `ddbda4a4aaa799137b2c15446342b2ed38fd3f8cd0ec89bb2b695288c8825b93` | R5-R1 corrected observations (net8.0) |

None of these seven files is byte-identical to any blob in `origin/main`; they are
unique local material. They were preserved into this evidence package
(`evidence/working-tree-leftovers/`) before removal from the working tree.

## 7. State dumps

Raw before/after state: `evidence/state-dumps/before-state.txt`,
`evidence/state-dumps/after-state.txt`.