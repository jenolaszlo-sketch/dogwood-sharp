# DOGWOOD-SHARP-PUB-RESUME-01-R3 — Final findings register

Date: 2026-12-01  
Commission: `DOGWOOD-SHARP-PUB-RESUME-01`

## 1. Findings resolved

| Finding | Resolution |
|---|---|
| `RESUME-F01` — escalation preceded public reconciliation | Corrected by `3ebbaf8ee2b75edab8a6fb1f144943918fb5b39c`; published-visible operation was verified before escalation in continuation |
| `RESUME-F02` — operation 1 durable manual gate | Resolved through append-only owner-authorized journal transition in run `46608783713`; operation 1 was not reuploaded |

## 2. Findings open

| Finding | Status |
|---|---|
| `RESUME-F03` — publication remains incomplete | Open; CedarSharp symbols not verified |
| `RESUME-F04` — CedarSharp symbol package has a durable partial-symbol manual gate | Open; owner reconciliation required before any release closure |

`RESUME-F04` is the safe behavior of the qualified gate. The continuation run
observed one of two expected CedarSharp PDBs after transport, so it recorded a
manual-reconciliation requirement and stopped rather than reuploading.

## 3. Material defect assessment

No production implementation defect was newly discovered in this continuation.
The workflow successfully:

- resolved the authorized operation 1 gate;
- published operations 2–4 without rebuilding artifacts;
- verified operations 1–3;
- stopped operation 4 under the durable partial-symbol gate.

The CedarSharp symbol observations are inconsistent over time: one PDB was visible
at gate time and zero were visible in later read-only reconciliation. That
inconsistency is now a durable gate, not an automatic retry condition. It is a
blocker to release release but not a demonstration that the implementation
auto-uploaded or lost state.

## 4. Qualification state

Targeted evidence after adding manual-gate resolution:

- resume controls: 13/13 passed;
- recovery controls: 21/21 passed;
- symbol recovery controls: 27/27 passed;
- original publication controls: 19/19 passed;
- archive controls: 11/11 passed.

Hosted evidence:

- corrected dry run `46608619220`: success;
- production continuation `46608783713`: failure at incomplete state, not a
  pre-credential failure;
- NuGet OIDC exchange: successful.

Raw evidence: `evidence/regression/`, `evidence/hosted-dry-run/`,
`evidence/production/`.

## 5. Required next owner action

Do not tag or release. Poll CedarSharp symbol availability with the read-only
qualified reconciliation. If all expected PDBs become available and matching,
obtain an explicit owner-authorized append-only manual-gate resolution for
operation 4 and record `symbols-verified`. If the partial or empty symbol state
persists, investigate the symbol service before any further release action.