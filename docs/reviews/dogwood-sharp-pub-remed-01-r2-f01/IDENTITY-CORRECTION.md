# DOGWOOD-SHARP-PUB-REMED-01-R2-F01 — Producer Identity Correction

Date: 2026-11-30  
Commission: `DOGWOOD-SHARP-PUB-REMED-01-R2-F01`  
Phase: producer correction (Phase A)  
Canonical main before this evidence-only addition: `37b729b42e354b1c97ce93e4932e24a25630b11d`, tree `b4724c33fbe96ea227a4805c206d2816623a5f0b`

This record is an append-only evidence correction. It does not modify any
historical evidence package, manifest, implementation blob, workflow artifact,
accepted release artifact, or historical disposition.

## 1. Authoritative identities resolved from Git

| Subject | Commit | Tree |
|---|---|---|
| Canonical main before correction | `37b729b42e354b1c97ce93e4932e24a25630b11d` | `b4724c33fbe96ea227a4805c206d2816623a5f0b` |
| Rejected baseline | `141f85e948da6298d479fb843901b88343de1967` | `612de7c1bea684b87cd434569f1b4c70558041ab` |
| Remediation implementation | `a26bc1d6ebbec2423a04571336fa606c2847d84e` | `6b35c38ced8c9b0cd3586a2eb884510b29bdce1d` |
| Producer handoff | `2828c84d79ed5eb01ce84a4b42e027903a489a1d` | `fe301f9121a51012a5bc237be6d40c7d8cf85b27` |

Raw observations are recorded in
`evidence/producer/git-identity-observations.txt`.

Expected executable blobs, independently confirmed at the canonical main commit:

- `scripts/publication/Reconcile-Publication.ps1`: `d4650924294ac4cbb9a89607d14d6aedd30c6586`
- `scripts/publication/Invoke-PublicationOperation.ps1`: `dfa6845122ab2f8afdfd52dd583e2aedd1b6ff9e`

## 2. Precise historical source of the incorrect declaration

The false tree value was:

```text
82e07f1cbd6beea9e5cf60f6d6cbb60ee6aee85d
```

It was authoritatively declared in exactly two historical locations:

| # | Historical record | File path | Line | Field | Erroneous value |
|---|---|---|---|---|---|
| 1 | `DOGWOOD-SHARP-PUB-REMED-01-R1` producer record | `docs/reviews/dogwood-sharp-pub-remed-01-r1/README.md` | 53 | `Remediation implementation tree` | `82e07f1cbd6beea9e5cf60f6d6cbb60ee6aee85d` |
| 2 | `DOGWOOD-SHARP-PUB-REMED-01-R1` handoff record | `docs/reviews/dogwood-sharp-pub-remed-01-r1/R2-HANDOFF.md` | 50 | `Remediation implementation` row, `/ tree` component | `82e07f1cbd6beea9e5cf60f6d6cbb60ee6aee85d` |

Direct Git evidence:

- `git cat-file -t 82e07f1cbd6beea9e5cf60f6d6cbb60ee6aee85d` returns
  `fatal: git cat-file: could not get object info`;
- the repository object enumeration contains zero objects with prefix
  `82e07f1`;
- `a26bc1d6ebbec2423a04571336fa606c2847d84e^{tree}` resolves to
  `6b35c38ced8c9b0cd3586a2eb884510b29bdce1d`.

## 3. Explicit withdrawal

The producer record of `DOGWOOD-SHARP-PUB-REMED-01-R1` hereby withdraws the
declaration that `a26bc1d6ebbec2423a04571336fa606c2847d84e` has implementation
tree `82e07f1cbd6beea9e5cf60f6d6cbb60ee6aee85d`.

The replacement identity is:

```text
a26bc1d6ebbec2423a04571336fa606c2847d84e -> tree 6b35c38ced8c9b0cd3586a2eb884510b29bdce1d
```

The erroneous value is not reinterpreted as an abbreviation, a remote object, a
stale object, or an alternate tree representation. It is simply withdrawn.

No claim is made about how the erroneous value was generated. The origin of the
value cannot be established from the Git object database or from the historical
evidence, so no origin hypothesis is recorded.

## 4. Scope and impact

The scope of the discrepancy was a documentation/evidence identity assertion. It
did not alter:

- `scripts/publication/Reconcile-Publication.ps1`;
- `scripts/publication/Invoke-PublicationOperation.ps1`;
- the accepted release artifacts;
- the publication plan;
- the hosted provenance;
- the workflow lock;
- any manifest.

The executable implementation blobs at `a26bc1d`, `2828c84`, and `37b729b` were
resolved directly from Git and match the expected blobs:

- `d4650924294ac4cbb9a89607d14d6aedd30c6586`;
- `dfa6845122ab2f8afdfd52dd583e2aedd1b6ff9e`.

Accordingly, the impact of `R2-F01` was limited to identity traceability: the
record named a tree that does not exist, but it did not identify a different
executable implementation and did not invalidate the existing byte-level blob
comparisons.

## 5. Downstream records affected by the correction

The full reference inventory is in `IDENTITY-REFERENCE-INVENTORY.md`. In summary:

- the two historical declarations above are incorrect;
- the `DOGWOOD-SHARP-PUB-REMED-01-R2` package correctly records the false value
  as a finding, evidence claim, or verification-hook constant, not as an
  authoritative identity;
- the correction does not rewrite any of those records. It supersedes the false
  declaration additively.

Downstream consumers should read the corrected identity in this record and the
independent verification record, not the sealed R1 identity statement.

## 6. Other authoritative identity declarations

No other authoritative identity declaration was found incorrect by this
correction record's direct Git checks. The identities checked and found valid
are:

- canonical main `37b729b...` -> tree `b4724c33fbe96ea227a4805c206d2816623a5f0b`;
- rejected baseline `141f85e...` -> tree `612de7c1bea684b87cd434569f1b4c70558041ab`;
- producer handoff `2828c84...` -> tree `fe301f9121a51012a5bc237be6d40c7d8cf85b27`;
- implementation commit `a26bc1d...` -> tree `6b35c38ced8c9b0cd3586a2eb884510b29bdce1d`.

The independent verification phase must confirm whether any additional identity
reference exists after the correction is committed.

## 7. Preservation and non-effect

This producer correction commit adds only evidence under
`docs/reviews/dogwood-sharp-pub-remed-01-r2-f01/`.

It preserves:

- `DOGWOOD-SHARP-PUB-REMED-01-R1` bytes and manifest;
- `DOGWOOD-SHARP-PUB-REMED-01-R2` bytes and 130-entry manifest;
- the historical R2 disposition `C`;
- the accepted artifacts and their identity;
- the preserved independent qualification packages;
- all previously accepted residual qualifications.

No release authorization, publication action, or production change is granted by
this correction.

## 8. Producer correction commit identity

This record was made at canonical main `37b729b42e354b1c97ce93e4932e24a25630b11d`
and committed as the first evidence-only Phase A commit for this commission. The
exact producer correction commit is recorded by the independent verification
record rather than by a self-referential value inside this Phase A file.