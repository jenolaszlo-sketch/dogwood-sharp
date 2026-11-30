# DOGWOOD-SHARP-PUB-REMED-01-R2-F01 — Independent scoped verification

Commission: `DOGWOOD-SHARP-PUB-REMED-01-R2-F01`  
Phase: independent verification (Phase B)  
Completion date: 2026-11-30  
Verification type: scoped identity and evidence-integrity delta, not a functional campaign repeat

## 1. Producer and verifier separation

- **Producer Phase A record:** `IDENTITY-CORRECTION.md` and
  `IDENTITY-REFERENCE-INVENTORY.md`, with raw producer Git observations under
  `evidence/producer/`.
- **Independent Phase B record:** this file and the raw independent evidence under
  `evidence/independent/`.
- Exact producer correction identity (already committed):
  - commit: `6e731f04d9cd81331ab12b04544839eef63eda4b`;
  - tree: `e91556611685818b66744b011018b2070bc8de33`;
  - parent: `37b729b42e354b1c97ce93e4932e24a25630b11d`, the canonical main
    baseline for this commission.
- Independent Phase B was executed in a separate verification context after the
  producer correction commit. It wrote only raw evidence and structured
  verification output under `evidence/independent/`. It did not stage, commit,
  amend, push, or modify historical evidence.

Raw evidence used by this record:

- `evidence/independent/raw-git-identity.txt`
- `evidence/independent/raw-blob-and-diff-continuity.txt`
- `evidence/independent/raw-false-reference-scan.txt`
- `evidence/independent/raw-manifest-verification.txt`
- `evidence/independent/raw-artifact-workflow-lock.txt`
- `evidence/independent/raw-hosted-run.json`
- `evidence/independent/raw-hosted-reconciliation.txt`
- `evidence/independent/manifest-verification.json`
- `evidence/independent/verification-summary.json`

## 2. Exact identities resolved directly from Git

| Subject | Commit | Tree |
|---|---|---|
| Canonical main before correction | `37b729b42e354b1c97ce93e4932e24a25630b11d` | `b4724c33fbe96ea227a4805c206d2816623a5f0b` |
| Producer Phase A correction commit | `6e731f04d9cd81331ab12b04544839eef63eda4b` | `e91556611685818b66744b011018b2070bc8de33` |
| Rejected baseline | `141f85e948da6298d479fb843901b88343de1967` | `612de7c1bea684b87cd434569f1b4c70558041ab` |
| Corrected remediation implementation | `a26bc1d6ebbec2423a04571336fa606c2847d84e` | `6b35c38ced8c9b0cd3586a2eb884510b29bdce1d` |
| Producer handoff | `2828c84d79ed5eb01ce84a4b42e027903a489a1d` | `fe301f9121a51012a5bc237be6d40c7d8cf85b27` |

The corrected implementation tree is therefore established as:

```text
a26bc1d6ebbec2423a04571336fa606c2847d84e -> 6b35c38ced8c9b0cd3586a2eb884510b29bdce1d
```

## 3. Withdrawn false tree verification

The withdrawn producer-declared tree remained invalid at independent verification:

```text
82e07f1cbd6beea9e5cf60f6d6cbb60ee6aee85d
```

Independent results:

- `git cat-file -t 82e07f1...`: exit `128`;
- `git rev-parse --verify 82e07f1cbd6beea9e5cf60f6d6cbb60ee6aee85d^{tree}`:
  exit `128`;
- object inventory count at HEAD: `3036`;
- objects with prefix `82e07f1`: `0`;
- `falseTreeExists`: `false`.

The correction record's withdrawal is independently confirmed.

## 4. Executable implementation continuity

Both executable publication implementation files resolve to the expected blobs at
all four reviewed commits:

| Commit | `Reconcile-Publication.ps1` | `Invoke-PublicationOperation.ps1` |
|---|---|---|
| `a26bc1d...` | `d4650924294ac4cbb9a89607d14d6aedd30c6586` | `dfa6845122ab2f8afdfd52dd583e2aedd1b6ff9e` |
| `2828c84...` | `d4650924294ac4cbb9a89607d14d6aedd30c6586` | `dfa6845122ab2f8afdfd52dd583e2aedd1b6ff9e` |
| `37b729b...` | `d4650924294ac4cbb9a89607d14d6aedd30c6586` | `dfa6845122ab2f8afdfd52dd583e2aedd1b6ff9e` |
| `6e731f0...` | `d4650924294ac4cbb9a89607d14d6aedd30c6586` | `dfa6845122ab2f8afdfd52dd583e2aedd1b6ff9e` |

`allReviewedCommitsMatch`: `true`.

## 5. No production implementation change since qualified successor

Independent diff continuity results:

- `a26bc1d -> 6e731f0`: 148 changed paths, 0 outside `docs/reviews/`.
- `2828c84 -> 37b729b`: 131 changed paths, all inside
  `docs/reviews/dogwood-sharp-pub-remed-01-r2`.
- `37b729b -> 6e731f0`: 3 changed paths, all inside
  `docs/reviews/dogwood-sharp-pub-remed-01-r2-f01`.
- `git diff --name-only ... -- scripts/ src/ .github/`: empty for
  `2828c84 -> HEAD`, `37b729b -> HEAD`, and `a26bc1d -> HEAD`.

No production implementation, product source, workflow source, or dependency
changed after the independently qualified successor.

## 6. Historical identity references

Independent reference scan at Phase B HEAD:

- `git grep -n 82e07f1 HEAD`: 47 matches, 11 distinct files;
- matches outside `docs/reviews/`: 0;
- matches under `scripts/`: 0;
- matches under workflows: 0;
- matches in dependency files: 0.

Classification: the withdrawn value appears only in historical identity records,
corrective records, and verification hooks that record its nullity. No production
unit, workflow, source, or dependency depends on it.

The complete affected-reference inventory is:

- producer: `IDENTITY-REFERENCE-INVENTORY.md`;
- independent scan: `evidence/independent/raw-false-reference-scan.txt`.

## 7. Manifest and evidence verification

Method: repository manifests were verified over committed Git blob bytes using
`git cat-file blob HEAD:<package>/<relative>`; external preserved packages were
verified on disk. Zero-byte files were hashed as empty input
(`e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855`).

| Manifest | Expected entries | Matched | Failures | Coverage | Result |
|---:|---:|---:|---:|---:|---|
| Producer remediation R1 | 92 | 92 | 0 | complete | PASS |
| Preserved independent R1 | 83 | 83 | 0 | complete | PASS |
| Original independent qualification | 42 | 42 | 0 | complete | PASS |
| Remediation successor | 61 | 61 | 0 | complete | PASS |
| Independent R2 evidence | 130 | 130 | 0 | complete | PASS |

Additional R2 coverage verification:

- committed files under `docs/reviews/dogwood-sharp-pub-remed-01-r2` excluding
  `manifest.sha256`: 130;
- manifest entries: 130;
- uncovered committed files: 0;
- entries without committed counterpart: 0.

Historical R2 disposition `C` and historical bytes remain preserved. The R2
130-entry manifest passing at the Phase B HEAD demonstrates that the new
correction did not alter the sealed R2 package.

## 8. Accepted artifacts, workflow lock and publication plan

Independent blob comparison between `2828c84` and Phase B HEAD:
`artifactsUnchanged = true`.

Verified unchanged blobs include:

- `DogwoodSharp.0.1.0-preview.1.nupkg`: `e170b570d135daba27d4dbe30beffc196a36cc65`;
- `DogwoodSharp.0.1.0-preview.1.snupkg`: `2058064d42b1c2bbc30e90ea809f902ec370621e`;
- `DogwoodSharp.CedarSharp.0.1.0-experimental.1.nupkg`: `b39f143d2d9a2fcc16eff08952abcc265c4663ff`;
- `DogwoodSharp.CedarSharp.0.1.0-experimental.1.snupkg`: `0685c3d8851a39d51aa906f5f03c64290f177388`;
- publication inventory and workflow lock blobs;
- hosted publication plan blob;
- `.github/workflows/publish.yml`: `8a0bef1525a395d8e7f665887412db892bf9eac4`.

Repository lock verifier executed independently:

- exit code `0`;
- output `PUBLICATION_WORKFLOW_LOCK=VERIFIED`.

## 9. Hosted provenance reconciliation

Hosted run `46182737860`, independently reconciled:

- status: `completed`;
- conclusion: `success`;
- event: `workflow_dispatch`;
- attempt: `1`;
- `headSha`: `a26bc1d6ebbec2423a04571336fa606c2847d84e`;
- verify job `141095749475`: success, 14 steps;
- publish job `141095854481`: skipped, 0 steps;
- independently downloaded `publication-plan.json` SHA-256:
  `4212a5ed814da84a8750b81498e1d03737f4706048bc85e981f27b5f815ead01`;
- R1 committed evidence plan SHA-256: identical;
- R2 committed evidence plan SHA-256: identical.

The hosted provenance remains anchored to the corrected implementation commit,
and the correction changed neither plan nor workflow.

## 10. Phase B conclusion

Independent verification result: **PASS**.

No blocking discrepancy was found. The false tree remains nonexistent, the
corrected tree is independently established, executable blobs are continuous
across all reviewed commits, historical evidence and accepted artifacts are
preserved, and hosted provenance remains consistent.

This commission did not re-execute the inherited 106-control functional suite and
does not claim that any functional test was re-run here.