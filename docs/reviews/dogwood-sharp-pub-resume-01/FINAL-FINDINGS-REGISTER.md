# DOGWOOD-SHARP-PUB-RESUME-01 — Final findings register

Date: 2026-12-01  
Commission: `DOGWOOD-SHARP-PUB-RESUME-01`

## 1. Findings

| ID | Finding | Severity | Status |
|---|---|---|---|
| `RESUME-F01` | The first resume run created an operation 1 manual gate after 60-minute escalation before rechecking public visibility, even though the package was already publicly visible. | Mandatory implementation defect | Corrected in `3ebbaf8ee2b75edab8a6fb1f144943918fb5b39c` |
| `RESUME-F02` | Operation 1 remains gated by a durable `manual-reconciliation-required` record left by `RESUME-F01`. | Mandatory publication gate | Open; owner reconciliation required |
| `RESUME-F03` | Operations 2–4 are not yet published; symbol and CedarSharp publication remain outstanding. | Publication incomplete | Open |

## 2. Successful results

- Resumable implementation is implemented and regression-qualified.
- Resume controls: 12/12 passed.
- Recovery controls: 21/21 passed.
- Symbol recovery controls: 27/27 passed.
- Original publication controls: 19/19 passed.
- Archive controls: 11/11 passed.
- Hosted non-production verification at `3ebbaf8…`: success.
- NuGet Trusted Publishing OIDC exchange: successful.
- `DogwoodSharp 0.1.0-preview.1`: publicly published, repository-signed, and
  payload-matching.

Total controls verified after correction: 90.

Raw evidence: `evidence/regression/`.

## 3. Residual limitations and owner action

- The durable manual gate cannot be cleared by automatic retry.
- Owner reconciliation must explicitly authorize continuing operation 1 despite
  the existing durable manual record, or authorize a separately qualified
  reconciliation.
- After owner reconciliation, resume operations 2–4 under the corrected
  implementation.
- Do not tag or release until all four operations are verified.

## 4. Prohibited actions not performed

- No production implementation was weakened.
- No journal record was deleted or rewritten.
- No new artifact was rebuilt or substituted.
- No public release tag or GitHub release was created.