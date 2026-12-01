# DOGWOOD-SHARP-PUB-RESUME-01-R4 — Status

Date: 2026-12-01
Commission: `DOGWOOD-SHARP-PUB-RESUME-01`

## Verified state

| Operation | Artifact | State |
|---:|---|---|
| 1 | `DogwoodSharp.0.1.0-preview.1.nupkg` | published, repository-signed, payload-matching (`8a67834c…`) |
| 2 | `DogwoodSharp.0.1.0-preview.1.snupkg` | symbols available and verified (2/2) |
| 3 | `DogwoodSharp.CedarSharp.0.1.0-experimental.1.nupkg` | published, repository-signed, payload-matching (`c702c0d8…`) |
| 4 | `DogwoodSharp.CedarSharp.0.1.0-experimental.1.snupkg` | accepted; net8.0 symbol PDB absent; durable manual gate |

## Identities

| Identity | Value |
|---|---|
| Product source | `58b0a3332391d85cdf19fd7b794d79516d2ecdfe` |
| Publication implementation commit | `dcbf9e7ba46958315f4c9082ca478027381cae2e` |
| Evidence commit | `026511d545f826982dbb74e94bb4aeb6e30e409a` |
| Production continuation run | `46608783713` (failure: incomplete publication state) |
| Pre-production dry run | `46608619220` (success) |
| Durable journal branch / blob | `publication-state` / `e80abc0c7f4b2d9ef29f1b763702ae1129e02186` (24 records) |
| Owner authorization | `DOGWOOD-SHARP-PUB-PREP-01-PUBLICATION-1` |

Findings: `RESUME-F01` corrected and verified; `RESUME-F02` resolved through the
owner-authorized append-only journal transition and verified; `RESUME-F03` open
(publication incomplete); `RESUME-F04` open — see `BLOCKER-REPORT.md`.

Evidence: `evidence/`. Prior sealed package:
`docs/reviews/dogwood-sharp-pub-resume-01-r3/`.