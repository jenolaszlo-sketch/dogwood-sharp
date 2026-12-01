# DOGWOOD-SHARP-PUB-RESUME-01 — Post-publication verification

Date: 2026-12-01  
Commission: `DOGWOOD-SHARP-PUB-RESUME-01`

## 1. Status

Publication is incomplete. Only operation 1 is publicly published. Operations
2–4 remain unpublished and the durable journal carries a manual gate for
operation 1.

## 2. DogwoodSharp package

Public URL:

`https://www.nuget.org/packages/DogwoodSharp/0.1.0-preview.1`

Observed:

- package index: HTTP 200;
- nupkg container: HTTP 200;
- reconciliation status: `published-matching`;
- public package has repository signature;
- repository signature verification: passed;
- payload equivalence: passed.

The downloaded package SHA-256 is
`8a67834cdd6e1637e373cbe21a42feee68c85c9504b104335a8a170655939ca0`, which differs
from the uploaded artifact because NuGet.org applies its authorized repository
signing. Verification therefore used repository-signing-aware content and
signature verification rather than byte equality of the repository-signed
package.

Raw evidence:
`evidence/production/package-reconcile-published-matching.json`.

## 3. DogwoodSharp symbols

Observed:

- both expected PDB probes: HTTP 404;
- symbol status: `symbol-upload-not-attempted`;
- available PDBs: 0;
- absent PDBs: 2.

Raw evidence:
`evidence/production/symbol-reconcile-not-published.json`.

HTTP 403 alone is not treated as success or absence; the symbol state is
established from the qualified symbol-server reconciliation.

## 4. CedarSharp package and symbols

Observed:

- package index: HTTP 404;
- nupkg container: HTTP 404;
- symbols: not published.

## 5. Completion gate

The complete four-operation publication state is not satisfied. No release tag or
GitHub release is authorized from this state.