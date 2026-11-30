# DOGWOOD-SHARP-PUB-REMED-01-R2-F01 — Findings register

Commission: `DOGWOOD-SHARP-PUB-REMED-01-R2-F01`  
Date: 2026-11-30  
Scope: identity correction and scoped delta verification. This register
distinguishes the historical R2 finding from its corrected status.

## 1. Findings

### `R2-F01` — Historical finding: false remediation implementation tree

- **Original severity:** mandatory identity contradiction.
- **Historical status:** open and blocking at R2 disposition `C`.
- **Root claim:** `DOGWOOD-SHARP-PUB-REMED-01-R1` declared
  `82e07f1cbd6beea9e5cf60f6d6cbb60ee6aee85d` as the implementation tree of
  `a26bc1d6ebbec2423a04571336fa606c2847d84e`.
- **Corrected status:** corrected and independently verified by this commission.
- **Corrected identity:** tree `6b35c38ced8c9b0cd3586a2eb884510b29bdce1d`.
- **Closure recommendation:** R2-F01 closure is recommended.

The original finding remains in historical evidence unchanged. This register does
not delete or reinterpret it.

### `R2-F01-C` — Correction record

- **Status:** pass.
- **Claim:** the correction identifies the exact historical source, withdraws the
  false tree, records the independently resolved tree, and preserves all
  historical evidence.
- **Historical sources corrected:**
  - `docs/reviews/dogwood-sharp-pub-remed-01-r1/README.md:53`;
  - `docs/reviews/dogwood-sharp-pub-remed-01-r1/R2-HANDOFF.md:50`.
- **Nature:** documentation/evidence correction only; no implementation change.

Evidence: `IDENTITY-CORRECTION.md`,
`IDENTITY-REFERENCE-INVENTORY.md`,
`evidence/producer/git-identity-observations.txt`.

### `R2-F01-V` — Independent scoped verification

- **Status:** pass.
- **Verifier result:** `verificationResult = PASS`.
- **Blocking discrepancies:** none.
- **Independently confirmed:**
  - corrected implementation tree;
  - false tree nonexistence (`3036` objects, `0` prefix matches);
  - executable blob identity at `a26bc1d`, `2828c84`, `37b729b`, and Phase B HEAD;
  - no production implementation change since qualified successor;
  - 92/92, 83/83, 42/42, 61/61, and 130/130 manifest integrity;
  - accepted artifacts, workflow lock and publication plan unchanged;
  - hosted run `46182737860` provenance reconciled.

Evidence: `INDEPENDENT-VERIFICATION.md`,
`evidence/independent/verification-summary.json`.

### `R1-F03-01` — Functional remediation

- **Functional status (inherited):** remediated.
- **Independently repeated in this commission:** no.
- **Applicability:** applicable to the corrected implementation identity because
  the executable blobs are unchanged.

Evidence: `EVIDENCE-INHERITANCE.md`,
`docs/reviews/dogwood-sharp-pub-remed-01-r2/`.

## 2. Observations

- The repository object count changed from `2905` in the historical R2 evidence to
  `3036` at Phase B HEAD. This is consistent with subsequent evidence-only
  commits. The false-tree prefix match count remained `0` at both observations.
- Independent R2 manifest verification handled two zero-byte reproduction
  stderr files with the empty-input SHA-256. Both entries matched; this is a
  hashing edge case, not an integrity failure.
- The Phase B evidence summary includes an empty tabular `artifactBlobComparison`
  field, while the raw artifact/workflow evidence records the actual blob-by-blob
  comparison. The determination uses the raw evidence and the boolean result.

## 3. Preserved residual qualifications

All previously accepted residual qualifications remain preserved and are not
waived or expanded:

1. Repository-admin journal truncation/rollback remains outside the accepted
   threat model.
2. No repository certificate fingerprint is pinned.
3. Publication is bounded by artifact retention ending `2027-02-25T19:00:24Z`.
4. Independent human administrative approval remains outside the requirement
   under the accepted solo-maintainer model.

## 4. Remaining release gates

Identity correction is complete, but the following gates remain outside this
commission:

- explicit owner publication authorization is still required;
- owner-side NuGet trusted publishing and account prerequisites remain open;
- no `NuGet` package or symbol publication was performed;
- no production OIDC credential was acquired;
- no live owner publication authorization was created.

No disposition in this commission constitutes owner publication authorization.