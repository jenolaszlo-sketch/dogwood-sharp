# DOGWOOD-SHARP-PUB-REMED-01-R2-F01 — Evidence inheritance

Commission: `DOGWOOD-SHARP-PUB-REMED-01-R2-F01`  
Phase: inherited functional qualification basis  
Qualified implementation identity after correction: `a26bc1d6ebbec2423a04571336fa606c2847d84e`, tree `6b35c38ced8c9b0cd3586a2eb884510b29bdce1d`

## 1. Inherited independently established R2 results

This commission inherits the following independently established R2 results. They
were produced under `DOGWOOD-SHARP-PUB-REMED-01-R2` and are treated as evidence,
not as producer claims:

- Rejected baseline `141f85e948da6298d479fb843901b88343de1967`: exactly **1**
  unauthorized transport invocation.
- Successor `2828c84d79ed5eb01ce84a4b42e027903a489a1d`: **0** transport
  invocations.
- Successor durable journal state: `symbol-state-requires-manual-reconciliation`,
  with a durable `manual-reconciliation-required` record.
- Targeted and regression controls: **106/106 passed, 0 failed**.
- Legitimate first-publication positive control: exactly **1** transport
  invocation authorized for all-absent symbols with no durable attempt.
- Restart/manual-gate probes: **0** transport invocations after a recorded hold,
  both when symbols become absent and when symbols become fully available.
- Hosted verification: run `46182737860` succeeded; publish job was skipped with
  `0` steps; no production credential, OIDC token, login, push, or publication
  occurred.
- Accepted artifact and historical evidence integrity: preserved.

## 2. Applicability to the corrected implementation identity

Phase B has completed and is recorded in `INDEPENDENT-VERIFICATION.md`. It found
no blocking identity, provenance, or evidence discrepancy. The inherited functional
results therefore remain applicable to the corrected implementation identity.

The correction withdraws only the false implementation tree declaration
`82e07f1cbd6beea9e5cf60f6d6cbb60ee6aee85d`.

The R2 functional evidence remains applicable because:

1. The reviewed implementation commit is unchanged:
   `a26bc1d6ebbec2423a04571336fa606c2847d84e`.
2. The resolved implementation tree is
   `6b35c38ced8c9b0cd3586a2eb884510b29bdce1d`.
3. The executable publication blobs are unchanged across the reviewed commits:
   - `scripts/publication/Reconcile-Publication.ps1`:
     `d4650924294ac4cbb9a89607d14d6aedd30c6586`;
   - `scripts/publication/Invoke-PublicationOperation.ps1`:
     `dfa6845122ab2f8afdfd52dd583e2aedd1b6ff9e`.
4. The false tree does not exist in the Git object database, so it cannot
   identify a different executable source tree.
5. No accepted artifact, workflow, dependency, or publication plan changed as a
   result of the correction.
6. The R2 reviewed executable code is therefore byte-identical to the code that
   produced the inherited transport, journal, control, and hosted results.

The corrected identity makes the identity chain consistent; it does not change
the bytes that R2 tested.

## 3. Limits of inheritance

This commission does **not** repeat the functional R2 campaign and does **not**
claim that any functional test was re-executed here.

The inherited results are conditional on the independent Phase B checks proving:

- the implementation commit and tree identities;
- executable blob continuity across the reviewed commits;
- no production implementation change after the reviewed successor;
- artifact, workflow, manifest, and hosted provenance integrity.

If Phase B had found any executable blob, accepted artifact, workflow, or relevant
configuration difference from the qualified identity, this commission would stop
and report the discrepancy rather than expand scope into implementation
remediation.

## 4. Preserved qualifications

The four previously accepted residual qualifications remain preserved and are
not waived or expanded:

1. Repository-admin journal truncation/rollback remains outside the accepted
   threat model.
2. No repository certificate fingerprint is pinned.
3. Publication remains bounded by artifact retention ending
   `2027-02-25T19:00:24Z`.
4. Independent human administrative approval remains outside the requirement
   under the accepted solo-maintainer model.

No disposition in this commission constitutes owner publication authorization.