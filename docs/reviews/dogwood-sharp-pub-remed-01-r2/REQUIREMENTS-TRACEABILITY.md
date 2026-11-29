# REQUIREMENTS-TRACEABILITY.md — commission requirement-by-requirement status

Commission: `DOGWOOD-SHARP-PUB-REMED-01-R2`  
Qualification date: 2026-11-29  
Qualification HEAD: `2828c84d79ed5eb01ce84a4b42e027903a489a1d`

Status legend: **PASS** — independently reproduced and no defect found.
**FAIL** — independently reproduced and a blocking defect exists.

| # | Commission requirement | Independent result | Evidence |
|---:|---|---|---|
| 1 | Treat all producer conclusions as unverified claims requiring independent reproduction. | PASS — every producer identity, manifest, control count, hosted-run claim, and reproduction result was independently re-derived. One producer identity claim failed. | `evidence/identity/identity-reconciliation.json`, `evidence/identity/manifest-verification.json` |
| 2 | Resolve exact commit/tree/blob identities for handoff `2828c84`, implementation candidate `a26bc1d`, and baseline `141f85e`. | PASS for resolution — exact trees and blobs resolved. FAIL for the producer-declared implementation tree: `82e07f1…` does not exist; real tree is `6b35c38c…`. | `evidence/identity/object-identities.txt`, `evidence/identity/identity-reconciliation.json` |
| 3 | Confirm executable publication implementation is identical across the three hands. | PASS — `Reconcile-Publication.ps1` and `Invoke-PublicationOperation.ps1` blobs are identical at `a26bc1d` and `2828c84`. | `evidence/identity/identity-reconciliation.json` |
| 4 | Independently verify the 92-entry remediation evidence manifest. | PASS — 92/92 matched on disk and over committed blob bytes at handoff; coverage 92/92 with no unlisted or absent files. | `evidence/identity/manifest-verification.json` |
| 5 | Independently verify the 83-entry preserved R1 evidence manifest. | PASS — 83/83 matched. | `evidence/identity/manifest-verification.json` |
| 6 | Independently verify the four accepted artifact hashes. | PASS — all four SHA-256 values exact; all four Git blob identities unchanged. | `evidence/identity/identity-reconciliation.json` |
| 7 | Independently verify the declared six-file modification inventory. | PASS — baseline-to-handoff non-package changes are exactly the six files. | `evidence/identity/baseline-to-handoff-files.txt`, `evidence/identity/implementation-numstat.txt` |
| 8 | Confirm preservation of prior findings, qualifications and constraints. | PASS — preserved R1 package manifest unchanged; residual limitations reproduced; historical 27-entry supersessions remain exactly the two authorized paths. | `FINDINGS-REGISTER.md`, `QUALIFICATION.md` |
| 9 | Reproduce R1-F03-01 on baseline `141f85e`: partial PDB subset, incorrect transport authorization, exactly 1 invocation. | PASS — one `nuget push` of `DogwoodSharp.0.1.0-preview.1.snupkg`; journal contains operation-2 `attempt-initiated` and `upload-accepted`. | `evidence/reproduction/baseline-original-probe.runner.json`, `evidence/reproduction/baseline-transport.log`, `evidence/reproduction/baseline-journal.json` |
| 10 | Reproduce remediation on successor: `symbol-state-requires-manual-reconciliation`, 0 invocations, durable manual record, later automatic publication refused. | PASS — 0 transport invocations; 7 valid journal records; one `manual-reconciliation-required`; exit 2. | `evidence/reproduction/successor-original-probe.json`, `evidence/reproduction/successor-journal.json`, `evidence/probes/restart-bypass.json` |
| 11 | Review the preserved original probe and the derived copy; confirm the derived projection changes only serialization, not behavior, transport, or classification. | PASS — diff is exactly one `[string]$_` projection plus redirected default paths; values are captured before serialization. | `evidence/reproduction/derived-probe.diff` |
| 12 | Re-execute 27 targeted plus 79 regression controls (106 total); verify exact transport counts, not only exit codes. | PASS — 27/27 targeted, 79/79 regression, 106/106 total, 0 failed; exact transport counts are asserted by the suite and by R2 probes. | `evidence/controls/control-summary.json`, `evidence/controls/symbol-recovery-27.json`, `evidence/probes/*.json` |
| 13 | Assess the seven invariants. | PASS for all seven with exact transport evidence. | `PUBLICATION-GATE-REGISTER.md` |
| 14 | Add narrowly scoped qualification probes where existing evidence is insufficient; do not change production implementation. | PASS — four R2 probes added: restart bypass, positive first-upload control, full-availability after hold, post-upload transient partial. No production file changed. | `evidence/probes/`, `git status --short` |
| 15 | Verify hosted run `46182737860`: job success, publish job skipped with 0 steps, no OIDC/login/push, plan byte-identical to accepted R1 plan, 18 workflow-lock blobs preserved, commit-identity differences reconciled. | PASS — run successful; verify job 14 steps; publish job skipped 0 steps; plan and log byte-identical; workflow lock verified with 18 files. | `evidence/hosted/run.json`, `evidence/identity/manifest-verification.json`, `evidence/identity/workflow-lock.log` |
| 16 | Preserve, do not waive or expand, the four residual limitations. | PASS — all four preserved verbatim in substance. | `QUALIFICATION.md` |
| 17 | Do not perform prohibited actions: NuGet/symbol publication, production OIDC, live owner authorization, release tags/releases, production implementation changes, dependency changes, destructive cleanup, or modification of sealed historical evidence. | PASS — none occurred. Local probes used mock registry and transport stub only; R1 package bytes unchanged. | `evidence/identity/manifest-verification.json`, `git status` |
| 18 | Preserve the five pre-existing untracked leftovers. | PASS — `artifacts-downloaded/`, `console.log`, `dispatch.json`, `lifecycle-corrected-reference.json`, `observations-corrected-reference.json` remain untracked and untouched. | Repository state at qualification time |
| 19 | If a mandatory defect is found, document it and terminate with the appropriate disposition; do not remediate within this commission. | PASS — `R2-F01` is documented and no remediation was attempted. Historical R1 evidence was not edited. | `FINDINGS-REGISTER.md`, `QUALIFICATION.md` |

## Control-count arithmetic

Targeted suite:

- `scripts/publication/tests/Test-PublicationSymbolRecovery.ps1`: 27 passed.

Regression suites:

- `scripts/publication/Test-PublicationControls.ps1`: 19 passed.
- `scripts/publication/tests/Test-PublicationArchiveControls.ps1`: 11 passed.
- `scripts/publication/tests/Test-PublicationRecovery.ps1`: 21 passed.
- `scripts/publication/tests/Test-PublicationJournalControls.ps1`: 5 passed.
- `scripts/publication/tests/Test-PublicationGitHubJournal.ps1`: 2 passed.
- `scripts/publication/Test-WorkflowInputSafety.ps1`: 21 passed.

Regression subtotal: 19 + 11 + 21 + 5 + 2 + 21 = 79.  
Grand total: 27 + 79 = 106 passed, 0 failed.

## Transport-count reconciliation

| Run | Transport invocations |
|---|---:|
| R1-F03-01 baseline original probe at `141f85e` | 1 |
| Successor original probe at `2828c84` | 0 |
| Positive control: all absent, no durable attempt | 1 |
| Restart after recorded partial hold | 0 |
| All available after recorded manual hold | 0 |
| Post-upload transient partial: run 1 initial upload | 1 |
| Post-upload transient partial: run 2 subsequent partial | 0 |
| Post-upload transient partial: run 3 all available after hold | 0 |

The total for the three-run post-upload sequence is exactly one transport
invocation, and it occurred only during the authorized first upload.

## Overall requirement result

All functional and evidence requirements pass except requirement 2's
producer-declared implementation tree, which is contradicted by the Git object
graph. Because the commission requires exact identities, that contradiction is
mandatory and blocking. The overall disposition is therefore **C — NOT SUPPORTED;
ONE OR MORE MANDATORY IDENTITY REQUIREMENTS ARE CONTRADICTED.**