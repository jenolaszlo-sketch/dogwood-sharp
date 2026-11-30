# DOGWOOD-SHARP-PUB-FINAL-01-R5 — Repository state and commit boundary

Date: 2026-11-30

## 1. Authorized R5 commits

| Role | Commit |
|---|---|
| R4 accepted baseline before R5 | `53dec509d8558bd351837074b586576d71590a1b` |
| R5 owner-acceptance and preflight successor | `63f2d3a8677e40f547a2e0f6a79655af4a3776bf` |
| Authorized production run head | `63f2d3a8677e40f547a2e0f6a79655af4a3776bf` |
| Initial R5 failure evidence | `44e899a5ffdcdcdcc61007215c2e20824f22571d` |

Raw identity evidence:

- `evidence/identity/repository-state.txt`.

## 2. Unrelated later repository commit

After R5 dispatch and before the initial evidence commit, canonical main also
received an unrelated commit:

- `156aa7eaf77d924fd4904d0cd56169624b99eaa4`
- subject: `Register TI-001 Temporal Authorization Intelligence as deferred research initiative`
- changed path: `docs/roadmap.md` only.

This commit was not created by this commission and was not used by production run
`46470311362`; that run executed at head `63f2d3a...`.

Publication-critical identities were checked at that unrelated commit and remain
unchanged:

- `scripts/publication/Reconcile-Publication.ps1`:
  `d4650924294ac4cbb9a89607d14d6aedd30c6586`;
- `scripts/publication/Invoke-PublicationOperation.ps1`:
  `26f4a735e4947fcda5b89dcd0d85e1c5be90b714`;
- `.github/workflows/publish.yml`:
  `b50924fd5677dbeaa6248a27474dfbbd49fa9b47`;
- `OWNER-AUTHORIZATION-PUBLICATION.json`:
  `0e6435721715f7dbdba7bba5a4c7943b48b3d3ee`.

## 3. Publication journal state

Remote publication-state branch tip after evidence collection:

- `5a6dd35331e838ebe220423e8260d67054c3aa69`;
- production journal file blob:
  `ddda51ba8917a39222c6751b061ae43444eec938`.

The journal retains the accepted-but-not-visible manual-reconciliation state.

## 4. Repository hygiene

- canonical main and `origin/main` agree at the sealed evidence commit;
- tracked tree is clean;
- five pre-existing untracked leftovers preserved;
- no release tag or GitHub release created by this commission.