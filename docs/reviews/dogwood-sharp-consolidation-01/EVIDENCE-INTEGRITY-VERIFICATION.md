# DOGWOOD-SHARP-CONSOLIDATION-01 — Evidence integrity verification

Date: 2026-12-01
Commission: `DOGWOOD-SHARP-CONSOLIDATION-01`

## 1. Method

Each sealed evidence package was verified by reading the committed blobs from
`origin/main` (byte-exact `git cat-file blob` extraction, hashed with SHA-256)
and comparing every manifest entry. This avoids checkout line-ending conversion,
which differs between the working tree (CRLF) and the repository blobs (LF).

## 2. Results — accepted publication evidence

| Package | Manifest entries | Verified in canonical repository | Verified in independent remote clone |
|---|---|---|---|
| `docs/reviews/dogwood-sharp-pub-resume-01-r3` | 26 | 26/26 | 26/26 |
| `docs/reviews/dogwood-sharp-pub-resume-01-r4` | 7 | 7/7 | 7/7 |
| `docs/reviews/dogwood-sharp-pub-resume-01-r5` | 26 | 26/26 | 26/26 |

## 3. Earlier authoritative evidence (present and recoverable)

All referenced packages are present in `origin/main` and retrievable in the
independent clone:

- `dogwood-sharp-pub-prep-01` (publication infrastructure, inventory, owner
  authorization, accepted artifacts, scripts, workflows);
- `dogwood-sharp-pub-remed-01`, `-r1`, `-r2`, `-r2-f01`;
- `dogwood-sharp-pub-final-01`, `-r1`, `-r3`, `-r4`, `-r5`;
- `dogwood-sharp-pub-resume-01` and the R3/R4/R5 packages above;
- `d3-close-release-prep-01`, `d3-impl-01*`, `d3-qualification-01*`,
  `d3-q3-remed-01`, `d3-e1-qualification-01`, `d3-prep-01` and the remaining D3
  evidence packages (full listing in the independent clone under
  `docs/reviews/`).

The publication infrastructure is preserved as a reusable engineering asset:
`scripts/publication/*` (14 scripts), `.github/workflows/publish.yml`, the
publication authorization and inventory records, and the qualified test suites
(`scripts/publication/tests/`).

## 4. Publication-state branch integrity

The durable journal is preserved complete and unmodified on the
`publication-state` branch (30 records, final `sequence-completed`; verified in
both the canonical repository and the independent clone).

## 5. No evidence was deleted or modified

This commission created one new evidence package
(`dogwood-sharp-consolidation-01`) and made documentation changes only. No
sealed package, manifest, artifact, script, workflow or journal record was
edited.