# DOGWOOD-SHARP-PUB-FINAL-01-R3 — Final findings register

Date: 2026-11-30

## 1. Corrected configuration mismatch

The original blocker was a configuration contract mismatch: the qualified workflow
read `vars.NUGET_USER` while the owner configured `secrets.NUGET_USER`.

The minimum correction aligned the workflow with the established Baize approach
without changing publication or recovery logic. This correction is recorded
transparently and is independently verified by:

- `PUBLICATION_WORKFLOW_LOCK=VERIFIED`;
- hosted dry-run `46408844557` success;
- production authentication step success;
- unchanged plan SHA-256.

## 2. New publication finding

| ID | Finding | Severity | Status |
|---|---|---|---|
| `FINAL-R3-F01` | Production operation 1 stopped before transport because reconciliation did not return a state for `DogwoodSharp.0.1.0-preview.1.nupkg`. | Mandatory publication execution blocker | Open; publication incomplete |

Remote NuGet probes show HTTP 404 for both authorized package IDs and versions.
The durable journal shows no `attempt-initiated` or `upload-accepted` record.
This is therefore not a partial or ambiguous publication state.

## 3. Preserved closed findings

No closed finding was reopened:

- `R2-F01` remains closed.
- `R1-F03-01` remains closed.
- The historical final commission and previous `C` dispositions remain preserved.
- All residual qualifications remain preserved.

## 4. Remaining owner action

Diagnose the operation-level production reconciliation report failure in the
qualified publication implementation before attempting another production run.

The next required action is a narrowly scoped implementation-diagnosis commission
for `Invoke-PublicationOperation.ps1` / `Reconcile-Publication.ps1` behavior under
the live GitHub Actions environment, not a product requalification and not an
automatic retry.

The accepted artifacts remain sealed and ready:

- `DogwoodSharp.0.1.0-preview.1.nupkg`
- `DogwoodSharp.0.1.0-preview.1.snupkg`
- `DogwoodSharp.CedarSharp.0.1.0-experimental.1.nupkg`
- `DogwoodSharp.CedarSharp.0.1.0-experimental.1.snupkg`

## 5. Final disposition

**C — PUBLICATION BLOCKED OR INCOMPLETE.**  
Specifically: publication incomplete at operation 1 before transport; no partial
package or symbol publication; no ambiguous transport state.