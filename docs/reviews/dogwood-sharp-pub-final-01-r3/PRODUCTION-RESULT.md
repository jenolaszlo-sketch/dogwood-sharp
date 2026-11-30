# DOGWOOD-SHARP-PUB-FINAL-01-R3 — Production execution result

Date: 2026-11-30

## 1. Production run identity

- Workflow run: `46409060821`
- URL: `https://github.com/jenolaszlo-sketch/dogwood-sharp/actions/runs/46409060821`
- Head SHA: `147e610cad0cf439cacd18f8a77be735cd43a2b6`
- Dispatch mode: `dry_run=false`
- Owner authorization ID: `DOGWOOD-SHARP-PUB-PREP-01-PUBLICATION-1`
- Environment: `nuget-publication`
- Run conclusion: failure

## 2. Step outcomes

Verify job `141814878354`: success, 14 steps.

Publish job `141815174390`: failure.

| Step | Result |
|---|---|
| Setup .NET SDK | success |
| Verify publication workflow revision lock | success |
| Require NUGET_USER for live publication | success |
| Fetch source run metadata | success |
| Download exact source artifact | success |
| Download verified publication plan | success |
| Re-verify exact publication plan before credentials | success |
| Cross-check verified and live publication plans | success |
| Initialize durable publication journal before credentials | success |
| Authenticate to NuGet with GitHub OIDC | **success** |
| Publish operation 1 - DogwoodSharp package | **failure** |
| Publish operation 2 - DogwoodSharp symbol package | skipped |
| Publish operation 3 - DogwoodSharp.CedarSharp package | skipped |
| Publish operation 4 - DogwoodSharp.CedarSharp symbol package | skipped |
| Require complete four-operation publication state | skipped |

## 3. Exact failure message

```text
PUBLICATION_OPERATION_REFUSED: Reconciliation did not return a state for DogwoodSharp.0.1.0-preview.1.nupkg.
```

The production operation stopped at the pre-transport reconciliation boundary.
The full step log is preserved in
`evidence/production-failed-steps-46409060821.log`.

## 4. Transport and partial-state evidence

The full hosted run log was searched for transport evidence:

| Search | Count |
|---|---:|
| `nuget push` | 0 |
| `dotnet nuget push` | 0 |
| `TRANSPORT=symbols` | 0 |
| `attempt-initiated` | 0 |
| `upload-accepted` | 0 |
| `PUBLICATION_OPERATION_REFUSED` | 1 |

After the failed run, `publication-state/journal.jsonl` contains only the initial
binding record. It contains no publication `attempt-initiated` record.

Current NuGet package probes:

| Endpoint | Status |
|---|---|
| DogwoodSharp package index | HTTP 404 |
| DogwoodSharp 0.1.0-preview.1 nupkg | HTTP 404 |
| DogwoodSharp.CedarSharp package index | HTTP 404 |
| DogwoodSharp.CedarSharp 0.1.0-experimental.1 nupkg | HTTP 404 |

This is not a partial publication and not an ambiguous transport outcome. It is an
incomplete publication caused by an operation-level reconciliation/report failure
before transport. No package or symbol transport occurred.

## 5. No retry or gate bypass

This commission did not:

- retry the failed publication operation;
- manually invoke `dotnet nuget push`;
- weaken reconciliation;
- edit production publication implementation;
- alter durable journal state to force recovery;
- authorize release.

Evidence: `evidence/production-run-46409060821.log`,
`evidence/production-failed-steps-46409060821.log`,
`evidence/publication-journal.jsonl`,
`evidence/post-run-remote-package-probes.txt`.