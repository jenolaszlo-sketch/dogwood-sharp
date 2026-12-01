# DOGWOOD-SHARP-CONSOLIDATION-01 — Branch and worktree disposition record

Date: 2026-12-01
Commission: `DOGWOOD-SHARP-CONSOLIDATION-01`

## 1. Worktree disposition

Every worktree was inspected for commit inventory, uncommitted modifications and
untracked content before any removal.

| Worktree | Commit inventory | Modifications | Unique material | Disposition |
|---|---|---|---|---|
| `D:/projects/dogwood-sharp` (`main`) | canonical | none | — | **Retained** — the single canonical working copy |
| `C:/Windows/Temp/opencode/d3-qual-01-q1` | `ee870e9`, an ancestor of `origin/main` (`git merge-base --is-ancestor` = true; 0 unique commits) | directory no longer exists | none | **Removed** — stale registration pruned with `git worktree prune -v` |
| `D:/dogwood-sharp-qual-r1-work/baseline-tree` | `141f85e`, an ancestor of `origin/main` | none (clean) | none | **Removed** — `git worktree remove` |
| `D:/dogwood-sharp-qual-r2-work/baseline-tree` | `141f85e`, an ancestor of `origin/main` | none (clean) | none | **Removed** — `git worktree remove` |
| `D:/q3-independent` | `aa31995`, an ancestor of `origin/main` | 5 modified files | uncommitted modifications (experimental dependency updates) — **preserved**: full diff patch and byte copies in `evidence/q3-independent-unique-material/` | **Removed** — `git worktree remove --force` after preservation |

The `q3-independent` removed content was: uncommitted changes to
`native/dogwoodsharp-bridge/Cargo.lock`, `native/dogwoodsharp-bridge/Cargo.toml`,
`scripts/build-oracle.sh`, `src/DogwoodSharp.CedarSharp/packages.lock.json`,
`src/DogwoodSharp/packages.lock.json` (a dependency-update experiment: crate
version bumps and removal of the pinned `dogwood-language` / `dogwood-syntax` git
sources, i.e. not the accepted release identity), plus the untracked
`r5r3-work/` directory (5 036 files, 2.64 GB of Rust/build scratch whose
authoritative results are sealed in `origin/main` under
`docs/reviews/d3-close-release-prep-01/evidence/manifest-verification/`).

## 2. Branch disposition

| Branch | Type | Disposition |
|---|---|---|
| `main` (local and remote) | active development | **Retained** — sole active development branch |
| `publication-state` (remote) | authoritative operational journal | **Retained** — explicit exception to the main-only policy; complete history and the final `sequence-completed` record preserved |
| `publication-state-qual-r1` | qualification fixture | **Retained** — referenced by sealed evidence (`dogwood-sharp-pub-final-01*/evidence/preflight/remote-heads.txt`); deleting it would make those references unresolvable |
| `publication-state-qual-r1-20261128133028` | timestamped qualification fixture snapshot | **Retained** (same reason) |
| `publication-state-qual-r1-corrupt` | negative-control journal fixture | **Retained** (same reason) |
| `publication-state-qual-r1-corrupt-20261128133028` | timestamped fixture snapshot | **Retained** (same reason) |
| `publication-state-qual-r1-rollback` | negative-control journal fixture | **Retained** (same reason) |
| `publication-state-qual-r1-rollback-20261128133028` | timestamped fixture snapshot | **Retained** (same reason) |
| `publication-state-qual-r1-truncated` | negative-control journal fixture | **Retained** (same reason) |
| `publication-state-qual-r1-truncated-20261128133028` | timestamped fixture snapshot | **Retained** (same reason) |

No local branch, remote branch or tag was created, deleted, renamed or
force-updated by this commission.

## 3. Stashes

None existed before consolidation; none exist after. No stash was created.

## 4. Methods

- Worktree removals used `git worktree remove` / `git worktree remove --force`
  after preservation, never `rm -rf` on repository-managed metadata.
- No history rewriting, no force-push, no tag or release recreation.
- Unrelated repositories were read at most (branch/remote/status listing) and
  never modified.