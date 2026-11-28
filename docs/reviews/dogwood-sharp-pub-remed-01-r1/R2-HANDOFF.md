# R2 Independent Delta Requalification Handoff — DOGWOOD-SHARP-PUB-REMED-01-R1

Date: 2026-11-28  
Repository: `jenolaszlo-sketch/dogwood-sharp`  
From: `DOGWOOD-SHARP-PUB-REMED-01-R1` (producer remediation)  
To: independent R2 delta requalifier

This package remediates the single mandatory defect raised by the independent
`DOGWOOD-SHARP-PUB-QUAL-01-R1` commission. It does not self-qualify the
successor. R2 must issue its own disposition.

---

## 1. What changed

One classification defect, in one decision tree.

`scripts/publication/Reconcile-Publication.ps1` classified a non-empty proper
subset of the expected symbol PDBs as `symbol-upload-not-attempted`, which
`scripts/publication/Invoke-PublicationOperation.ps1` treats as authorization
to write `attempt-initiated` and invoke `dotnet nuget push`. A symbol set that
was already partially published could therefore be resubmitted.

The successor adds an explicit partial-availability branch ahead of the
durable-attempt branch:

| Observed symbol state | Rejected baseline | Successor |
|---|---|---|
| Non-empty proper subset present and matching | `symbol-upload-not-attempted` / `push` / transport invoked | `symbol-state-requires-manual-reconciliation` / `hold` / no transport |

Two implementation files, 26 added lines. No workflow, product source,
dependency or artifact change.

| File | Change | Successor blob |
|---|---|---|
| `scripts/publication/Reconcile-Publication.ps1` | +15 lines | `d4650924294ac4cbb9a89607d14d6aedd30c6586` |
| `scripts/publication/Invoke-PublicationOperation.ps1` | +11 lines | `dfa6845122ab2f8afdfd52dd583e2aedd1b6ff9e` |

Both blobs are recorded in
`docs/reviews/dogwood-sharp-pub-prep-01/publication-workflow.lock.json`.

---

## 2. Identities

| Subject | Identity |
|---|---|
| Rejected baseline (independent R1 reviewed HEAD) | `141f85e948da6298d479fb843901b88343de1967` / tree `612de7c1bea684b87cd434569f1b4c70558041ab` |
| Canonical original baseline | `6f21032cf0ff27cd994a79459359c979482546e1` / tree `c1cc11abc77809072dcda38a03124c179749e12d` |
| Remediation implementation | `a26bc1d6ebbec2423a04571336fa606c2847d84e` / tree `82e07f1cbd6beea9e5cf60f6d6cbb60ee6aee85d` |
| Evidence record range | the commits on `main` after `a26bc1d` that touch only this package directory |
| Accepted release candidate | `58b0a3332391d85cdf19fd7b794d79516d2ecdfe` / tree `4c535ac8640ec5a1086d0956017e80b63850ef98` |
| Binding package-producing run | `46053558029`, attempt 1 |
| Independent R1 hosted dry-run | `46146767254` (for comparison) |
| Successor hosted dry-run | `46182737860`, attempt 1 |

The hosted dry-run was dispatched at the implementation commit
`a26bc1d6ebbec2423a04571336fa606c2847d84e`. The commits that follow it add
only documentation and evidence under this package directory; the publication
infrastructure is byte identical between `a26bc1d` and every subsequent commit
on `main`. R2 can assert this directly with
`git diff --name-only a26bc1d HEAD`, which must list only paths under
`docs/reviews/dogwood-sharp-pub-remed-01-r1/`.

`evidence/identity-verification.json` names the commit each verification was
executed against, so R2 can confirm which revision the report covers.

---

## 3. Baseline reproduction (must still fire)

The unchanged preserved reproducer
`C:\Users\Laszlos\source\repos\Solo\dogwood-sharp-pub-qual-01-r1\probes\PartialSymbolProbe.ps1`
executed against a pristine `141f85e` worktree:

```
PUBLICATION_OPERATION=2 TRANSPORT=symbols FILE=DogwoodSharp.0.1.0-preview.1.snupkg
PUBLICATION_OPERATION=2 INCOMPLETE=symbol-indexing-pending
```

Transport invocations: **1**. Journal: 8 records, valid, with operation-2
`attempt-initiated` and `upload-accepted`.

### Harness note the requalifier must know about

On this host the preserved original probe **hangs at its own final JSON write
when the transport log is non-empty**. The cause is the probe's
serialization step, not the publication implementation:

- the probe collects the transport log with
  `@(Get-Content $transportLog | Where-Object { $_.Trim().Length -gt 0 })`;
- in Windows PowerShell 5.1 those objects are ETS-augmented strings carrying
  `PSPath` / `PSParentPath` / `PSChildName` / `PSDrive` / `PSProvider` note
  properties;
- `PSProvider` holds the live provider instance → the session state → the
  pipeline, so `ConvertTo-Json` on that object graph does not terminate.

All observation artifacts are written before the hang, so the defect is fully
observable from `operation.stdout.txt`, `transport.log` and `journal.jsonl`.
The same original probe **completes unmodified on the successor**, because the
transport log is then empty and the ETS-augmented array is empty too.

For a JSON artifact, the derived copy at
`evidence/reproduction/PartialSymbolProbe-Derived.ps1` adds exactly one
behavioural edit — `| ForEach-Object { [string]$_ }` before serialization —
and redirects the default output path. The edit is stated in the file header
and cannot affect the classified state, the transport count, the journal
sequence or the exit code, all of which are captured before serialization.

R2 may apply the same one-line projection, or use another equivalent
serialization route. It must not modify the preserved R1 package.

---

## 4. Successor behaviour (must hold)

Same probe, same fixture, successor tree:

```
PUBLICATION_OPERATION=2 HOLD=symbol-state-requires-manual-reconciliation
```

- transport invocations: **0**;
- operation-2 `attempt-initiated`: **0**;
- operation-2 `upload-accepted`: **0**;
- operation-2 `manual-reconciliation-required`: **1**;
- journal: 7 records, valid; the seeded operation-1 history and the operation-2
  dependency record are preserved unchanged;
- last state: `symbol-state-requires-manual-reconciliation`.

The predecessor's journal history is preserved: the successor journal contains
the same `journal-initialized`, operation-1 `attempt-initiated`,
`upload-accepted` and `published-verified` records and the operation-2
dependency `reconciliation-observed` record. Only the symbol upload attempt
and acceptance records are absent, and a `manual-reconciliation-required`
record is present instead.

---

## 5. Controls to re-execute

| Suite | Script | Expected |
|---|---|---|
| Targeted symbol recovery (new) | `scripts/publication/tests/Test-PublicationSymbolRecovery.ps1` | 27/27 |
| Original producer controls | `scripts/publication/Test-PublicationControls.ps1` | 19/19 |
| Archive / payload / signature | `scripts/publication/tests/Test-PublicationArchiveControls.ps1` | 11/11 |
| Publication recovery | `scripts/publication/tests/Test-PublicationRecovery.ps1` | 21/21 |
| Journal and completion | `scripts/publication/tests/Test-PublicationJournalControls.ps1` | 5/5 |
| GitHub journal provider | `scripts/publication/tests/Test-PublicationGitHubJournal.ps1` | 2/2 |
| Workflow input safety | `scripts/publication/Test-WorkflowInputSafety.ps1` | 21/21 |
| Workflow lock | `scripts/publication/Test-WorkflowLock.ps1` | pass, 18/18 blobs |

Total 106 controls.

### Targeted matrix (both authorized symbol packages)

For each of `DogwoodSharp` and `DogwoodSharp.CedarSharp`:

| Scenario | Expected classification | Transport |
|---|---|---|
| all expected PDBs absent, no durable attempt | `symbol-upload-not-attempted` → upload authorized | exactly 1 |
| all absent, durable attempt exists | `symbol-upload-outcome-unknown` → hold | exactly 0 |
| net8.0 only present | `symbol-state-requires-manual-reconciliation` → hold | exactly 0 |
| net10.0 only present | `symbol-state-requires-manual-reconciliation` → hold | exactly 0, no attempt, no acceptance |
| partial, ambiguous prior attempt | hold | exactly 0 |
| partial, accepted prior upload | hold | exactly 0 |
| all matching | `symbols-available-and-verified` | exactly 0 |
| conflicting PDB | refuse | exactly 0 |
| mixed matching + unavailable | hold | exactly 0 |
| all lookups unavailable | hold | exactly 0 |
| journal inconsistent | refuse | exactly 0 |
| recorded partial hold, later run | refuse | exactly 0 |

### Count genericity

The two authorized packages each carry exactly two expected PDBs, so one-of-N
and N-1 are exercised against a synthetic **three**-PDB symbol package built
from accepted PDB bytes under three distinct symbol keys. It is a local,
non-public fixture and was never uploaded.

| Scenario | Expected PDBs | Present | Expected | Transport |
|---|---|---|---|---|
| one-of-3 | 3 | 1 | hold, manual reconciliation | exactly 0 |
| N-1 of 3 | 3 | 2 | hold, manual reconciliation | exactly 0 |
| mixed matching + conflicting + absent | 3 | mixed | refuse | exactly 0 |

---

## 6. Hosted dry-run to verify

Run `46182737860`, attempt 1, at successor SHA `a26bc1d6ebbec2423a04571336fa606c2847d84e`.

- `verify` job `141095749475` — success;
- `publish` job `141095854481` — skipped, zero steps;
- hosted log contains no `nuget push`, `dotnet nuget push`, `NuGet/login`,
  `getIDToken`, `OIDC`, `NUGET_USER`, `api-key`, `dotnet nuget delete` or
  `dotnet nuget remove`;
- every `upload` mention belongs to the Actions publication-plan artifact
  upload (44 mentions, 0 outside that category);
- plan artifact `15278515873`, digest
  `sha256:83d93b3a053b7e8a7092655d57846ff4ea4974f4a2f4c78d0f4501796eb5c016`;
- downloaded plan SHA-256
  `4212a5ed814da84a8750b81498e1d03737f4706048bc85e981f27b5f815ead01`,
  byte-identical to the plan from the independent R1 hosted dry-run;
- plan records `dryRun=true`, `credentialsRequested=false`,
  `uploadPerformed=false`, `rebuilt=false`, `repacked=false`.

---

## 7. Preserved residuals (unchanged, explicitly preserved)

1. Repository-admin journal truncation/rollback is outside the agreed threat
   model; the hash chain does not detect a rollback to an earlier valid
   prefix. The repository owner/admin remains the trust boundary.
2. No pinned repository certificate fingerprint; the verifier requires a valid
   trusted **Repository** signature.
3. Publication is bounded by artifact retention ending `2027-02-25T19:00:24Z`;
   the workflow has no fallback to the committed copies.
4. No independent human administrative approval is required; the environment
   reviewer is the owner, self-approval and administrator bypass are enabled,
   and `main` is unprotected with no rulesets.

R2 must confirm these residuals are unchanged and must not treat them as
remediated.

---

## 8. Preserved evidence

- `C:\Users\Laszlos\source\repos\Solo\dogwood-sharp-pub-qual-01-r1\` —
  preserved without modification; 83/83 manifest entries verified unchanged.
- The four accepted artifacts — exact SHA-256 and Git blobs; no rebuild,
  repack, re-signing or transformation.
- The 27-entry historical publication-record manifest — 27/27 at baseline,
  25/27 exact at the reviewed HEAD with the same two expected supersessions
  (`README.md`, `publication-workflow.lock.json`) already recorded in the R1
  package.

---

## 9. Authority

R2 is an independent technical requalification. It must issue its own
disposition and must not treat this producer record as a qualification. This
commission did not perform any NuGet or symbol publication, did not acquire any
production credential, did not create a live owner authorization, did not tag a
release and did not publish a GitHub release.
