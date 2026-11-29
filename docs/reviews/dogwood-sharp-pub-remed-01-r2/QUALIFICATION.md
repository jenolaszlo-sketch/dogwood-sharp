# DOGWOOD-SHARP-PUB-REMED-01-R2 — Independent Delta Requalification

Date: 2026-11-29  
Commission: `DOGWOOD-SHARP-PUB-REMED-01-R2`  
Repository: `jenolaszlo-sketch/dogwood-sharp`  
Qualified subject: the `R1-F03-01` partial-symbol-availability remediation and its
producer evidence package `DOGWOOD-SHARP-PUB-REMED-01-R1`  
Scope: publication infrastructure only. D1, D2 and D3 remain closed. The accepted
release candidate and the four accepted publication artifacts are unchanged. No
NuGet package or symbol was published. No production OIDC credential was acquired.

## Disposition

**C — NOT SUPPORTED; ONE OR MORE MANDATORY IDENTITY REQUIREMENTS ARE
CONTRADICTED.**

The remediation is **functionally correct in every independently reproduced
safety property**: the baseline defect fires, the successor holds, the manual
gate blocks restarts and automatic retries, 106/106 controls pass, and the hosted
dry-run remains inert.

The requalification nevertheless fails on the identity chain. The producer
package asserts that the remediation implementation commit
`a26bc1d6ebbec2423a04571336fa606c2847d84e` has implementation tree
`82e07f1cbd6beea9e5cf60f6d6cbb60ee6aee85d`. That tree **does not exist in the
repository**. The real tree is
`6b35c38ced8c9b0cd3586a2eb884510b29bdce1d`. The false identity appears in the
sealed R1 record at `README.md:53` and `R2-HANDOFF.md:50`.

This is a mandatory identity defect, not a waived residue. The executable
implementation is genuine and byte-identical, and that fact is proven below; but
the producer's declared identity record cannot coexist with the actual Git
object graph. Passing tests do not repair a contradicted commit/tree identity,
because the identity chain is the precondition for trusting which code the tests
ran against.

Evidence: `evidence/identity/identity-reconciliation.json`,
`evidence/identity/object-identities.txt`,
`evidence/identity/manifest-verification.json`.

## Commission basis

The independent R1 commission `DOGWOOD-SHARP-PUB-QUAL-01-R1` returned **C — NOT
SUPPORTED** with the mandatory finding `R1-F03-01`: a non-empty proper subset of
expected symbol PDBs was classified `symbol-upload-not-attempted` and authorized
the symbol transport.

Its correction direction required:

1. an explicit partial branch classified as a hold or manual-reconciliation state;
2. only all-absent with no durable attempt may classify as an initial upload;
3. controls for one-of-N, N-1, and all-absent with exact zero/one transport counts;
4. independent delta requalification.

R2 independently reproduced the failure on the rejected baseline, verified the
successor behavior, re-executed all control suites, and evaluated the seven
commission invariants.

## What passed

### Identity and implementation continuity

- Handoff `2828c84…`: tree `fe301f9121a51012a5bc237be6d40c7d8cf85b27`.
- Implementation candidate `a26bc1d…`: resolved tree
  `6b35c38ced8c9b0cd3586a2eb884510b29bdce1d`, parent `141f85e…`.
- Rejected baseline `141f85e…`: tree
  `612de7c1bea684b87cd434569f1b4c70558041ab`.
- `Reconcile-Publication.ps1` blob is `d4650924294ac4cbb9a89607d14d6aedd30c6586`
  at both `a26bc1d` and `2828c84`.
- `Invoke-PublicationOperation.ps1` blob is
  `dfa6845122ab2f8afdfd52dd583e2aedd1b6ff9e` at both `a26bc1d` and `2828c84`.
- The executable publication implementation is therefore identical across the
  implementation candidate and the handoff.
- `a26bc1d` → `2828c84` changes 14 files, all under
  `docs/reviews/dogwood-sharp-pub-remed-01-r1/`; no executable change follows the
  implementation commit.
- Baseline-to-handoff non-package changes are exactly the declared six-file
  implementation inventory.

### Baseline reproduction

The unchanged preserved original reproducer was run against a pristine `141f85e`
worktree with a controlled transport stub and a private mock registry. The
transport log contains exactly one invocation:

```
nuget push .../DogwoodSharp.0.1.0-preview.1.snupkg --source https://api.nuget.org/v3/index.json
```

The operation printed:

```
PUBLICATION_OPERATION=2 TRANSPORT=symbols FILE=DogwoodSharp.0.1.0-preview.1.snupkg
PUBLICATION_OPERATION=2 INCOMPLETE=symbol-indexing-pending
```

The baseline journal contains 8 valid records and includes operation-2
`attempt-initiated` and `upload-accepted` records. This independently reproduces
`R1-F03-01`.

Instrumentation note: the original probe reached the same observable state and
then hung in its own final `ConvertTo-Json` serialization step, so its JSON
artifact was not written. That hang is a probe serialization property of a
non-empty `Get-Content` array under Windows PowerShell 5.1, not publication
behavior; the transport invocation count and journal were read independently from
the raw operation files.

### Successor reproduction

The same unchanged original probe against `2828c84` completed in 23.19 seconds,
wrote its JSON artifact, performed **0** transport invocations, and exited 2 with
a valid 7-record journal ending in
`symbol-state-requires-manual-reconciliation`. Operation 2 has no
`attempt-initiated`, no `upload-accepted`, and one durable
`manual-reconciliation-required`.

### Controls

All seven suites were re-executed independently at `2828c84`:

| Suite | Result | Evidence |
|---|---:|---|
| Targeted symbol recovery controls | 27/27 | `evidence/controls/symbol-recovery-27.json` |
| Original publication controls | 19/19 | `evidence/controls/producer-19.json` |
| Archive / payload / signature controls | 11/11 | `evidence/controls/archive-11.json` |
| Publication recovery controls | 21/21 | `evidence/controls/recovery-21.json` |
| Journal and completion controls | 5/5 | `evidence/controls/journal-5.json` |
| GitHub journal provider controls | 2/2 | `evidence/controls/github-journal-2.json` |
| Workflow input safety controls | 21/21 | `evidence/controls/input-safety-21.json` |

Total: **106 controls, 106 passed, 0 failed.**

### Positive control

A narrowly scoped R2 probe proved the correction does not disable legitimate
first publication. With a fresh consistent journal, no durable attempt, every
expected PDB absent, and staged symbols becoming available at upload, operation 2
performed exactly **1** transport invocation, recorded a durable attempt, and
finished in `symbols-available-and-verified`.

Evidence: `evidence/probes/initial-upload-positive-control.json`.

### Artifacts, manifests and preservation

- Four accepted artifact SHA-256 values and Git blob identities are unchanged.
- The producer R1 92-entry evidence manifest passes 92/92, both on disk and over
  committed blob bytes at `2828c84`.
- The preserved independent R1 83-entry manifest passes 83/83.
- The original 42-entry and remediation 61-entry packages pass.
- The historical 27-entry publication-record manifest passes fully at `6f21032`.
  At `141f85e` and at the handoff it matches 25/27 with exactly the two earlier
  recorded supersessions: `README.md` and
  `publication-workflow.lock.json`.
- The producer package cover is complete: 92/92 listed, 92/92 committed, no
  unlisted entry, no listed-but-absent entry.
- The workflow lock verifies with 18 files.

### Hosted dry-run

Hosted run `46182737860` was independently inspected:

- overall conclusion `success`;
- verify job `141095749475` succeeded, 14 steps;
- publish job `141095854481` was **skipped with 0 steps**;
- the live `NUGET_USER` requirement step was skipped;
- plan artifact `15278515873` downloaded to SHA-256
  `4212a5ed814da84a8750b81498e1d03737f4706048bc85e981f27b5f815ead01`;
- the plan is byte-identical to both the producer R1 hosted plan and the
  preserved original independent R1 hosted plan;
- the hosted log matches the producer log byte-for-byte;
- 44 `upload` mentions, 0 outside Actions artifact upload;
- zero occurrences of `nuget push`, `dotnet nuget push`, `NuGet/login`,
  `getIDToken`, `OIDC`, `NUGET_USER`, `api-key`, `dotnet nuget delete`,
  `dotnet nuget remove`, or `--api-key`.

See `evidence/identity/manifest-verification.json` and the hosted evidence and
job record under `evidence/hosted/`.

## Sole blocking finding

| ID | Finding | Severity | Disposition |
|---|---|---|---|
| `R2-F01` | The producer package declares a nonexistent remediation implementation tree `82e07f1…`; the real tree is `6b35c38c…`. | Mandatory identity contradiction | Open, blocking, not remediated by R2 |

This does not indicate an executable defect and does not weaken the verified
transport behavior. It is blocking because the qualification commission requires
exact commit/tree/blob identities, and one declared identity is contradicted by
the repository's object graph.

## Residual limitations preserved

The four owner-accepted residual limitations are preserved unchanged and are not
waived or expanded:

1. journal tail truncation or rollback by a repository administrator remains
   outside the agreed threat model;
2. no pinned repository certificate fingerprint is recorded;
3. publication is bounded by the source-artifact retention ending
   `2027-02-25T19:00:24Z`;
4. independent human administrative approval is not required under the
   accepted solo-maintainer model.

## Recommendation for the next owner action

Do **not** authorize publication from this requalification. The functional
remediation is sound, but the producer package's mandatory identity claim must be
corrected or superseded without modifying the sealed R1 evidence, and the delta
must then be independently checked against the actual tree and blobs.

The recommended next owner action is therefore: commission a narrowly scoped
identity-correction/requalification addendum that supersedes `R2-F01` in a new
append-only record, referencing `82e07f1…` as a false declaration and
`6b35c38c…` as the resolved tree, while preserving R1 byte-for-byte.

## Authority exclusions

R2 did not and does not authorize: actual NuGet publication, symbol publication,
production OIDC credential acquisition, live owner publication authorization,
release tagging, GitHub release publication, product requalification,
dependency changes, production implementation changes, or destructive cleanup.

## Evidence index

- `BASELINE-RECONCILIATION.md` — baseline/successor reconciliation and identity
  continuity.
- `REQUIREMENTS-TRACEABILITY.md` — commission requirement-by-requirement status.
- `FINDINGS-REGISTER.md` — the blocking finding and non-blocking observations.
- `PUBLICATION-GATE-REGISTER.md` — the seven safety invariants and exact
  transport evidence.
- `evidence/identity/identity-reconciliation.json` — independent identity
  reconciliation.
- `evidence/identity/manifest-verification.json` — manifest, hosted-run and
  lock verification results.
- `evidence/reproduction/` — original and derived probe sources, runner records,
  raw operation output, journals, transport logs and probe diff.
- `evidence/controls/` — control sources, summaries, logs and per-control raw
  results.
- `evidence/probes/` — R2 narrow probe sources and results.
- `evidence/hosted/` — independent hosted run metadata, log, plan and source
  metadata.
- `manifest.sha256` — complete SHA-256 manifest of this package.