# DOGWOOD-SHARP-PUB-FINAL-01-R5 — Production execution

Date: 2026-11-30  
Commission: `DOGWOOD-SHARP-PUB-FINAL-01-R5`

## 1. Authorized production run

| Subject | Value |
|---|---|
| Run ID | `46470311362` |
| Head SHA | `63f2d3a8677e40f547a2e0f6a79655af4a3776bf` |
| Workflow | `.github/workflows/publish.yml` |
| Authorization ID dispatched | `DOGWOOD-SHARP-PUB-PREP-01-PUBLICATION-1` |
| R5 authorization record | `DOGWOOD-SHARP-PUB-FINAL-01-R5-PUBLICATION-1` |
| Run result | `completed / failure` |

Administrative successor verification before dispatch:

- accepted baseline: `53dec509d8558bd351837074b586576d71590a1b`;
- administrative successor: `63f2d3a8677e40f547a2e0f6a79655af4a3776bf`;
- successor diff contains only four R5 evidence files under
  `docs/reviews/dogwood-sharp-pub-final-01-r5/`;
- no production implementation, artifact, plan, workflow, lock, or historical
  evidence change.

## 2. Successful pre-transport gates

- verify job `142030076266`: success;
- publish job `142030655506`: failure;
- publication workflow lock verified;
- required `NUGET_USER` live-publication gate passed;
- exact publication plan verified;
- verified and live plans cross-checked;
- durable journal initialized before credentials;
- NuGet Trusted Publishing OIDC credential exchange succeeded.

## 3. Operation outcomes

| Operation | Artifact | Result |
|---:|---|---|
| 1 | `DogwoodSharp.0.1.0-preview.1.nupkg` | Transport exit `0`; endpoint accepted but package not yet visible; operation failed |
| 2 | `DogwoodSharp.0.1.0-preview.1.snupkg` | Skipped |
| 3 | `DogwoodSharp.CedarSharp.0.1.0-experimental.1.nupkg` | Skipped |
| 4 | `DogwoodSharp.CedarSharp.0.1.0-experimental.1.snupkg` | Skipped |

Worklog excerpt:

```text
PUBLICATION_OPERATION=1 TRANSPORT=package FILE=DogwoodSharp.0.1.0-preview.1.nupkg
PUBLICATION_OPERATION=1 INCOMPLETE=accepted-by-publication-endpoint-but-not-yet-visible
```

The published-plan artifact hash remained authoritative:

`2d94a15a2c269d5847d5b9c030557f1788575c0989129ab0f257f04306e4f46b`.

## 4. Durable journal state

Remote `publication-state` journal blob after this attempt:

- `ddda51ba8917a39222c6751b061ae43444eec938`.

Journal record sequence:

1. `journal-initialized` / `binding-verified`;
2. operation 1 `attempt-initiated` /
   `publication-attempt-initiated`;
3. operation 1 `upload-accepted` /
   `accepted-by-publication-endpoint-but-not-yet-visible`;
4. operation 1 `reconciliation-observed` /
   `accepted-by-publication-endpoint-but-not-yet-visible`.

The journal therefore preserves a durable attempted-but-not-visible operation
state and requires owner reconciliation. No further publication dispatch was
performed under this commission.

Raw evidence:

- `evidence/production/run.log`
- `evidence/production/failed.log`
- `evidence/production/publication-state-journal.jsonl`
- `evidence/production/production-state-evidence.txt`