# BASELINE-RECONCILIATION.md — R2 baseline, successor and identity reconciliation

Commission: `DOGWOOD-SHARP-PUB-REMED-01-R2`  
Qualification date: 2026-11-29  
Repository HEAD at review time: `2828c84d79ed5eb01ce84a4b42e027903a489a1d`

## 1. Exact commit/tree/blob identities

These identities were resolved directly from the Git object database, not from
the producer narrative.

| Subject | Commit | Tree | Notes |
|---|---|---|---|
| R2 handoff | `2828c84d79ed5eb01ce84a4b42e027903a489a1d` | `fe301f9121a51012a5bc237be6d40c7d8cf85b27` | subject of requalification |
| Remediation implementation candidate | `a26bc1d6ebbec2423a04571336fa606c2847d84e` | `6b35c38ced8c9b0cd3586a2eb884510b29bdce1d` | first commit that carries the correction |
| Producer-declared implementation tree | — | `82e07f1cbd6beea9e5cf60f6d6cbb60ee6aee85d` | **does not exist** |
| Rejected independent R1 baseline | `141f85e948da6298d479fb843901b88343de1967` | `612de7c1bea684b87cd434569f1b4c70558041ab` | defect-bearing revision |
| Canonical original baseline | `6f21032cf0ff27cd994a79459359c979482546e1` | `c1cc11abc77809072dcda38a03124c179749e12d` | historical publication record |
| Accepted release candidate | `58b0a3332391d85cdf19fd7b794d79516d2ecdfe` | `4c535ac8640ec5a1086d0956017e80b63850ef98` | unchanged |

Evidence: `evidence/identity/object-identities.txt`,
`evidence/identity/identity-reconciliation.json`.

## 2. Nonexistent declared tree

The producer package states:

- `README.md:53` — “Remediation implementation tree
  `82e07f1cbd6beea9e5cf60f6d6cbb60ee6aee85d`”;
- `R2-HANDOFF.md:50` — “Remediation implementation
  `a26bc1d6ebbec2423a04571336fa606c2847d84e` / tree
  `82e07f1cbd6beea9e5cf60f6d6cbb60ee6aee85d`”.

Independent resolution found:

- `a26bc1d^{tree}` resolves to
  `6b35c38ced8c9b0cd3586a2eb884510b29bdce1d`;
- `git cat-file -e 82e07f1cbd6beea9e5cf60f6d6cbb60ee6aee85d` returns a nonzero exit
  code;
- the repository contains 2905 Git objects under `--batch-all-objects`;
- **0** objects begin with the prefix `82e07f1`;
- the declared value is therefore not a valid object, not an abbreviated valid
  object, and not a stale object outside the repository.

This is recorded as blocking finding `R2-F01`. It is an evidence-integrity
failure in the producer package, not a demonstration that the implementation
commit or executable blobs are fake. The opposing blobs are real and independently
resolved as follows.

## 3. Executable implementation continuity

| File | Baseline blob `141f85e` | Candidate blob `a26bc1d` | Handoff blob `2828c84` |
|---|---|---|---|
| `scripts/publication/Reconcile-Publication.ps1` | `cbe26ac69f60e985f93b7fba90cb4177b9c2db41` | `d4650924294ac4cbb9a89607d14d6aedd30c6586` | `d4650924294ac4cbb9a89607d14d6aedd30c6586` |
| `scripts/publication/Invoke-PublicationOperation.ps1` | `ef1b6b8b6d86320b946af4c69360ed79efc4aa95` | `dfa6845122ab2f8afdfd52dd583e2aedd1b6ff9e` | `dfa6845122ab2f8afdfd52dd583e2aedd1b6ff9e` |

The two executable blobs are identical at `a26bc1d` and `2828c84`. The candidate
parent is `141f85e`, so the correction is the direct child of the rejected
baseline.

`git diff --name-only a26bc1d 2828c84` yields 14 files. Every path begins with
`docs/reviews/dogwood-sharp-pub-remed-01-r1/`; no executable, workflow,
dependency, product source or artifact file changed after the implementation
commit.

`git diff --name-only 141f85e 2828c84` yields 99 files. Excluding the R1 record
directory leaves exactly the six declared implementation/control changes:

1. `docs/release-operations.md`
2. `docs/reviews/dogwood-sharp-pub-prep-01/publication-workflow.lock.json`
3. `scripts/publication/Invoke-PublicationOperation.ps1`
4. `scripts/publication/Reconcile-Publication.ps1`
5. `scripts/publication/tests/Mock-PublicationRegistry.ps1`
6. `scripts/publication/tests/Test-PublicationSymbolRecovery.ps1`

Line-count reconciliation over `141f85e..a26bc1d`:

| File | Added | Removed |
|---|---:|---:|
| `docs/release-operations.md` | 12 | 2 |
| `docs/reviews/dogwood-sharp-pub-prep-01/publication-workflow.lock.json` | 2 | 2 |
| `scripts/publication/Invoke-PublicationOperation.ps1` | 11 | 0 |
| `scripts/publication/Reconcile-Publication.ps1` | 15 | 0 |
| `scripts/publication/tests/Mock-PublicationRegistry.ps1` | 13 | 1 |
| `scripts/publication/tests/Test-PublicationSymbolRecovery.ps1` | 767 | 0 |

The two changed implementation files total 26 added lines, matching the producer
inventory.

Evidence: `evidence/identity/baseline-to-handoff-files.txt`,
`evidence/identity/candidate-to-handoff-files.txt`,
`evidence/identity/implementation-numstat.txt`.

## 4. Artifact reconciliation

All four accepted publication artifacts are unchanged both as SHA-256 values and
as Git blobs from `141f85e` through `2828c84`:

| Artifact | SHA-256 | Baseline blob | Handoff blob |
|---|---|---|---|
| `DogwoodSharp.0.1.0-preview.1.nupkg` | `384e013a236bfcb9b761a92ff861f0df54b2e8a736a5f2c1fb778268307b1911` | `e170b570d135daba27d4dbe30beffc196a36cc65` | same |
| `DogwoodSharp.0.1.0-preview.1.snupkg` | `e35ae30ef409b44402f32361dcec800a57b7499cd610e2345773d6adafbad563` | `2058064d42b1c2bbc30e90ea809f902ec370621e` | same |
| `DogwoodSharp.CedarSharp.0.1.0-experimental.1.nupkg` | `3d882e6be062ed998cf05e485b06dee4868819785e22fdf702d5050ba306daa4` | `b39f143d2d9a2fcc16eff08952abcc265c4663ff` | same |
| `DogwoodSharp.CedarSharp.0.1.0-experimental.1.snupkg` | `49cefe0d69af687659c60decb141c56a1773b0583784586cd3ee09e5ea1803fd` | `0685c3d8851a39d51aa906f5f03c64290f177388` | same |

No rebuild, repack, re-signing or artifact transformation occurred.

## 5. Manifest reconciliation

| Manifest / verification | Result |
|---|---|
| Producer R1 package 92-entry manifest, committed blob bytes at handoff | 92/92 matched, 0 failures |
| Producer R1 package 92-entry manifest on disk | 92/92 matched, 0 failures |
| Preserved independent R1 83-entry manifest | 83/83 matched, 0 failures |
| Original independent 42-entry package | 42/42 matched, 0 failures |
| `dogwood-sharp-pub-remed-01` 61-entry successor package | 61/61 matched, 0 failures |
| Historical 27-entry publication record at canonical baseline `6f21032` | 27/27 matched, 0 failures |
| Historical 27-entry at rejected baseline `141f85e` | 25/27 matched; supersessions exactly `README.md`, `publication-workflow.lock.json` |
| Historical 27-entry at handoff `2828c84` | 25/27 matched; supersessions exactly `README.md`, `publication-workflow.lock.json` |
| Producer R1 package coverage at handoff | 92 listed, 92 committed, 0 unlisted, 0 listed-but-absent |
| Publication workflow lock | `PUBLICATION_WORKFLOW_LOCK=VERIFIED`, 18 files |

The two historical-27 supersessions are the intentionally updated publication
README and workflow lock, already recorded independently in the preserved R1
package. R2 treats them as bounded supersessions, not as unexplained failures;
any third divergence would fail verification.

Evidence: `evidence/identity/manifest-verification.json`,
`evidence/identity/manifest-verification.log`,
`evidence/identity/workflow-lock.log`.

## 6. Baseline probe reconciliation

### Primary independent evidence

R2 ran the unchanged preserved reproducer
`PartialSymbolProbe-Original.ps1` against a pristine `141f85e` worktree with a
private mock registry and controlled transport stub. Facts are from the raw
transport log, raw operation files, and journal file, not from the probe JSON:

- transport invocation count: **1**;
- transport command:
  `nuget push D:\dogwood-sharp-qual-r2-work\baseline-tree\docs\reviews\dogwood-sharp-pub-prep-01\artifacts\DogwoodSharp.0.1.0-preview.1.snupkg --source https://api.nuget.org/v3/index.json`;
- operation stdout:
  `PUBLICATION_OPERATION=2 TRANSPORT=symbols FILE=DogwoodSharp.0.1.0-preview.1.snupkg`
  and
  `PUBLICATION_OPERATION=2 INCOMPLETE=symbol-indexing-pending`;
- journal records: 8, valid;
- `attempt-initiated` for operation 2: present;
- `upload-accepted` for operation 2: present.

Journal sequence:

| Sequence | Event | State | Operation |
|---:|---|---|---|
| 1 | `journal-initialized` | `binding-verified` | — |
| 2 | `attempt-initiated` | `publication-attempt-initiated` | 1 package |
| 3 | `upload-accepted` | `accepted-by-publication-endpoint-but-not-yet-visible` | 1 package |
| 4 | `published-verified` | `published-and-verified-matching` | 1 package |
| 5 | `reconciliation-observed` | `published-and-verified-matching` | 2 symbols |
| 6 | `attempt-initiated` | `publication-attempt-initiated` | 2 symbols |
| 7 | `upload-accepted` | `accepted-by-publication-endpoint-but-not-yet-visible` | 2 symbols |
| 8 | `reconciliation-observed` | `symbol-indexing-pending` | 2 symbols |

### Producer R1 baseline evidence

The producer R1 baseline JSON reports the same observable facts: exit code 2,
stdout with `TRANSPORT=symbols` and `INCOMPLETE=symbol-indexing-pending`, one
transport invocation, valid journal, last event `reconciliation-observed`. R2
reconciles it to the independent run.

### Probe-hang explanation

The original probe hangs only after all safety observations have been written and
only when the transport log is non-empty. Windows PowerShell 5.1 returns
ETS-augmented strings from `Get-Content`; those objects carry `PSProvider`, which
reaches live session state and makes the probe's final `ConvertTo-Json`
non-terminating. R2 imposed a 240-second hard timeout and recorded the hang as an
observation while reading the transport count from the raw log.

On the successor, the transport log is empty, so the same original probe completes
and writes JSON. That asymmetry confirms the hang belongs to the probe's
serialization step, not to the publication implementation.

### Derived projection review

The producer's derived reproducer differs from the unchanged original by exactly
one behavioural line plus default output/work paths:

```diff
-if (Test-Path $transportLog) { $transport = @(Get-Content $transportLog | Where-Object { $_.Trim().Length -gt 0 }) }
+if (Test-Path $transportLog) { $transport = @(Get-Content $transportLog | Where-Object { $_.Trim().Length -gt 0 } | ForEach-Object { [string]$_ }) }
```

The added `[string]$_` projection occurs only in the serialization step. It cannot
change the classified symbol state, the journal state, the transport invocation
count or the exit code, because those values are captured before serialization.
The default path changes redirect output away from the preserved R1 evidence.

Evidence: `evidence/reproduction/derived-probe.diff`,
`evidence/reproduction/PartialSymbolProbe-Original.ps1`,
`evidence/reproduction/PartialSymbolProbe-Derived.ps1`,
`evidence/reproduction/Run-Probe.ps1`.

## 7. Successor probe reconciliation

R2 ran the unchanged original probe against `2828c84`:

- elapsed time 23.19 seconds;
- exit code 2;
- transport invocation count: **0**;
- journal records: 7, valid;
- operation state:
  `symbol-state-requires-manual-reconciliation`;
- JSON artifact written;
- `observedSafeBehaviour`: true.

Successor journal sequence:

| Sequence | Event | State | Operation |
|---:|---|---|---|
| 1 | `journal-initialized` | `binding-verified` | — |
| 2 | `attempt-initiated` | `publication-attempt-initiated` | 1 package |
| 3 | `upload-accepted` | `accepted-by-publication-endpoint-but-not-yet-visible` | 1 package |
| 4 | `published-verified` | `published-and-verified-matching` | 1 package |
| 5 | `reconciliation-observed` | `published-and-verified-matching` | 2 symbols |
| 6 | `manual-reconciliation-required` | `manual-reconciliation-required` | 2 symbols |
| 7 | `reconciliation-observed` | `symbol-state-requires-manual-reconciliation` | 2 symbols |

This is the mandated replacement of the baseline's unsafe sequence: R1-F03-01 was
an automatic upload of a partial symbol set, and the successor records a
durable manual-reconciliation hold instead.

## 8. Hosted run reconciliation

Hosted run `46182737860` was dispatched at implementation SHA
`a26bc1d6ebbec2423a04571336fa606c2847d84e`:

- raw run metadata: `evidence/hosted/run.json`;
- full log: `evidence/hosted/hosted-run.log`;
- plan: `evidence/hosted/publication-plan.json`, SHA-256
  `4212a5ed814da84a8750b81498e1d03737f4706048bc85e981f27b5f815ead01`;
- source metadata: `evidence/hosted/source-metadata.json`, SHA-256
  `94d718069672ebb9b3ebc24354f0d07878260939a4e66b96fb6d9d0d52138122`;
- verify job: `141095749475`, success, 14 steps;
- publish job: `141095854481`, skipped, 0 steps;
- plan digest matches the producer R1 hosted plan and the preserved original
  independent R1 hosted plan;
- hosted log is byte-identical to the producer committed hosted log;
- plan records `dryRun=true`, `credentialsRequested=false`,
  `uploadPerformed=false`.

## 9. Repository-state reconciliation

Before adding this R2 package, the repository was at
`2828c84d79ed5eb01ce84a4b42e027903a489a1d`, matching `origin/main`, with a clean
tracked tree. The only untracked entries were the five pre-existing leftovers:

```
artifacts-downloaded/
console.log
dispatch.json
lifecycle-corrected-reference.json
observations-corrected-reference.json
```

R2 adds only the new evidence directory
`docs/reviews/dogwood-sharp-pub-remed-01-r2/`; it does not modify the producer R1
package, the sealed evidence, the workflow lock, the accepted artifacts, or the
production implementation.