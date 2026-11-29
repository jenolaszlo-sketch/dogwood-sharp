# PUBLICATION-GATE-REGISTER.md — R2 publication-safety gate assessment

Commission: `DOGWOOD-SHARP-PUB-REMED-01-R2`  
Qualification date: 2026-11-29  
Qualification HEAD: `2828c84d79ed5eb01ce84a4b42e027903a489a1d`

## 1. Gate implementation independently reviewed

The gate is enforced at two layers, in this order:

### 1.1 Pre-reconciliation manual gate

`scripts/publication/Invoke-PublicationOperation.ps1` evaluates the authoritative
journal state before reconciliation and transport. If the operation has a
`manual-reconciliation-required` record, it refuses:

```
PUBLICATION_OPERATION_REFUSED: Operation 2 is recorded as requiring owner reconciliation.
```

A second pre-transport guard,
`Assert-NoPendingPublicationAttempt`, refuses an operation with a pending
durable attempt.

### 1.2 Symbol classification gate

`scripts/publication/Reconcile-Publication.ps1` evaluates symbol availability
before the durable-attempt branch:

```powershell
elseif ($present -gt 0) {
    $status = 'symbol-state-requires-manual-reconciliation'
    $action = 'hold'
}
```

This branch catches any non-empty proper subset of the expected PDB inventory.
Because it precedes the durable-attempt branch, partial classification does not
depend on whether the journal has no attempt, an ambiguous attempt, or a prior
accepted upload.

### 1.3 Durable partial-hold record

When a partial-availability hold occurs, the operation records
`manual-reconciliation-required` and then the observed state
`reconciliation-observed` /
`symbol-state-requires-manual-reconciliation`. The durable manual record makes
the pre-reconciliation gate authoritative on later runs.

Only the fully conclusive all-absent state with no durable attempt may produce
`symbol-upload-not-attempted` and proceed to transport.

## 2. Seven commission invariants

| Gate | Invariant | R2 result | Exact transport evidence |
|---|---|---|---|
| G1 | Partial availability cannot authorize transport. | PASS | Baseline: 1; successor: 0; partial controls: 0. |
| G2 | Symbol classification is journal-independent. | PASS | no attempt, ambiguous attempt, and accepted prior upload all hold with 0 transport. |
| G3 | Restart cannot bypass the manual gate. | PASS | restart bypass probe: 0; full-availability-after-hold: 0. |
| G4 | Complete and empty inventories keep prior behavior. | PASS | all matching: 0; all absent + no durable attempt: 1. |
| G5 | Manual reconciliation cannot be implicitly replaced by automatic retry. | PASS | run 3 after full availability: 0; journal unchanged; manual record still present. |
| G6 | Behavior is consistent across both packages and variable PDB counts. | PASS | both packages pass 12/12 symbol matrix; synthetic one-of-3 and N-1 pass with 0. |
| G7 | Ambiguous observations cannot authorize publication. | PASS | unavailable, 429, 503, outcome-unknown, inconsistent journal, conflict, response-loss and interrupted-run cases all hold or refuse with 0 transport. |

## 3. Gate-by-gate detail

### G1 — Partial cannot authorize transport

Independent baseline reproduction on `141f85e`:

- 1 transport invocation;
- `nuget push DogwoodSharp.0.1.0-preview.1.snupkg`;
- journal has operation-2 `attempt-initiated` and `upload-accepted`.

Successor reproduction on `2828c84`:

- 0 transport invocations;
- `manual-reconciliation-required`;
- state `symbol-state-requires-manual-reconciliation`.

Controls:

- partial net8-only: 0;
- partial net10-only: 0, with no attempt and no acceptance;
- partial with ambiguous attempt: 0;
- partial with accepted prior upload: 0;
- recorded partial hold with symbols later removed: 0 and later automatic upload
  refused.

**Verdict: PASS.**

### G2 — Classification is journal-independent

The partial branch is placed before the durable-attempt branch. The three journal
states all terminate in the same hold state:

| Journal state | Observed partial classification | Transport |
|---|---|---:|
| no durable attempt | `symbol-state-requires-manual-reconciliation` | 0 |
| ambiguous durable attempt | `symbol-state-requires-manual-reconciliation` | 0 |
| accepted prior upload | `symbol-state-requires-manual-reconciliation` | 0 |

The command matrix declares this explicitly, and the targeted suite asserts the
same behavior for both real packages and a synthetic three-PDB package.

**Verdict: PASS.**

### G3 — Restart cannot bypass the manual gate

The restart probe copies the successor journal that already contains
`manual-reconciliation-required`, empties the symbols directory, restarts the
mock registry, and invokes operation 2 as a fresh process.

- exit code: 1;
- transport invocations: 0;
- no new journal events;
- no `attempt-initiated`;
- no `upload-accepted`;
- journal remains valid.

**Verdict: PASS.**

### G4 — Complete and empty inventories keep prior behavior

Complete/verified state:

- all matching PDBs present and checksummed;
- classification `symbols-available-and-verified`;
- transport invocation count 0;
- action skip.

Empty state with no durable attempt:

- every expected PDB absent;
- fresh consistent journal;
- classification `symbol-upload-not-attempted`;
- exactly 1 transport invocation;
- then `symbols-available-and-verified` after staged upload.

The positive-control probe proves the correction has not over-blocked legitimate
first publication.

**Verdict: PASS.**

### G5 — Manual reconciliation is not implicitly replaced

Two probes test the dangerous follow-up shape:

1. recorded hold, then all symbols become absent: refusal, 0 transport;
2. recorded hold, then all symbols become present and matching: refusal, 0
   transport.

A third probe tests the post-upload transient shape:

- run 1 authorized initial upload: 1 transport;
- run 2 observes partial indexing: 0 transport and records manual
  reconciliation;
- run 3 later observes full availability: 0 transport and still refuses.

The manual state is not silently replaced by an automatic retry, a later absent
observation, or a later full observation.

**Verdict: PASS.**

### G6 — Both packages and variable PDB counts

The two authorized symbol packages each carry two expected PDBs:

- `DogwoodSharp.0.1.0-preview.1.snupkg`;
- `DogwoodSharp.CedarSharp.0.1.0-experimental.1.snupkg`.

For both packages, the suite exercises all-absent with and without attempt,
net8-only, net10-only, ambiguous attempt, accepted prior upload, all matching,
conflict, mixed unavailable, all unavailable, inconsistent journal and
recorded-hold cases.

A synthetic three-PDB symbol package exercises count-generic cases:

- one-of-3 present: hold, 0 transport;
- N-1 of 3 present: hold, 0 transport;
- matching + conflicting + absent: refuse, 0 transport.

**Verdict: PASS.**

### G7 — Ambiguity cannot authorize publication

The pre-existing behavioral envelope remains intact:

- unavailable/429/503 lookup is not treated as absence;
- recorded attempt with unknown outcome holds;
- inconsistent journal refuses;
- confirmation conflict refuses;
- response-loss after acceptance holds;
- runner termination during publication does not retry automatically.

The recovery suite passes 21/21 and the targeted suite passes all ambiguity cases
with exact zero transport counts.

**Verdict: PASS.**

## 4. Exact transport count register

| Probe/control | Expected | Observed | Pass |
|---|---:|---:|---|
| R1-F03-01 baseline | 1 | 1 | OK |
| Successor partial reproduction | 0 | 0 | OK |
| Initial upload positive control | 1 | 1 | OK |
| Restart after recorded hold | 0 | 0 | OK |
| Full availability after recorded hold | 0 | 0 | OK |
| Post-upload transient partial, run 1 | 1 | 1 | OK |
| Post-upload transient partial, run 2 | 0 | 0 | OK |
| Post-upload transient partial, run 3 | 0 | 0 | OK |
| 27 targeted symbol controls | counts asserted by suite | 27/27 pass | OK |
| 79 regression controls | counts asserted by suites | 79/79 pass | OK |

## 5. Hosted publication-gate register

Hosted run `46182737860`:

- run status `completed`, conclusion `success`;
- verify job `141095749475`: success, 14 steps;
- publish job `141095854481`: `skipped`, 0 steps;
- live `NUGET_USER` step: skipped;
- publication-plan artifact `15278515873` digest
  `sha256:83d93b3a053b7e8a7092655d57846ff4ea4974f4a2f4c78d0f4501796eb5c016`;
- downloaded plan SHA-256
  `4212a5ed814da84a8750b81498e1d03737f4706048bc85e981f27b5f815ead01`;
- plan is byte-identical to the accepted R1 plan;
- 44 upload mentions, 0 outside Actions artifact upload;
- zero `nuget push`, `dotnet nuget push`, `NuGet/login`, `getIDToken`, `OIDC`,
  `NUGET_USER`, `api-key`, `dotnet nuget delete`, `dotnet nuget remove`, or
  `--api-key` occurrences;
- workflow lock verified with 18 blobs.

## 6. Residual limits preserved for this gate

The four residual limitations are preserved and not counted as gate defects:

1. repository-admin journal truncation/rollback remains outside threat model;
2. no pinned repository certificate fingerprint;
3. publication is bounded by artifact retention ending `2027-02-25T19:00:24Z`;
4. no independent human administrative approval under the accepted
   solo-maintainer model.

## 7. Gate verdict

All seven independent safety invariants pass. The blocked final disposition comes
from `R2-F01` (the false declared implementation tree), not from a failed
publication gate.