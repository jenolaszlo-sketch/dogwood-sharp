# IDENTITY-REFERENCE-INVENTORY.md — affected identity references

Commission: `DOGWOOD-SHARP-PUB-REMED-01-R2-F01`  
Phase: producer correction (Phase A)  
Canonical main before correction: `37b729b42e354b1c97ce93e4932e24a25630b11d`, tree `b4724c33fbe96ea227a4805c206d2816623a5f0b`

This inventory covers the historical references affected by the withdrawal of
`82e07f1cbd6beea9e5cf60f6d6cbb60ee6aee85d`. It is generated from a direct
`git grep -n 82e07f1 HEAD` scan at the canonical main commit and is preserved
in raw form in `evidence/producer/git-identity-observations.txt`.

## 1. Authoritative false declarations

| Path | Line | Historical role | Classification | Correction effect |
|---|---:|---|---|---|
| `docs/reviews/dogwood-sharp-pub-remed-01-r1/README.md` | 53 | Authoritative producer identity statement | Incorrect identity declaration | Withdrawn; replaced by tree `6b35c38ced8c9b0cd3586a2eb884510b29bdce1d` |
| `docs/reviews/dogwood-sharp-pub-remed-01-r1/R2-HANDOFF.md` | 50 | Authoritative handoff identity statement | Incorrect identity declaration | Withdrawn; replaced by tree `6b35c38ced8c9b0cd3586a2eb884510b29bdce1d` |

These are the only two files in which the false value was asserted as the
implementation tree of `a26bc1d6ebbec2423a04571336fa606c2847d84e`.

## 2. Downstream historical references that correctly describe the false value

These records preserve the historical `R2-F01` finding. They are downstream
records, not independent declarations that the false value is correct. This
correction does **not** modify them.

| Path | Lines | Role |
|---|---|---|
| `docs/reviews/dogwood-sharp-pub-remed-01-r2/BASELINE-RECONCILIATION.md` | 16, 29, 32, 38, 41 | Records the incorrect producer declaration and its independent falsification |
| `docs/reviews/dogwood-sharp-pub-remed-01-r2/FINDINGS-REGISTER.md` | 17, 25, 26 | Records `R2-F01` as a blocking identity contradiction |
| `docs/reviews/dogwood-sharp-pub-remed-01-r2/QUALIFICATION.md` | 25, 183, 212 | Records the disposition consequence and correction recommendation |
| `docs/reviews/dogwood-sharp-pub-remed-01-r2/REQUIREMENTS-TRACEABILITY.md` | 13 | Records the identity requirement result |
| `docs/reviews/dogwood-sharp-pub-remed-01-r2/evidence/identity/Build-R2Evidence.ps1` | 96, 101 | Verification-hook constant used to test the false value for existence and prefix count |
| `docs/reviews/dogwood-sharp-pub-remed-01-r2/evidence/identity/identity-reconciliation.json` | 15 | Machine-readable record of the producer-declared tree and its nonexistence |

The object count in the historical R2 evidence was recorded as `2905` at the R2
reviewed commit. The same enumeration at the canonical main `37b729b` returns
`3026`, which reflects objective evidence added since that review. The relevant
invariant is unchanged: prefix match count for `82e07f1` is `0`.

## 3. Production and artifact references

Direct scan at canonical main found no occurrence of the false tree in:

- `scripts/`;
- `.github/`;
- publication workflow or lock data;
- accepted release artifacts;
- release notes;
- dependency manifests.

No production implementation unit, workflow rule, lock file, or artifact record
depends on the erroneous tree.

## 4. Identity ledger after correction

Authoritative identity assertions after this correction:

| Subject | Identity |
|---|---|
| Canonical main before correction | `37b729b42e354b1c97ce93e4932e24a25630b11d` / tree `b4724c33fbe96ea227a4805c206d2816623a5f0b` |
| Rejected baseline | `141f85e948da6298d479fb843901b88343de1967` / tree `612de7c1bea684b87cd434569f1b4c70558041ab` |
| Remediation implementation | `a26bc1d6ebbec2423a04571336fa606c2847d84e` / tree `6b35c38ced8c9b0cd3586a2eb884510b29bdce1d` |
| Producer handoff | `2828c84d79ed5eb01ce84a4b42e027903a489a1d` / tree `fe301f9121a51012a5bc237be6d40c7d8cf85b27` |
| Corrected implementation tree | `6b35c38ced8c9b0cd3586a2eb884510b29bdce1d` |
| Withdrawn false tree | `82e07f1cbd6beea9e5cf60f6d6cbb60ee6aee85d` — invalid; not an object in the repository |

## 5. Manifest coverage of affected files

The historical manifests remain integrity records for unchanged bytes. This
correction adds only this new
`docs/reviews/dogwood-sharp-pub-remed-01-r2-f01/` package; it does not change
any manifest entry.