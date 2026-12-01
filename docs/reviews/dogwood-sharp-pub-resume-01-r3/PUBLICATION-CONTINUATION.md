# DOGWOOD-SHARP-PUB-RESUME-01-R3 — Publication continuation

Date: 2026-12-01  
Commission: `DOGWOOD-SHARP-PUB-RESUME-01`

## 1. Authoritative continuation identities

| Identity | Value |
|---|---|
| Production continuation commit | `dcbf9e7ba46958315f4c9082ca478027381cae2e` |
| Continuation workflow run | `46608783713` |
| Pre-production dry-run run | `46608619220` |
| Failed authorization-mode dry-run | `46608407955` |
| Verify job | `142508321866` |
| Publish job | `142508717571` |
| Deployment approval | `8190467799` |

## 2. Preflight and dry-run

Canonical `main` and `origin/main` agreed at
`dcbf9e7ba46958315f4c9082ca478027381cae2e`.

Hosted non-production verification at the corrected implementation succeeded:

- workflow input safety: 21/21;
- workflow lock: verified;
- exact publication plan: verified;
- publish job skipped because `dry_run=true`.

An earlier non-production run used `DRY_RUN=true` with publication authorization
`DOGWOOD-SHARP-PUB-PREP-01-PUBLICATION-1` and failed
`Owner publication authorization ID does not match the invocation.` This was an
operator input error, not an implementation failure. The successful dry-run used
the dry-run authorization identity. Both raw logs are preserved.

## 3. Production continuation sequence

The production workflow completed all pre-transport gates:

- publication plan verified;
- workflow lock verified;
- source artifact downloaded;
- verified and live plans cross-checked;
- durable journal initialized;
- owner-authorized operation 1 manual gate resolved;
- NuGet OIDC credential exchange succeeded.

The resume step produced:

| Order | Artifact | Durable outcome |
|---:|---|---|
| 1 | `DogwoodSharp.0.1.0-preview.1.nupkg` | already verified; no reupload |
| 2 | `DogwoodSharp.0.1.0-preview.1.snupkg` | transport performed; `symbol-indexing-pending` |
| 3 | `DogwoodSharp.CedarSharp.0.1.0-experimental.1.nupkg` | verified |
| 4 | `DogwoodSharp.CedarSharp.0.1.0-experimental.1.snupkg` | transport performed; partial-symbol manual gate |

The workflow then failed because the publication state is incomplete. No tag or
GitHub release was created.

## 4. Operation 1 manual-gate resolution

The workflow resolved the durable operation 1 manual gate through an auditable,
append-only journal transition after observing the public state.

Journal records appended by this continuation:

| Sequence | Event | State |
|---:|---|---|
| 7 | `manual-reconciliation-resolved` | `manual-reconciliation-resolved` |
| 8 | `published-verified` | `published-and-verified-matching` |

The resolution was valid only after reconciliation observed
`published-matching`. No historical journal record was deleted or rewritten, and
operation 1 was not uploaded again.

## 5. Fresh read-only reconciliation after continuation

| Operation | Observed state | Evidence |
|---|---|---|
| 1 DogwoodSharp package | `published-matching`, repository signature verified, payload matches | `evidence/reconciliation/operation1-published-matching-repository-signature.json` |
| 2 DogwoodSharp symbols | `symbols-available-and-verified`, 2/2 PDBs matching | `evidence/reconciliation/operation2-symbols-verified.json` |
| 3 CedarSharp package | `published-matching`, repository signature verified, payload matches | `evidence/reconciliation/operation3-published-matching-repository-signature.json` |
| 4 CedarSharp symbols | `symbol-indexing-pending`, 0/2 PDBs currently available; durable partial-symbol manual gate remains | `evidence/reconciliation/operation4-symbol-indexing-pending.json` |

A temporary local signature verification failed while reading
`C:\Windows\TEMP`; that false conflict is preserved as
`evidence/reconciliation/operation3-repository-signature-failed-local-temp.json`.
The correct verification with a writable temporary directory recorded
`published-matching` and repository signature verification passed.

## 6. Current durable journal

| Identity | Value |
|---|---|
| Branch | `publication-state` |
| Journal file blob | `e80abc0c7f4b2d9ef29f1b763702ae1129e02186` |
| Sequences | 24 |
| Last event for operation 4 | `reconciliation-observed` / `symbol-state-requires-manual-reconciliation` |

Operation 4 manual gate detail:

- reason: partial symbol availability requires owner reconciliation;
- expected PDB count: 2;
- available PDB count at gate time: 1.

## 7. Outcome

Publication is incomplete with durable state preserved. Release finalization is
not authorized from this state.