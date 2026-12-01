# DOGWOOD-SHARP-CONSOLIDATION-01 — Maintenance-mode declaration

Date: 2026-12-01
Commission: `DOGWOOD-SHARP-CONSOLIDATION-01`

This document is the maintenance-mode declaration required by commission §8. The
authoritative copy is `docs/MAINTENANCE-MODE.md`; this package copy is evidence.

## Declaration

`DogwoodSharp 0.1.0-preview.1` is published and verified. Publication findings
`RESUME-F01` through `RESUME-F04` are closed. The publication workstream
(`DOGWOOD-SHARP-PUB-PREP-01`, `-REMED-01`, `-FINAL-01`, `-RESUME-01`) is
concluded. The repository is in **maintenance mode**.

Maintenance mode permits only separately authorized defect correction, security
remediation and compatibility maintenance. It does not authorize speculative
enhancements, architectural redesign, dependency upgrades, new versions or
automatic releases. Future product development requires explicit owner
reactivation.

The future `CEDAR-DOGWOOD-WASM-PLAYGROUND-01` workstream is separate and does
not implicitly reactivate core library development.

## Accepted identities

| Item | Value |
|---|---|
| Product source | `58b0a3332391d85cdf19fd7b794d79516d2ecdfe` |
| Canonical repository `main` at declaration | `133d6d4b0e7952a136c1d44414bdc4ba954627e8` |
| Release tag | `v0.1.0-preview.1` (annotated, `ab81728c7fad09f58e0b4f4b1ae249e90926eb54`) |
| GitHub release | `464696215`, prerelease, `https://github.com/jenolaszlo-sketch/dogwood-sharp/releases/tag/v0.1.0-preview.1` |
| Publication run | `46632934569` |
| Publication journal | branch `publication-state`, blob `e5cb91d64fee9971d50001fe939c39ad95fe78b2`, 30 records, `sequence-completed` |
| Published packages | `DogwoodSharp 0.1.0-preview.1` (`8a67834c…`), `DogwoodSharp.CedarSharp 0.1.0-experimental.1` (`c702c0d8…`) |
| Evidence packages | `dogwood-sharp-pub-resume-01-r3/r4/r5`, all earlier `dogwood-sharp-pub-*` and `d3-*` packages |

## Retained qualifications (unchanged)

The existing product qualifications remain in force and are not removed by
maintenance mode; see `docs/release-notes/v0.1.0-preview.1.md` and the D3
closure evidence:

1. **CedarSharp native provenance** — external `CedarSharp 1.0.0` package and
   native images verified by immutable hashes; the declared manifest
   `sourceCommit` is not recoverable and no reproduction claim is made.
2. **Windows native metadata** — same-source/same-lock Windows builds can differ
   in embedded PE/debug timestamps and PDB GUID; the exact release-candidate
   SHA-256 is the binding identity.
3. **Experimental adapter** — `DogwoodSharp.CedarSharp` is experimental, not
   part of the stable contract.
4. **Publication pipeline** — `publish.yml` remains a refusal-style gate; reuse
   requires an owner-authorized commission.
5. **Supported scope** — only the documented matrix (`win-x64`, `linux-x64`,
   `osx-arm64`; `net8.0`, `net10.0`) is claimed. No production-readiness claim
   beyond the demonstrated evidence is made.

No technical qualification was weakened, removed or extended by this commission.