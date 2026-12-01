# DOGWOOD-SHARP-CONSOLIDATION-01 — Remote recoverability verification

Date: 2026-12-01
Commission: `DOGWOOD-SHARP-CONSOLIDATION-01`

## 1. Method

An **independent temporary retrieval** was performed: a fresh
`git clone https://github.com/jenolaszlo-sketch/dogwood-sharp.git` into
`C:\Windows\Temp\opencode\consolidation-recoverability` (65.4 MB, 11 remote
branches, 1 tag). All verification below was executed against that clone's own
objects, never against the canonical working copy. The temporary clone was
removed after verification.

## 2. Results

| Verification | Result |
|---|---|
| Clone HEAD | `133d6d4b0e7952a136c1d44414bdc4ba954627e8` — identical to canonical `main` |
| `origin/main` in clone | `133d6d4b0e7952a136c1d44414bdc4ba954627e8` — identical |
| Tag `v0.1.0-preview.1` | present, annotated, target `58b0a3332391d85cdf19fd7b794d79516d2ecdfe` |
| `publication-state` journal | present, 30 records, final `sequence-completed` / `published-and-verified-matching` |
| Evidence packages | all 14 `dogwood-sharp-pub-*` packages present under `docs/reviews/` |
| Sealed manifests R3/R4/R5 | 26/26, 7/7, 26/26 verified byte-exactly against clone blobs |
| Accepted artifacts | all four present with exact sizes (18 772 211 / 26 896 / 53 207 / 23 593) |
| Publication infrastructure | `scripts/publication/` (14 scripts) and `.github/workflows/publish.yml` present |
| Product source (tagged commit) | reachable in the clone; `research/` prototypes present |
| D3 evidence | `docs/reviews/d3-*` packages present |

## 3. Recoverability of removed local material

| Removed item | Recoverable from |
|---|---|
| Worktree registrations (3) | repository metadata only; each worktree HEAD is an ancestor of `origin/main` (verified by `git merge-base --is-ancestor`, 0 unique commits) |
| `q3-independent` uncommitted modifications | preserved in this evidence package (`evidence/q3-independent-unique-material/`: full patch `uncommitted-changes.patch`, 42 678 bytes, plus byte copies of all 5 modified files) |
| `q3-independent/r5r3-work` (2.64 GB) | reproducible build scratch; authoritative results sealed in `origin/main` under `docs/reviews/d3-close-release-prep-01/evidence/manifest-verification/` |
| 7 untracked working-tree leftovers | preserved in `evidence/working-tree-leftovers/` (byte-exact copies, SHA-256 recorded in REPOSITORY-INVENTORY.md §6) |

## 4. Not remotely recoverable (preserved locally)

| Material | Location | Status |
|---|---|---|
| WASM research and FEAS-02 material | `C:\Users\Laszlos\source\repos\CedarDogwoodWasmResearch-01` | local-only, preserved, integrity recorded (WASM-RESEARCH-PRESERVATION.md); authoritative documents and logs additionally preserved in this evidence package |
| Local qualification scratch (`D:\dogwood-sharp-qual-*`, `D:\q3-work`, `D:\temp\cdw-*`, `D:\temp\feas02-*`, publish outputs) | `D:\` scratch directories | retained; not repository state; documented in REPOSITORY-INVENTORY.md §5 |

## 5. Unrelated repositories

No repository other than `D:\projects\dogwood-sharp` was modified. Related
repositories (`cedar-sharp`, `bolt-sharp`) were read at most for inventory
purposes.