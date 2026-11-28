# DOGWOOD-SHARP-PUB-REMED-01-R1 — R1-F03-01 Remediation Record

Date: 2026-11-28  
Repository: `jenolaszlo-sketch/dogwood-sharp`  
Scope: publication infrastructure only. D1, D2 and D3 remain closed. The accepted
release candidate and all four publication artifacts are unchanged. No NuGet
package or symbol was published. No production OIDC credential was acquired.

**Disposition: A — R1-F03-01 REMEDIATED; READY FOR INDEPENDENT DELTA
REQUALIFICATION.**

This record does not self-qualify the successor and does not close R1-F03-01.
Independent delta requalification (R2) and a separate explicit owner
publication authorization remain mandatory.

---

## 1. Commission basis

The independent qualification commission `DOGWOOD-SHARP-PUB-QUAL-01-R1`
returned **C — NOT SUPPORTED; ONE OR MORE MANDATORY PUBLICATION REQUIREMENTS
REMAIN UNSATISFIED** and raised one mandatory defect:

> **R1-F03-01 — partial symbol availability authorizes an upload.** A non-empty
> proper subset of the expected symbol PDBs is classified
> `symbol-upload-not-attempted`, which authorizes the symbol transport and
> invokes `dotnet nuget push` for a partially published symbol set.

The independent package at
`C:\Users\Laszlos\source\repos\Solo\dogwood-sharp-pub-qual-01-r1\` was
preserved without modification. All 83 entries in its `manifest.sha256` were
verified unchanged after this remediation.

The correction direction required by the independent finding was:

- add an explicit partial branch; classify it `symbol-indexing-pending` or
  `symbol-state-requires-manual-reconciliation` and set action `hold`;
- only `present == 0` with no durable attempt may classify
  `symbol-upload-not-attempted`;
- add controls for one-of-N present, N-1 present and all absent, asserting zero
  transport invocations for every partial case;
- re-run the affected symbol controls and independent delta requalification.

---

## 2. Baseline and successor identities

| Subject | Identity |
|---|---|
| Rejected baseline (independent R1 reviewed HEAD) | `141f85e948da6298d479fb843901b88343de1967` / tree `612de7c1bea684b87cd434569f1b4c70558041ab` |
| Canonical original baseline | `6f21032cf0ff27cd994a79459359c979482546e1` / tree `c1cc11abc77809072dcda38a03124c179749e12d` |
| Remediation implementation commit | `a26bc1d6ebbec2423a04571336fa606c2847d84e` |
| Remediation implementation tree | `82e07f1cbd6beea9e5cf60f6d6cbb60ee6aee85d` |
| Evidence record commits | the commits on `main` after `a26bc1d` that touch only this package directory |
| Accepted release candidate | `58b0a3332391d85cdf19fd7b794d79516d2ecdfe` / tree `4c535ac8640ec5a1086d0956017e80b63850ef98` |
| Binding package-producing run | `46053558029`, attempt 1 |
| Independent R1 hosted dry-run | `46146767254` (for comparison) |
| Successor hosted dry-run | `46182737860`, attempt 1 |

The rejected baseline was reconstructed from Git, not assumed from the working
tree: a dedicated worktree at `D:\dogwood-sharp-qual-r1-work\baseline-tree`
holds commit `141f85e` unmodified. The accepted artifacts were read from the
committed bytes in `docs/reviews/dogwood-sharp-pub-prep-01/artifacts/`.

The hosted dry-run was dispatched at the implementation commit
`a26bc1d6ebbec2423a04571336fa606c2847d84e`. The commits that follow it add
only documentation and evidence under this package directory; the publication
infrastructure is byte identical between `a26bc1d` and every subsequent commit
on `main`. This is asserted directly: `git diff --name-only a26bc1d HEAD`
lists only paths under `docs/reviews/dogwood-sharp-pub-remed-01-r1/`.

`evidence/identity-verification.json` records the exact commit against which
each verification was executed; the `successor` and
`manifests.remediationPackage` sections name the commit the report was
produced from, so the report is self-describing without claiming a commit
that cannot yet contain itself.

Evidence: `evidence/identity-verification.json`.

---

## 3. Baseline reproduction (the defect fires)

The **unchanged** preserved independent reproducer
`probes/PartialSymbolProbe.ps1` was executed against the pristine `141f85e`
baseline tree with a controlled transport stub and a local mock registry. No
real registry or symbol service was contacted and no upload was performed
against any network endpoint.

Observed on the baseline:

```
PUBLICATION_OPERATION=2 TRANSPORT=symbols FILE=DogwoodSharp.0.1.0-preview.1.snupkg
PUBLICATION_OPERATION=2 INCOMPLETE=symbol-indexing-pending
```

Transport log — exactly one invocation:

```
nuget push ...\artifacts\DogwoodSharp.0.1.0-preview.1.snupkg --source https://api.nuget.org/v3/index.json
```

Baseline journal (8 records, valid):

| Sequence | Event | State | Operation |
|---|---|---|---|
| 1 | `journal-initialized` | `binding-verified` | — |
| 2 | `attempt-initiated` | `publication-attempt-initiated` | 1 (package) |
| 3 | `upload-accepted` | `accepted-by-publication-endpoint-but-not-yet-visible` | 1 (package) |
| 4 | `published-verified` | `published-and-verified-matching` | 1 (package) |
| 5 | `reconciliation-observed` | `published-and-verified-matching` | 2 (symbols, dependency) |
| 6 | `attempt-initiated` | `publication-attempt-initiated` | 2 (symbols) |
| 7 | `upload-accepted` | `accepted-by-publication-endpoint-but-not-yet-visible` | 2 (symbols) |
| 8 | `reconciliation-observed` | `symbol-indexing-pending` | 2 (symbols) |

The mock registry confirms the observed state: the `net10.0` PDB is retrievable
with its `SymbolChecksum` header, the `net8.0` PDB returns 404. The
classification was `symbol-upload-not-attempted` and the transport ran.

Evidence: `evidence/reproduction/baseline-partial-symbol-probe.json`,
`evidence/reproduction/journal-comparison.json`.

### Probe harness note (serialization only)

The preserved original probe writes its result with `ConvertTo-Json`. On the
baseline the transport log is non-empty, so the collected array holds
`Get-Content` output objects. In Windows PowerShell 5.1 those objects are
ETS-augmented strings carrying `PSPath` / `PSParentPath` / `PSChildName` /
`PSDrive` / `PSProvider` note properties; `PSProvider` holds the live provider
instance, which holds the session state, which holds the pipeline.
`ConvertTo-Json` on that object graph does not terminate on this host, so the
original probe hangs after all observation artifacts are written and before it
writes its JSON file.

This is a property of the probe's serialization step, not of the publication
implementation. It is confirmed by the fact that the same original probe
**completes unmodified on the successor**, where the transport log is empty and
the ETS-augmented array is therefore empty.

To obtain an authentic baseline JSON artifact, the probe was executed through a
derived copy that differs by exactly one behavioural edit — adding
`| ForEach-Object { [string]$_ }` before serialization — plus a redirected
default output path. The derived copy is recorded at
`evidence/reproduction/PartialSymbolProbe-Derived.ps1` with the edit stated in
its header. The edit cannot affect the classified symbol state, the transport
invocation count, the journal sequence or the exit code, because those values
are captured before the serialization step.

Both the original probe on the successor
(`evidence/reproduction/successor-original-probe.json`) and the derived probe
on the successor (`evidence/reproduction/successor-partial-symbol-probe.json`)
are recorded and agree.

---

## 4. Root cause and correction

### Root cause

In `scripts/publication/Reconcile-Publication.ps1` the symbol aggregation
evaluated the expected PDB inventory and produced branches for conflicting
content, full availability, inconclusive retrieval, a prior durable attempt,
and finally a fallback to `symbol-upload-not-attempted`. There was no branch
for a non-empty proper subset. A state with one of two expected PDBs present
fell through to the fallback, which
`scripts/publication/Invoke-PublicationOperation.ps1` treats as authorization
to write `attempt-initiated` and invoke the transport.

### Correction

`Reconcile-Publication.ps1` now evaluates partial availability explicitly,
**before** the prior-attempt branch:

```powershell
elseif ($present -gt 0) {
    # A non-empty proper subset of the expected PDB inventory is conclusive positive
    # evidence that symbols are already published for this package. ...
    $status = 'symbol-state-requires-manual-reconciliation'
    $action = 'hold'
    ...
}
```

Because the branch is placed before the durable-attempt branch, the
classification is independent of the journal attempt state: partial
availability is classified identically whether no attempt exists, an ambiguous
attempt exists, or an upload was previously accepted.

The reconciliation row additionally reports `partialAvailability`,
`availablePdbCount` and `absentPdbCount`.

`Invoke-PublicationOperation.ps1` records the hold durably. When the
classification is a partial-availability hold, the operation writes a
`manual-reconciliation-required` record **before** the `reconciliation-observed`
record, so:

- the last journal state is `symbol-state-requires-manual-reconciliation`;
- the existing manual gate refuses any later automatic upload for an operation
  that carries a `manual-reconciliation-required` record, so a later
  observation that reports every expected PDB as absent cannot silently convert
  a recorded partial availability into an automatic upload.

The comparison is count-generic: it compares the number of matching PDBs with
the number of expected PDBs. It does not assume two expected PDBs.

The corrected decision matrix is in
`SYMBOL-RECOVERY-DECISION-MATRIX.md`. The operator-facing state table in
`docs/release-operations.md` was updated to match.

---

## 5. Successor reproduction (the defect is closed)

The same probe and the same fixture against the successor:

```
PUBLICATION_OPERATION=2 HOLD=symbol-state-requires-manual-reconciliation
```

- transport invocations: **0**;
- `attempt-initiated` for operation 2: **0**;
- `upload-accepted` for operation 2: **0**;
- `manual-reconciliation-required`: **1**;
- journal: 7 records, valid, with the seeded operation-1 history preserved
  unchanged (sequences 1–4 are byte-identical in intent to the baseline);
- operation state: `symbol-state-requires-manual-reconciliation`.

The predecessor's journal history is preserved: the successor journal contains
the same `journal-initialized`, operation-1 `attempt-initiated`,
`upload-accepted` and `published-verified` records and the operation-2
dependency `reconciliation-observed` record. Only the symbol upload attempt
and acceptance records are absent, and a `manual-reconciliation-required`
record is present instead.

Evidence: `evidence/reproduction/successor-partial-symbol-probe.json`,
`evidence/reproduction/successor-original-probe.json`,
`evidence/reproduction/journal-comparison.json`.

---

## 6. Targeted controls

`scripts/publication/tests/Test-PublicationSymbolRecovery.ps1` — **27/27
passed**, `evidence/symbol-recovery-controls.json`.

The suite uses a controlled local mock registry and a controlled transport stub.
No real registry or symbol service was contacted and no upload was performed.
Transport counts are asserted exactly, not merely bounded.

### Per-package matrix (both authorized symbol packages)

Each of `DogwoodSharp` and `DogwoodSharp.CedarSharp` is exercised across the
full matrix:

| Control | Expected state | Transport | Journal effect |
|---|---|---|---|
| all absent, no prior attempt | `symbol-upload-not-attempted` → upload authorized | 1 | `attempt-initiated` + `upload-accepted` |
| all absent, prior attempt | `symbol-upload-outcome-unknown` → hold | 0 | hold only |
| net8.0 only present | `symbol-state-requires-manual-reconciliation` → hold | 0 | hold only |
| net10.0 only present | `symbol-state-requires-manual-reconciliation` → hold | 0 | no `attempt-initiated`, no `upload-accepted` |
| partial, ambiguous prior attempt | `symbol-state-requires-manual-reconciliation` → hold | 0 | hold only |
| partial, accepted prior upload | `symbol-state-requires-manual-reconciliation` → hold | 0 | hold only |
| all matching | `symbols-available-and-verified` | 0 | verified |
| conflicting PDB | `symbols-inconsistent-or-conflicting` → refuse | 0 | refuse |
| mixed matching + unavailable | `symbol-state-requires-manual-reconciliation` → hold | 0 | hold only |
| all lookups unavailable | `symbol-state-requires-manual-reconciliation` → hold | 0 | hold only |
| inconsistent journal | refuse | 0 | refuse, no transport |
| recorded partial hold, later run | refuse | 0 | refuse, no transport |

The "all absent, no prior attempt" control asserts **exactly one** transport
invocation, so the correction does not disable legitimate first publication.
Every partial-availability control asserts **exactly zero**.

### Count genericity (one-of-N and N-1)

The two authorized packages each carry exactly two expected PDBs. To exercise
the N-1 and one-of-N cases against a genuinely larger expected inventory, a
synthetic three-PDB symbol package is used. The synthetic fixture reuses the
accepted PDB bytes under three distinct symbol keys; it is a local, non-public
fixture and was never uploaded.

| Control | Expected PDBs | Present | Expected state | Transport |
|---|---|---|---|---|
| one-of-3 | 3 | 1 | hold, manual reconciliation | 0 |
| N-1 of 3 | 3 | 2 | hold, manual reconciliation | 0 |
| mixed matching + conflicting + absent | 3 | mixed | refuse | 0 |

Evidence: `evidence/symbol-recovery-controls.json`,
`evidence/symbol-recovery-evidence/*.json`.

---

## 7. Regressions

All pre-existing controls were re-executed against the successor and pass
unchanged.

| Control suite | Result | Evidence |
|---|---|---|
| Original producer controls | 19/19 | `evidence/producer-19.json` |
| Archive / payload / signature controls | 11/11 | `evidence/producer-archive.json` |
| Publication recovery controls | 21/21 | `evidence/producer-recovery.json` |
| Journal and completion controls | 5/5 | `evidence/producer-journal.json` |
| GitHub journal provider controls | 2/2 | `evidence/producer-github-journal.json` |
| Workflow input safety controls | 21/21 | `evidence/producer-input-safety.json` |
| Workflow lock verification | pass, 18/18 blobs | `evidence/identity-verification.json` |
| Targeted symbol recovery controls (new) | 27/27 | `evidence/symbol-recovery-controls.json` |

Total: **106 controls, 106 passed, 0 failed.**

The F-01, F-02 and F-04 applicable controls are the archive, recovery, journal
and workflow-input-safety suites above; all remain green, so the correction is
confined to the symbol classification path.

---

## 8. Artifact and manifest verification

| Subject | Result |
|---|---|
| Four accepted artifact SHA-256 values | exact, unchanged |
| Four accepted artifact Git blobs | exact, unchanged |
| Independent R1 package 83-entry manifest | 83/83 pass, unchanged |
| Original independent 42-entry `SHA256SUMS.txt` | 42/42 pass |
| Successor 61-entry remediation manifest | 61/61 pass |
| Historical 27-entry publication-record manifest at baseline | 27/27 pass |
| Historical 27-entry manifest at reviewed HEAD | 25/27 exact, 2 expected supersessions (`README.md`, `publication-workflow.lock.json`) |
| Workflow lock | 18/18 blobs pass |

The two historical-27 supersessions are the intentionally superseded
publication note and the successor workflow lock, already recorded
independently in the preserved R1 qualification package. The set of superseded
paths is asserted explicitly rather than counted as an unexplained failure;
any other divergence would fail the verification.

| Artifact | SHA-256 |
|---|---|
| `DogwoodSharp.0.1.0-preview.1.nupkg` | `384e013a236bfcb9b761a92ff861f0df54b2e8a736a5f2c1fb778268307b1911` |
| `DogwoodSharp.0.1.0-preview.1.snupkg` | `e35ae30ef409b44402f32361dcec800a57b7499cd610e2345773d6adafbad563` |
| `DogwoodSharp.CedarSharp.0.1.0-experimental.1.nupkg` | `3d882e6be062ed998cf05e485b06dee4868819785e22fdf702d5050ba306daa4` |
| `DogwoodSharp.CedarSharp.0.1.0-experimental.1.snupkg` | `49cefe0d69af687659c60decb141c56a1773b0583784586cd3ee09e5ea1803fd` |

No rebuild, repack, re-signing or artifact transformation was performed. The
product source, native source, product tests, dependency versions and
dependency locks were not modified.

Evidence: `evidence/identity-verification.json`.

---

## 9. Fresh hosted dry-run

Run `46182737860`, attempt 1, at successor SHA
`a26bc1d6ebbec2423a04571336fa606c2847d84e`:

- `verify` job `141095749475` — **success**;
- `publish` job `141095854481` — **skipped, zero steps**;
- input validation, workflow input safety and workflow lock steps success;
- the `NUGET_USER` live step was skipped;
- the hosted log contains **no** `nuget push`, `dotnet nuget push`,
  `NuGet/login`, `getIDToken`, `OIDC`, `NUGET_USER`, `api-key`,
  `dotnet nuget delete` or `dotnet nuget remove` occurrence;
- every `upload` mention in the hosted log belongs to the Actions
  publication-plan artifact upload — 44 mentions, 0 outside that category;
- plan artifact `15278515873`, digest
  `sha256:83d93b3a053b7e8a7092655d57846ff4ea4974f4a2f4c78d0f4501796eb5c016`;
- downloaded plan SHA-256
  `4212a5ed814da84a8750b81498e1d03737f4706048bc85e981f27b5f815ead01` —
  byte-identical to the plan produced by the independent R1 hosted dry-run,
  which demonstrates that the correction did not alter the publication plan;
- the plan records `dryRun=true`, `credentialsRequested=false`,
  `uploadPerformed=false`, `rebuilt=false`, `repacked=false`.

Evidence: `evidence/hosted-dry-run.json`, `evidence/hosted/publication-plan.json`,
`evidence/hosted/source-metadata.json`, `evidence/hosted/hosted-run.log`.

---

## 10. Modified-file inventory

Implementation (2 files, 26 added lines):

- `scripts/publication/Reconcile-Publication.ps1` — the partial-availability
  branch and the three new reconciliation-row fields (+15 lines).
- `scripts/publication/Invoke-PublicationOperation.ps1` — the durable
  `manual-reconciliation-required` record (+11 lines).

Tests and test support:

- `scripts/publication/tests/Test-PublicationSymbolRecovery.ps1` (new) — the 27
  targeted controls.
- `scripts/publication/tests/Mock-PublicationRegistry.ps1` — optional per-PDB
  `rules` override so a single PDB can be conflicted or made unavailable
  independently of the others (backward compatible; the default behaviour is
  unchanged).

Bound control and operator documentation:

- `docs/reviews/dogwood-sharp-pub-prep-01/publication-workflow.lock.json` —
  the two successor publication blobs.
- `docs/release-operations.md` — the symbol-state table now states the
  corrected semantics.

This record:

- `docs/reviews/dogwood-sharp-pub-remed-01-r1/` (this append-only record).

No workflow file, no product source, no dependency and no artifact was
modified.

---

## 11. Preserved residual limitations

The following owner-accepted residual limitations are unchanged by this
commission and are preserved explicitly:

1. **Journal truncation and rollback by a repository administrator are outside
   the agreed threat model.** The journal hash chain detects modification of
   committed records but does not detect tail truncation or rollback to an
   earlier valid prefix, because the chain is anchored only to a mutable
   branch. The repository owner/admin remains the explicit trust boundary.
   If the owner later requires tamper-evidence against administrators, the
   journal head must be anchored to a protected reference or an external
   witness.
2. **No pinned repository certificate fingerprint.** The production verifier
   requires a valid trusted **Repository** signature but does not pin a
   specific NuGet.org repository certificate fingerprint.
3. **Publication is bounded by artifact retention ending
   `2027-02-25T19:00:24Z`.** The workflow retrieves the original source Actions
   artifact by run/artifact identity and has no fallback to the committed
   copies. Publication after that expiry requires an authenticated archival
   fallback or a separately qualified retention path.
4. **No independent human administrative approval is required.** The
   `nuget-publication` environment requires a reviewer who is the owner,
   self-approval is enabled and administrator bypass is enabled. `main` is
   unprotected and has no rulesets. Independent *technical* requalification is
   required; independent human administrative approval is not, under the agreed
   solo-maintainer model.

These are bounded, previously accepted qualifications. None of them is a
publication-safety failure under the accepted threat model, and none is
altered by this commission.

---

## 12. Owner-side prerequisites (unchanged, still open)

1. Configure NuGet Trusted Publishing for repository
   `jenolaszlo-sketch/dogwood-sharp`, workflow `.github/workflows/publish.yml`,
   environment `nuget-publication`, for the two package IDs.
2. Set `NUGET_USER` to the NuGet profile username (currently unset).
3. Confirm account ownership or first-publication permission for `DogwoodSharp`
   and `DogwoodSharp.CedarSharp`.
4. Preserve the original source Actions artifact before `2027-02-25`, or
   qualify an authenticated archival fallback.
5. Protect `main` and the publication workflow/verifier/lock/environment
   settings against unauthorized writes; decide whether to retain administrator
   environment bypass and owner self-approval.
6. Decide whether repository-admin journal rollback/truncation is inside the
   threat model.
7. Create a live `OWNER-AUTHORIZATION-PUBLICATION.json` only after R2
   requalification and a separate owner decision.
8. Do not create a long-lived NuGet API key as a fallback.

---

## 13. R2 independent delta requalification handoff

The independent requalifier should:

1. verify the preserved R1 package 83-entry manifest again and confirm it is
   unchanged;
2. verify the successor publication workflow and lock blobs, and confirm the
   two changed implementation blobs are exactly
   `d4650924294ac4cbb9a89607d14d6aedd30c6586`
   (`Reconcile-Publication.ps1`) and
   `dfa6845122ab2f8afdfd52dd583e2aedd1b6ff9e`
   (`Invoke-PublicationOperation.ps1`);
3. rerun the R1-F03-01 reproducer against the rejected baseline revision
   `141f85e` and confirm it still fires with exactly one transport invocation;
4. rerun the same reproducer against the successor `a26bc1d` and confirm zero
   transport invocations, no `attempt-initiated` and no `upload-accepted` for
   the symbol operation;
5. run `scripts/publication/tests/Test-PublicationSymbolRecovery.ps1` and
   compare the 27-control result, including the exact transport-count
   assertions and the synthetic three-PDB one-of-N / N-1 cases;
6. run the six evidence scripts under `scripts/publication/tests/` and compare
   the pass counts (19, 11, 21, 5, 2, 21);
7. verify the hosted dry-run `46182737860` on the exact successor revision,
   including that the publish job was skipped with zero steps and that no
   credential, OIDC token, NuGet login or push appears in the hosted log;
8. verify the four accepted artifact hashes and the absence of product-source
   changes;
9. independently decide whether the successor is ready for a separate owner
   publication authorization.

The R2 requalifier must issue its own disposition. This record does not
self-qualify the successor and does not close R1-F03-01.

---

## 14. Authority exclusions

This commission did not and does not authorize:

- actual NuGet publication;
- symbol publication;
- production OIDC credential acquisition;
- live owner-publication authorization record creation;
- release tagging;
- GitHub release publication;
- product requalification;
- dependency upgrades;
- new development stages;
- destructive repository cleanup.

No public package or symbol was uploaded. No production credential was
acquired. No release was tagged and no GitHub release was published.

---

## 15. Evidence index

- `evidence/identity-verification.json` — identities, manifests, artifact
  blobs, workflow lock, changed-file inventory.
- `evidence/reproduction/baseline-partial-symbol-probe.json` — R1-F03-01
  reproduction on the rejected baseline.
- `evidence/reproduction/successor-partial-symbol-probe.json` — the successor
  run of the derived probe.
- `evidence/reproduction/successor-original-probe.json` — the successor run of
  the **unchanged** preserved original probe.
- `evidence/reproduction/journal-comparison.json` — baseline and successor
  journal sequences, transport logs and mock registry requests side by side.
- `evidence/reproduction/PartialSymbolProbe-Derived.ps1` — the derived probe
  and the statement of its single behavioural edit.
- `evidence/symbol-recovery-controls.json` — the 27 targeted controls.
- `evidence/symbol-recovery-controls.log` — the control run log.
- `evidence/symbol-recovery-evidence/*.json` — per-control evidence.
- `evidence/producer-19.json`, `producer-archive.json`,
  `producer-recovery.json`, `producer-journal.json`,
  `producer-github-journal.json`, `producer-input-safety.json` — the
  pre-existing control suites re-executed against the successor.
- `evidence/hosted-dry-run.json` — the fresh hosted dry-run record and log
  scan.
- `evidence/hosted/` — the downloaded hosted plan, source metadata and full
  hosted log.
- `manifest.sha256` — the append-only evidence manifest of this package.

The manifest lists every file of this package except the manifest itself, in a
stable sorted order, over the exact bytes Git stores. It is verified to cover
the package completely: 92 entries, 0 failures, 0 unlisted files, 0 listed but
absent files. The manifest is canonical over committed Git blob bytes, as
required by `.gitattributes`; the working-tree copies were restored to those
same bytes, so the disk and the blob agree for every entry and both forms of
verification pass.

This package is mirrored to
`C:\Users\Laszlos\source\repos\Solo\dogwood-sharp-pub-remed-01-r1\`, together
with the two verification scripts that produced the manifest and the identity
report. The mirror was re-verified against the same manifest: 92/92 entries
pass, with no unlisted or absent file. The scripts directory is tooling, not
evidence, and is therefore not listed in the manifest.
