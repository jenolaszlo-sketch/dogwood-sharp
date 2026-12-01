# DOGWOOD-SHARP-PUB-RESUME-01-R5 — Final findings register

Date: 2026-12-01
Commission: `DOGWOOD-SHARP-PUB-RESUME-01`

## 1. Findings resolved and closed

| Finding | Resolution |
|---|---|
| `RESUME-F01` — escalation preceded public reconciliation | Corrected implementation `3ebbaf8ee2b75edab8a6fb1f144943918fb5b39c`; published-visible operations verified before escalation in runs `46608783713` and `46632934569` |
| `RESUME-F02` — operation 1 durable manual gate | Resolved through owner-authorized append-only journal transition (sequential records 7–8, run `46608783713`); operation 1 was not reuploaded |
| `RESUME-F03` — publication remains incomplete | Closed: all four operations are durably verified (`sequence-completed`, record 30, run `46632934569`) |
| `RESUME-F04` — CedarSharp partial-symbol manual gate | The net8.0 PDB became publicly available; identity independently derived from the published assembly matched the accepted artifact byte-for-byte; gate resolved through owner-authorized append-only records 25–26 with no re-upload |

## 2. Findings open

None.

## 3. Material defect assessment

No material defect was found in the publication implementation. The R4 blocker
was an external symbol-service availability delay: the accepted CedarSharp
symbol package had been ingested and the net8.0 PDB later became retrievable.
The partial-availability handling — recording
`symbol-state-requires-manual-reconciliation` and blocking any automatic
re-upload — behaved as qualified.

## 4. Prohibition compliance

- No package or symbol re-upload: the completing run performed no transport
  (no `attempt-initiated`/`upload-accepted` records after record 21; the resume
  log contains no `TRANSPORT=` lines).
- No rebuild, repack, version increment or artifact substitution: the accepted
  artifact SHA-256 values are unchanged and re-verified on every run.
- No verification weakening: repository-signature verification, payload
  equivalence, PDB identity cross-binding and completion checks were all
  enforced.
- No journal rewriting: all 24 pre-existing records are unchanged; records
  25–30 were appended.
- No new branches or worktrees: work continued on `main` and the existing
  `publication-state` journal branch.
- No speculative implementation changes: the only code change authorized by
  the R5 condition was resolving every owner-authorized gate (instead of a
  hardcoded order) and recording the per-operation authorization reason.