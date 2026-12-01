# DOGWOOD-SHARP-CONSOLIDATION-01 — Cleanup and preservation action ledger

Date: 2026-12-01
Commission: `DOGWOOD-SHARP-CONSOLIDATION-01`

Every action below is bounded and individually verifiable from repository state.
Destructive actions were taken only after the corresponding preservation or
recoverability proof.

| # | Action | Type | Preservation / recoverability basis | Result |
|---|---|---|---|---|
| 1 | Re-established the R5 baseline (main, tag, release, journal, three evidence manifests) | verification | `BEFORE-AFTER-STATE.md` §1 — all identities matched | no discrepancy |
| 2 | Inventoried worktrees, branches, stashes, remotes, untracked files and related directories | inventory | `REPOSITORY-INVENTORY.md`, `evidence/state-dumps/before-state.txt` | complete |
| 3 | Pruned the stale `C:/Windows/Temp/opencode/d3-qual-01-q1` worktree registration | cleanup | its commit `ee870e9` is an ancestor of `origin/main`; the directory no longer existed | registration removed |
| 4 | Removed `D:/dogwood-sharp-qual-r1-work/baseline-tree` | cleanup | clean tree; HEAD `141f85e` is an ancestor of `origin/main` | removed |
| 5 | Removed `D:/dogwood-sharp-qual-r2-work/baseline-tree` | cleanup | clean tree; HEAD `141f85e` is an ancestor of `origin/main` | removed |
| 6 | Preserved the `q3-independent` uncommitted modifications (patch + 5 byte copies) | preservation | — | `evidence/q3-independent-unique-material/` |
| 7 | Removed `D:/q3-independent` worktree | cleanup | unique material preserved at #6; `r5r3-work` is reproducible build scratch with authoritative results sealed in `origin/main` | removed |
| 8 | Preserved the 7 untracked working-tree leftovers | preservation | not byte-identical to any `origin/main` blob (checked all 85 candidate blobs) | `evidence/working-tree-leftovers/` |
| 9 | Removed those 7 items from the working tree | cleanup | preserved at #8 | working tree clean |
| 10 | Recorded WASM research integrity (275 hashed files) | preservation | `evidence/wasm-research-integrity/wasm-research-integrity.txt` | complete |
| 11 | Preserved WASM authoritative documents and logs (106 files) | preservation | `evidence/wasm-research-preservation/` | complete |
| 12 | Performed the independent remote clone verification | verification | `REMOTE-RECOVERABILITY-VERIFICATION.md` | all required material recoverable |
| 13 | Removed the temporary verification clone | cleanup | verification complete at #12 | removed |
| 14 | Retained all remote branches and the `publication-state` journal branch unchanged | retention | referenced by sealed evidence; journal is authoritative operational state | unchanged |
| 15 | Added maintenance-mode documentation | documentation | commission §8 | `docs/MAINTENANCE-MODE.md`, roadmap update |
| 16 | Created and sealed this evidence package | documentation | commission §11 | `manifest.sha256` |

## Actions deliberately not taken

- No branch, tag or release was created, deleted, moved or re-created.
- No journal record was rewritten, truncated or deleted.
- No publication workflow was re-run.
- No remote branch was deleted (all retained, including the eight
  `publication-state-qual-r1*` qualification fixtures referenced by sealed
  evidence).
- No unrelated repository was modified.
- No package, symbol or source rebuild/repack/version increment occurred.
- Local qualification scratch on `D:\` was retained rather than deleted, because
  its recoverability could not be established for every file (see
  RETAINED-QUALIFICATIONS.md).