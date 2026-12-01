# DOGWOOD-SHARP-CONSOLIDATION-01 — Retained qualifications and residual material

Date: 2026-12-01
Commission: `DOGWOOD-SHARP-CONSOLIDATION-01`

The repository itself reached the intended steady state: one canonical working
copy, `main` as the sole active development branch, no linked worktrees, no
stashes, a clean working tree, `main == origin/main`, and the authoritative
`publication-state` journal branch preserved complete.

The following residual material is retained with documented justification. None
of it is a repository-state defect; none of it blocks maintenance mode.

## 1. WASM research is not remotely recoverable

`C:\Users\Laszlos\source\repos\CedarDogwoodWasmResearch-01` (7 407 files,
805 MB) has no version control and no remote; it is the only copy. It is
preserved in place, its authoritative content is hashed
(`evidence/wasm-research-integrity/`), and its documentation and logs are
additionally preserved inside this evidence package so that the authoritative
record is recoverable from the Git remote. See
`WASM-RESEARCH-PRESERVATION.md`. Placing it under version control is a
recommended first action for `CEDAR-DOGWOOD-WASM-PLAYGROUND-01`; it is not
performed here.

## 2. Local qualification scratch is retained, not deleted

`D:\dogwood-sharp-qual-r1-work` (1 079 MB), `D:\dogwood-sharp-qual-r2-work`
(529 MB), `D:\dogwood-sharp-qual-r2-f01-work` (1 916 MB), `D:\q3-work`,
`D:\temp\cdw-*`, `D:\temp\feas02-*` and the WASM publish-output directories are
outside any repository and their recoverability could not be established for
every file (they contain probe outputs and helper scripts with no remote copy).
They were retained rather than deleted. They do not affect repository state,
branches, worktrees or the release. A future cleanup commission may remove them
after a per-file recoverability review; deleting them here would have required a
significance determination this commission could not make safely.

## 3. Remote qualification-fixture branches are retained

Eight `origin/publication-state-qual-r1*` branches are retained because sealed
R1/FINAL-01 evidence packages reference them by name
(`evidence/preflight/remote-heads.txt`). They are qualification fixtures for the
journal-recovery negative controls, not obsolete development branches.

## 4. Related repositories left untouched

`C:\Users\Laszlos\source\repos\CedarSharp` (`cedar-sharp`) is on `main` with
three uncommitted modifications, and `D:\projects\bolt-sharp` is a separate
published product already in maintenance mode. Neither is DogwoodSharp
consolidation material; both were recorded and left unchanged.

## 5. No unresolved integrity issues

- Every sealed evidence manifest verified byte-exactly (26/26, 7/7, 26/26).
- The release tag and GitHub release identities are unchanged and verified from
  an independent remote retrieval.
- The publication journal is complete and unmodified (30 records, final
  `sequence-completed`).
- No unique material was lost; all removed local material is either recoverable
  from `origin/main` or preserved inside this evidence package.