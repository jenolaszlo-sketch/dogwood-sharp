# DOGWOOD-SHARP-PUB-RESUME-01-R5 — CedarSharp symbol recovery and release completion

Date: 2026-12-01
Commission: `DOGWOOD-SHARP-PUB-RESUME-01`

## 1. Pre-flight verification

R3 and R4 sealed evidence manifests verify byte-exactly against the committed
blobs (26/26 and 7/7). Canonical `main` and `origin/main` agreed at
`b9f005d08a0e2efbcb696fe9c11364994fa2e330`. The remote publication journal on
branch `publication-state` was intact at blob
`e80abc0c7f4b2d9ef29f1b763702ae1129e02186` (24 records). No tag and no GitHub
release existed.

## 2. Independent public package download

Downloaded from the NuGet v3 flat container:

| Package | Bytes | SHA-256 |
|---|---|---|
| `DogwoodSharp.0.1.0-preview.1.nupkg` | 18 785 293 | `8a67834cdd6e1637e373cbe21a42feee68c85c9504b104335a8a170655939ca0` |
| `DogwoodSharp.CedarSharp.0.1.0-experimental.1.nupkg` | 66 289 | `c702c0d8e4e5ef66cb7188a14f2ae813a0cf8cb24ffe5cee9be51e49d05341fe` |

Both match the repository-signed public package identities observed by the
qualified reconciliation. The upload artifacts are not byte-equal to the public
packages because NuGet.org applies its repository signature.

## 3. Symbol identity derived from the published assemblies

For each published assembly the PE CodeView debug entry and the PDB-checksum
entry were parsed directly (`scripts/publication/PublicationArchive.ps1`
semantics):

| Assembly (published) | CodeView GUID | Embedded PDB checksum (SHA-256) | Sealed PDB GUID | Sealed PDB checksum | Sealed PDB SHA-256 | Symbol key |
|---|---|---|---|---|---|---|
| `lib/net10.0/DogwoodSharp.CedarSharp.dll` | `81AEB2DE8F9846669B12B2968C31A176` | `deb2ae81…172ab2b` | identical | identical | `f01b81d6…95b9` (18 752 B) | `81AEB2DE8F9846669B12B2968C31A176ffffffff` |
| `lib/net8.0/DogwoodSharp.CedarSharp.dll` | `AAB34EC1682D4A44B1B5B8497C44187A` | `c14eb3aa…1a9a550` | identical | identical | `4ab913b2…1981` (18 476 B) | `AAB34EC1682D4A44B1B5B8497C44187Affffffff` |

Every published assembly identity, embedded checksum and symbol key is identical
to the identity derived from the accepted symbol package. The accepted symbol
artifact is therefore exactly the symbol the published binaries require. Raw
evidence: `evidence/identity/published-dll-derived-identities.json`,
`evidence/artifact/cedar-snupkg-pdb-hashes.txt`.

## 4. Symbol service probes

With `SymbolChecksum: SHA256:<checksum>` headers, across three rounds 30 seconds
apart, all four keys returned HTTP 200 with the exact expected byte lengths,
including the previously absent CedarSharp net8.0 PDB. The DogwoodSharp keys are
retained as positive controls. Evidence:
`evidence/symbol-probes/symbol-server-probes.txt`.

Downloaded PDBs are byte-identical to the accepted symbol package entries:

| PDB | Length | SHA-256 |
|---|---|---|
| CedarSharp net8.0 | 18 476 | `4ab913b2f208f72578be593210a5a370f67dad6de12c8c19d4242e2d66de1981` |
| CedarSharp net10.0 | 18 752 | `f01b81d69360125f88a0b160a551ca46797bf7689f87813d7fd2519c776995b9` |

## 5. Gate resolution and completion

The owner authorization
`DOGWOOD-SHARP-PUB-PREP-01-PUBLICATION-1` was extended with an explicit
operation 4 manual-gate resolution entry. The workflow resolves every
owner-authorized gate in one pass, each under the full verification contract.

Production run `46632934569` (commit `4247a0128f383c6210a1ef7d580f1e172827e34c`,
deployment approval `8193679480`):

| Step | Result |
|---|---|
| Resolve manual gates | order 1 no-op (`published-matching`); order 4 resolved (`symbols-available-and-verified`) |
| Resume operations | 1 verified, 2 verified, 3 verified, 4 verified |
| Transport | none — no upload lines in the run log |
| Completion | `PUBLICATION_SEQUENCE=COMPLETE`, record hash `bd6f5d26efcf5205592ccf363549815d151d56a35dee95d7041efc760b76679b` |

Journal records appended (append-only; history unchanged):

| Sequence | Event | Subject |
|---:|---|---|
| 25 | `manual-reconciliation-resolved` | CedarSharp symbols |
| 26 | `symbols-verified` | CedarSharp symbols |
| 27–29 | `reconciliation-observed`, `symbols-verified` | DogwoodSharp symbols |
| 30 | `sequence-completed` | all four operations verified |

Journal after completion: blob `e5cb91d64fee9971d50001fe939c39ad95fe78b2`, 30
records. Snapshot: `evidence/production/publication-state-journal.jsonl`.

## 6. Regression controls before dispatch

| Suite | Result |
|---|---|
| Publication resume controls | 13/13 |
| Publication recovery controls | 21/21 |
| Symbol recovery controls | 27/27 |
| Workflow input safety | 21/21 |
| Workflow revision lock | verified |
| Hosted pre-production dry run | `46632749801` success |

## 7. Final independent verification

Fresh full reconciliation of all four operations returned `no-conflict` with
both packages `published-matching` (repository signature verified, payload
matching) and both symbol packages `symbols-available-and-verified` (2/2).
Evidence: `evidence/reconciliation/final-reconciliation.json`.