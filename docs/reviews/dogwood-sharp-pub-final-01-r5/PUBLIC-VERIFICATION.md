# DOGWOOD-SHARP-PUB-FINAL-01-R5 — Public verification

Date: 2026-11-30

## 1. Verification result

**Public publication verification FAILED / is not complete.**

The workflow’s transport step reported a successful push for operation 1, but the
package was not publicly available when independently checked.

## 2. Independent NuGet observations

| Target | Observed |
|---|---|
| `DogwoodSharp` package index | HTTP 404 |
| `DogwoodSharp 0.1.0-preview.1` registration | HTTP 404 |
| `DogwoodSharp 0.1.0-preview.1` nupkg container | HTTP 404 |
| NuGet search for `packageid:dogwoodsharp` | HTTP 200, `totalHits=0`, `data=[]` |
| NuGet package page for `DogwoodSharp 0.1.0-preview.1` | HTTP 404 |
| `DogwoodSharp.CedarSharp` package index | HTTP 404 |
| `DogwoodSharp.CedarSharp 0.1.0-experimental.1` nupkg container | HTTP 404 |
| Expected symbol PDB probes | HTTP 403; inconclusive, not used as success or absence |

Raw evidence:

- `evidence/production/production-state-evidence.txt`
- `evidence/preflight-evidence.txt`

## 3. Publication status conclusion

The evidence supports an incomplete publication state:

- operation 1 has a durable `attempt-initiated`;
- operation 1 has a durable `upload-accepted`;
- operation 1 public reconciliation is accepted-by-endpoint-but-not-yet-visible;
- operation 2, 3, and 4 did not publish;
- public package availability remains unconfirmed.

This is neither confirmed complete publication nor a clean pre-transport failure.

## 4. Release finalization

No release tag and no GitHub release were created. Release finalization is not
authorized by this incomplete state.