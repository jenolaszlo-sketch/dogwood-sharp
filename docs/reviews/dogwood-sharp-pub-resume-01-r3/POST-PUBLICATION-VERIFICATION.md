# DOGWOOD-SHARP-PUB-RESUME-01-R3 — Post-publication verification

Date: 2026-12-01  
Commission: `DOGWOOD-SHARP-PUB-RESUME-01`

## 1. Status

Post-publication verification is partial:

- DogwoodSharp package: published and verified.
- DogwoodSharp symbols: published and verified.
- CedarSharp package: published and verified.
- CedarSharp symbols: incomplete; durable manual gate remains.

## 2. Package verification

### `DogwoodSharp 0.1.0-preview.1`

- public URL:
  `https://www.nuget.org/packages/DogwoodSharp/0.1.0-preview.1`
- package index: HTTP 200;
- nupkg container: HTTP 200;
- public package SHA-256:
  `8a67834cdd6e1637e373cbe21a42feee68c85c9504b104335a8a170655939ca0`;
- signature type: repository;
- repository signature verification: passed;
- payload equivalence: passed.

### `DogwoodSharp.CedarSharp 0.1.0-experimental.1`

- public URL:
  `https://www.nuget.org/packages/DogwoodSharp.CedarSharp/0.1.0-experimental.1`
- package index: HTTP 200;
- nupkg container: HTTP 200;
- public package SHA-256:
  `c702c0d8e4e5ef66cb7188a14f2ae813a0cf8cb24ffe5cee9be51e49d05341fe`;
- signature type: repository;
- repository signature verification: passed;
- payload equivalence: passed.

The repository-signed package hashes are not byte-equal to the uploaded artifacts
because NuGet.org applies its authorized repository signature. Verification used
signature-aware content equivalence and repository signature verification.

## 3. Symbol verification

### DogwoodSharp symbols

- expected PDBs: 2;
- available matching: 2;
- unavailable: 0;
- status: `symbols-available-and-verified`.

Evidence: `evidence/reconciliation/operation2-symbols-verified.json`.

### CedarSharp symbols

- expected PDBs: 2;
- available matching at gate time: 1;
- currently observed: 0;
- durable state: `symbol-indexing-pending` externally;
- durable journal state: `symbol-state-requires-manual-reconciliation`.

Evidence:
`evidence/reconciliation/operation4-symbol-indexing-pending.json`
and `evidence/production/publication-state-journal.jsonl`.

HTTP 403 alone is not treated as success or absence. The symbol state is
established from symbol-server responses and the durable journal.

## 4. Completion gate

The complete four-operation publication state is not satisfied because CedarSharp
symbols remain behind a manual-reconciliation gate. No release closure is valid
from this state.