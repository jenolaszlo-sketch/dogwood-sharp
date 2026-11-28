# Symbol recovery decision matrix — DOGWOOD-SHARP-PUB-REMED-01-R1

Scope: the symbol reconciliation state transition of
`scripts/publication/Reconcile-Publication.ps1` and the publication operation
gate of `scripts/publication/Invoke-PublicationOperation.ps1`.

The expected PDB inventory of each authorized symbol package is evaluated
independently and completely. The classification is driven by the observed
symbol-server state, never by the expected count alone.

## Precedence

Conflict and inconclusive-state handling take precedence over initial-upload
authorization. The evaluation order is:

1. expected inventory cannot be bound to the accepted artifacts;
2. conflicting symbol content;
3. all expected PDBs available and matching;
4. any lookup inconclusive, unavailable or unreliable;
5. a non-empty proper subset available and matching (partial availability);
6. a durable attempt exists;
7. the authoritative journal is unavailable or inconsistent;
8. initial upload — all expected PDBs conclusively absent, journal available
   and consistent, no durable attempt.

Only step 8 authorizes the symbol transport.

## Binding matrix

| Observed symbol state | Journal state | Classification | Action | Symbol transport |
|---|---|---|---|---|
| All expected PDBs available and matching | any | `symbols-available-and-verified` | skip | 0 |
| Any expected PDB has conflicting content or identity | any | `symbols-inconsistent-or-conflicting` | refuse | 0 |
| Any lookup inconclusive or unavailable | any | `symbol-state-requires-manual-reconciliation` | hold | 0 |
| Non-empty proper subset available and matching | no durable attempt | `symbol-state-requires-manual-reconciliation` | hold | 0 |
| Non-empty proper subset available and matching | durable attempt, outcome unknown | `symbol-state-requires-manual-reconciliation` | hold | 0 |
| Non-empty proper subset available and matching | accepted prior upload | `symbol-state-requires-manual-reconciliation` | hold | 0 |
| All expected PDBs conclusively absent | durable attempt exists | `symbol-upload-outcome-unknown` | hold | 0 |
| All expected PDBs conclusively absent | accepted prior upload | `symbol-indexing-pending` | hold | 0 |
| All expected PDBs conclusively absent | journal unavailable or inconsistent | `symbol-state-requires-manual-reconciliation` | hold | 0 |
| All expected PDBs conclusively absent | no durable attempt, journal available and consistent | `symbol-upload-not-attempted` | push | 1 |

Partial availability is classified independently of the journal attempt state.
The absence of a durable attempt record never overrides positive evidence of
existing symbol availability.

## Durable record of a partial-availability hold

A partial-availability hold is recorded in the durable journal as

1. `manual-reconciliation-required` — the operation now requires owner
   reconciliation; and
2. `reconciliation-observed` with state
   `symbol-state-requires-manual-reconciliation` — the observed classification.

The existing manual gate refuses any later automatic upload for an operation
that carries a `manual-reconciliation-required` record, so a later observation
that reports every expected PDB as absent cannot silently convert a recorded
partial availability into an automatic upload.

## Count genericity

The classification compares the number of matching PDBs with the number of
expected PDBs. It does not assume two expected PDBs. The targeted controls
exercise one-of-N and N-1 availability against a synthetic three-PDB symbol
package in addition to the two authorized two-PDB packages.

## Correction

The rejected implementation classified every non-conflicting, non-verified and
fully conclusive symbol state that had no durable attempt as
`symbol-upload-not-attempted`, including a non-empty proper subset of the
expected PDB inventory. The correction adds the partial-availability branch
between the inconclusive-state branch and the durable-attempt branch.
