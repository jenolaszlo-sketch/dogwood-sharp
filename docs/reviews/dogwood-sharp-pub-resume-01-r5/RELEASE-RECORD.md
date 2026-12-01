# DOGWOOD-SHARP-PUB-RESUME-01-R5 — Release record

Date: 2026-12-01
Commission: `DOGWOOD-SHARP-PUB-RESUME-01`

## 1. Release finalization status

Release finalization **completed**. A release tag and a GitHub release were
created against the accepted product source, after all four publication
operations were durably verified.

## 2. Release identity

| Identity | Value |
|---|---|
| Tag | `v0.1.0-preview.1` (annotated) |
| Tag object | `ab81728c7fad09f58e0b4f4b1ae249e90926eb54` |
| Tagged commit | `58b0a3332391d85cdf19fd7b794d79516d2ecdfe` |
| Tagged tree | `4c535ac8640ec5a1086d0956017e80b63850ef98` |
| GitHub release ID | `464696215` |
| Release URL | `https://github.com/jenolaszlo-sketch/dogwood-sharp/releases/tag/v0.1.0-preview.1` |
| Prerelease | `true` (matches the `-preview.1` version) |
| Published at | `2026-12-01T11:48:55Z` |
| Release notes | `docs/release-notes/v0.1.0-preview.1.md` as published in the release body |

No evidence-only commit is tagged: the tag dereferences to the product source
commit and to nothing else.

## 3. Published and verified components

| Operation | Component | Public identity | State |
|---|---|---|---|
| 1 | `DogwoodSharp 0.1.0-preview.1` package | SHA-256 `8a67834cdd6e1637e373cbe21a42feee68c85c9504b104335a8a170655939ca0` (repository-signed) | published, payload-matching, repository signature verified |
| 2 | DogwoodSharp `0.1.0-preview.1` symbols | 2/2 PDBs byte-identical to the accepted symbol package | available and verified |
| 3 | `DogwoodSharp.CedarSharp 0.1.0-experimental.1` package | SHA-256 `c702c0d8e4e5ef66cb7188a14f2ae813a0cf8cb24ffe5cee9be51e49d05341fe` (repository-signed) | published, payload-matching, repository signature verified |
| 4 | DogwoodSharp.CedarSharp `0.1.0-experimental.1` symbols | 2/2 PDBs byte-identical to the accepted symbol package | available and verified |

Public URLs:

- `https://www.nuget.org/packages/DogwoodSharp/0.1.0-preview.1`
- `https://www.nuget.org/packages/DogwoodSharp.CedarSharp/0.1.0-experimental.1`

## 4. Publication operations performed in the completing run

| Identity | Value |
|---|---|
| Completing run | `46632934569` (attempt 1) |
| Run commit | `4247a0128f383c6210a1ef7d580f1e172827e34c` |
| Verify job | `142591923593` (success) |
| Publish job | `142592247693` (success) |
| Deployment approval | `8193679480` |
| Pre-production dry run | `46632749801` (success) |
| Transports performed | none |
| Completion record | `PUBLICATION_SEQUENCE=COMPLETE`, journal record hash `bd6f5d26efcf5205592ccf363549815d151d56a35dee95d7041efc760b76679b` |

## 5. Verification of the release artifacts

- Fresh full reconciliation of all four operations: `no-conflict`; both packages
  `published-matching` with repository signature verification passed; both
  symbol packages `symbols-available-and-verified`.
- Both public packages re-downloaded from the NuGet v3 flat container with
  SHA-256 matching the repository-signed public identities.
- All four PDBs retrieved from the NuGet symbol server with HTTP 200 and the
  exact expected byte lengths; the CedarSharp PDBs are byte-identical to the
  accepted symbol package.
- Durable journal: 30 records, blob
  `e5cb91d64fee9971d50001fe939c39ad95fe78b2`, ending in `sequence-completed`.
- Git tag (local and remote) and GitHub release identities verified after
  creation.

## 6. Evidence

- `docs/reviews/dogwood-sharp-pub-resume-01-r3/` — sealed continuation evidence.
- `docs/reviews/dogwood-sharp-pub-resume-01-r4/` — sealed blocker investigation.
- `docs/reviews/dogwood-sharp-pub-resume-01-r5/` — symbol recovery, gate
  resolution, completion and release finalization evidence.