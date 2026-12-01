# DOGWOOD-SHARP-CONSOLIDATION-01 — Release and publication-journal verification

Date: 2026-12-01
Commission: `DOGWOOD-SHARP-CONSOLIDATION-01`

## 1. Release identity verification

| Item | Value | Verified |
|---|---|---|
| Annotated tag | `v0.1.0-preview.1`, tag object `ab81728c7fad09f58e0b4f4b1ae249e90926eb54` | local and remote (`git ls-remote`) |
| Tag target | `58b0a3332391d85cdf19fd7b794d79516d2ecdfe` (product source; tree `4c535ac8640ec5a1086d0956017e80b63850ef98`) | `git rev-list -n 1`, and from the independent remote clone |
| Tag type | annotated tag object (dereferences to the product-source commit, not to an evidence commit) | `git cat-file -t` |
| GitHub release | ID `464696215`, title `DogwoodSharp 0.1.0-preview.1`, prerelease, not draft, published `2026-12-01T11:48:55Z` | `gh release view` |
| Release URL | `https://github.com/jenolaszlo-sketch/dogwood-sharp/releases/tag/v0.1.0-preview.1` | `gh release view` |
| Release notes | `docs/release-notes/v0.1.0-preview.1.md` (published body) | release body present, 7 173 bytes |

No tag or release was created, moved or re-created by this commission.

## 2. Publication journal verification

| Item | Value |
|---|---|
| Branch | `publication-state` (remote, retained) |
| Final blob | `e5cb91d64fee9971d50001fe939c39ad95fe78b2` |
| Records | 30 |
| Final event | `sequence-completed` / `published-and-verified-matching` |
| Final detail | all four operations `published-and-verified-matching` / `symbols-available-and-verified`, run `46632934569` |

Record boundaries established earlier and unchanged:

- records 1–21: original and continuation publication attempts (operations 1–4
  transports in runs `46470311362` and `46608783713`);
- records 25–30: the owner-authorized append-only manual-gate resolutions and
  the completing sequence in run `46632934569`.

No journal record was rewritten, truncated or deleted. No publication workflow
was re-run by this commission.

## 3. Published artifact identities (unchanged, re-read from the sealed record)

| Artifact | Identity |
|---|---|
| Accepted upload, `DogwoodSharp.0.1.0-preview.1.nupkg` | SHA-256 `384e013a236bfcb9b761a92ff861f0df54b2e8a736a5f2c1fb778268307b1911` |
| Public (repository-signed) `DogwoodSharp 0.1.0-preview.1` | SHA-256 `8a67834cdd6e1637e373cbe21a42feee68c85c9504b104335a8a170655939ca0` |
| Public (repository-signed) `DogwoodSharp.CedarSharp 0.1.0-experimental.1` | SHA-256 `c702c0d8e4e5ef66cb7188a14f2ae813a0cf8cb24ffe5cee9be51e49d05341fe` |
| Symbol packages (accepted) | `e35ae30e…b563` (DogwoodSharp), `49cefe0d…03fd` (CedarSharp) |
| Symbol verification | all four PDBs retrievable and byte-identical (R5 evidence) |

The accepted upload artifacts are durably retained in the repository at
`docs/reviews/dogwood-sharp-pub-prep-01/artifacts/` (verified present in the
independent remote clone with exact sizes).