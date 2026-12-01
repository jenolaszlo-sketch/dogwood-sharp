# Maintenance mode — DogwoodSharp 0.1.0-preview.1

**Status**: active. Declared by `DOGWOOD-SHARP-CONSOLIDATION-01` on 2026-12-01.

## 1. Publication completed

`DogwoodSharp 0.1.0-preview.1` is published and independently verified:

| Package | Version | Public identity |
|---|---|---|
| `DogwoodSharp` | `0.1.0-preview.1` | repository-signed, SHA-256 `8a67834cdd6e1637e373cbe21a42feee68c85c9504b104335a8a170655939ca0` |
| `DogwoodSharp.CedarSharp` | `0.1.0-experimental.1` | repository-signed, SHA-256 `c702c0d8e4e5ef66cb7188a14f2ae813a0cf8cb24ffe5cee9be51e49d05341fe` |

Both symbol packages are published and verified byte-identical to the accepted
artifacts. Public URLs:

- `https://www.nuget.org/packages/DogwoodSharp/0.1.0-preview.1`
- `https://www.nuget.org/packages/DogwoodSharp.CedarSharp/0.1.0-experimental.1`

Release identity: tag `v0.1.0-preview.1` (annotated, `ab81728c…`) against
accepted product source `58b0a3332391d85cdf19fd7b794d79516d2ecdfe`; GitHub
release `464696215` (prerelease).

Publication findings `RESUME-F01` through `RESUME-F04` are closed. The
publication workstream is concluded; its evidence, scripts, workflow, inventory,
authorization and durable journal history are preserved unchanged.

## 2. What maintenance mode permits

Only separately authorized:

- defect correction;
- security remediation;
- compatibility maintenance.

## 3. What maintenance mode does not authorize

- speculative enhancements;
- architectural redesign;
- dependency upgrades;
- new versions;
- automatic releases or publication of any kind.

Future product development requires explicit owner reactivation. The future
`CEDAR-DOGWOOD-WASM-PLAYGROUND-01` workstream is separate and does not
implicitly reactivate core library development.

## 4. Retained qualifications

The product qualifications in
[`docs/release-notes/v0.1.0-preview.1.md`](release-notes/v0.1.0-preview.1.md)
and the D3 closure evidence remain in force:

- external CedarSharp native provenance is verified by immutable hashes only; the
  declared manifest `sourceCommit` is not recoverable and no reproduction claim
  is made;
- Windows native builds can differ only in embedded PE/debug timestamps and the
  PDB GUID — the exact release-candidate SHA-256 is the binding identity;
- `DogwoodSharp.CedarSharp` is experimental and not part of the stable contract;
- `scripts/publication/` and `.github/workflows/publish.yml` remain refusal-style
  publication controls and must not be weakened;
- only the documented platform/RID/framework matrix is supported.

No production-readiness claim beyond the demonstrated evidence is made.

## 5. Evidence and recoverability

Sealed consolidation evidence:
`docs/reviews/dogwood-sharp-consolidation-01/`. Publication evidence:
`docs/reviews/dogwood-sharp-pub-resume-01-r3/`, `-r4/`, `-r5/` and the earlier
`dogwood-sharp-pub-*` and `d3-*` packages. Durable publication journal: branch
`publication-state` (30 records, final `sequence-completed`).