# DOGWOOD-SHARP-PUB-RESUME-01 — Implementation correction

Date: 2026-12-01  
Commission: `DOGWOOD-SHARP-PUB-RESUME-01`

## 1. Changed publication implementation

The existing publication infrastructure was extended rather than replaced:

- `scripts/publication/Invoke-PublicationOperation.ps1`
  - `accepted-by-publication-endpoint-but-not-yet-visible` and
    `symbol-indexing-pending` are durable pending states, not failures.
  - `Wait-PublicationRecognition` polls with initial 30s, maximum 120s, and a
    20-minute per-execution visibility window.
  - acceptance escalation uses a 60-minute threshold.
  - current public visibility is reconciled before escalation or window expiry,
    so a delayed-visible accepted package is verified without a manual gate.
  - an expired polling window remains a resumable pending state and never
    triggers a second upload.
  - unknown attempts are never automatically retried; if public evidence appears,
    they are verified without re-upload.
- `scripts/publication/Resume-PublicationPlan.ps1`
  - resumes authorized operations from the durable journal through existing CI;
  - skips operations already verified;
  - continues independent operations after symbol-pending states, while stopping
    dependent operations;
  - persists state through the existing journal before and after each operation.
- `.github/workflows/publish.yml`
  - adds a `resume` workflow-dispatch input;
  - replaces four fixed operation steps with the resume entry point;
  - extends publish job timeout to 95 minutes.
- `scripts/publication/tests/Test-PublicationResumeControls.ps1`
  - adds deterministic controls for immediate visibility, delayed visibility,
    timeout-plus-later-verification, verification before escalation, unknown
    outcomes, HTTP 409/429/503, conflicts, partial symbols, authorization
    mismatch, artifact identity mismatch, and the resume entry point.
- `scripts/publication/tests/Test-PublicationRecovery.ps1`
  - passes bounded polling parameters into the existing recovery harness.

Production identity at final evidence commit:

| File | Blob |
|---|---|
| `scripts/publication/Invoke-PublicationOperation.ps1` | `caf2baa4774096447c20b0f8b4164863b0969330` |
| `scripts/publication/Resume-PublicationPlan.ps1` | `7dd1d74f2e3beb527e3381604b44e5b697645ad4` |
| `.github/workflows/publish.yml` | `4416d6829399388172472ec852835ecaca1b7135` |
| `scripts/publication/Reconcile-Publication.ps1` | `d4650924294ac4cbb9a89607d14d6aedd30c6586` |

## 2. Defect discovered and corrected during this commission

The first production resume run recorded `manual-reconciliation-required` for
operation 1 because the implementation evaluated the 60-minute escalation clock
before checking current public visibility. The package had already become
publicly visible, but the operation was gated before re-reconciling it.

Evidence: `evidence/production/run.log`,
`evidence/production/publication-state-journal.jsonl`.

Correction: public visibility is now checked first. Escalation and window expiry
apply only after a still-pending or inconclusive observation. This correction is
covered by the new control
`accepted-visible-verifies-before-escalation`.

No journal record was deleted or rewritten. The prior manual gate remains durable
and still requires owner reconciliation.