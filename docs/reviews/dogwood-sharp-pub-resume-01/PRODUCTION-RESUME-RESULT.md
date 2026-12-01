# DOGWOOD-SHARP-PUB-RESUME-01 — Production resume result

Date: 2026-12-01  
Commission: `DOGWOOD-SHARP-PUB-RESUME-01`

## 1. Authorized production run

- run ID: `46548867243`
- workflow: `.github/workflows/publish.yml`
- head SHA: `2c2c51be711b099d4fdcacf5e17aed2c4a49aa83`
- run conclusion: failure
- verify job: success
- publish job: failure
- environment: approved for `DOGWOOD-SHARP-PUB-RESUME-01`
- NuGet OIDC exchange: successful
- transport reached: **no**; failure occurred before any new upload.

## 2. Run sequence

1. Verified the exact publication plan.
2. Verified the workflow lock.
3. Downloaded the accepted source artifact.
4. Cross-checked verified and live plans.
5. Initialized the durable publication journal.
6. Exchanged OIDC for a temporary NuGet key.
7. Started resumable operations.

At operation 1, the run recorded
`PUBLICATION_OPERATION_MANUAL=DogwoodSharp.0.1.0-preview.1.nupkg` and ended
pending with exit 1 from the resume orchestrator.

The manual gate was recorded because the prior `upload-accepted` record was
older than the escalation threshold when the resume began. The public package was
already visible, but the implementation did not check current visibility before
escalation.

## 3. Transport state

| Operation | Artifact | Result |
|---:|---|---|
| 1 | `DogwoodSharp.0.1.0-preview.1.nupkg` | previously accepted and publicly visible; no new transport; manual gate recorded |
| 2 | `DogwoodSharp.0.1.0-preview.1.snupkg` | not attempted in this run |
| 3 | `DogwoodSharp.CedarSharp.0.1.0-experimental.1.nupkg` | not attempted in this run |
| 4 | `DogwoodSharp.CedarSharp.0.1.0-experimental.1.snupkg` | not attempted in this run |

The hosted log records no `nuget push` after OIDC in the failed resume run. The
pre-existing operation 1 record was created by the earlier authorized publication
run `46470311362`.

## 4. Corrective action taken after the run

The defect was corrected in commit
`3ebbaf8ee2b75edab8a6fb1f144943918fb5b39c`:

- current public visibility is checked before escalation and window expiry;
- escalation and window expiry apply only after a still-pending observation;
- the new regression control
  `accepted-visible-verifies-before-escalation` fails without the fix and passes
  with it.

No journal record was deleted or rewritten. The operation 1 manual gate remains
durable.