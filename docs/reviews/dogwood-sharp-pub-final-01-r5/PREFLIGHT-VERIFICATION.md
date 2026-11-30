# DOGWOOD-SHARP-PUB-FINAL-01-R5 — Mandatory preflight

Date: 2026-11-30  
Commission: `DOGWOOD-SHARP-PUB-FINAL-01-R5`

## 1. Preflight result

**Preflight PASS.**

Production dispatch is authorized after the R5 owner-acceptance and authorization
commit is pushed.

## 2. Repository and acceptance baseline

| Check | Result |
|---|---|
| Canonical main | `53dec509d8558bd351837074b586576d71590a1b` |
| Canonical tree | `01a5073ded9c8ade35e685f7c23801b4e93089ed` |
| `origin/main` | equal to local main |
| Tracked tree before R5 evidence | clean |
| Pre-existing untracked leftovers | five preserved |
| R4 evidence manifest SHA-256 | `d70954e38cc5c3418c34c7827f66aae70fdf87a554ef1c410dcff6411ebd5b48` |

## 3. Implementation and plan identities

| Check | Result |
|---|---|
| Workflow lock | `PUBLICATION_WORKFLOW_LOCK=VERIFIED` |
| `publish.yml` blob | `b50924fd5677dbeaa6248a27474dfbbd49fa9b47` |
| `Invoke-PublicationOperation.ps1` blob | `26f4a735e4947fcda5b89dcd0d85e1c5be90b714` |
| `Reconcile-Publication.ps1` blob | `d4650924294ac4cbb9a89607d14d6aedd30c6586` |
| Live publication plan SHA-256 | `2d94a15a2c269d5847d5b9c030557f1788575c0989129ab0f257f04306e4f46b` |
| Accepted qualification plan SHA-256 | `4212a5ed814da84a8750b81498e1d03737f4706048bc85e981f27b5f815ead01` |

The downloaded live plan and locally generated plan agree semantically. Their raw
SHA-256 differs locally only because PowerShell 5.1 serialization adds spaces;
the authoritative live plan hash remains the hosted-run artifact hash.

## 4. Artifact identities

| Artifact | SHA-256 |
|---|---|
| `DogwoodSharp.0.1.0-preview.1.nupkg` | `384e013a236bfcb9b761a92ff861f0df54b2e8a736a5f2c1fb778268307b1911` |
| `DogwoodSharp.0.1.0-preview.1.snupkg` | `e35ae30ef409b44402f32361dcec800a57b7499cd610e2345773d6adafbad563` |
| `DogwoodSharp.CedarSharp.0.1.0-experimental.1.nupkg` | `3d882e6be062ed998cf05e485b06dee4868819785e22fdf702d5050ba306daa4` |
| `DogwoodSharp.CedarSharp.0.1.0-experimental.1.snupkg` | `49cefe0d69af687659c60decb141c56a1773b0583784586cd3ee09e5ea1803fd` |

All four artifacts match the accepted inventory exactly.

## 5. Authorization and administration

- `NUGET_USER` GitHub repository secret exists; its value was not read or logged.
- Publication environment `nuget-publication` exists.
- NuGet Trusted Publishing administration is owner-configured; private NuGet.org
  policy is not readable by this commission and is therefore operationally verified
  by the workflow credential exchange before transport.
- Fresh R5 authorization record:
  `DOGWOOD-SHARP-PUB-FINAL-01-R5-PUBLICATION-1`.
- Workflow-bound authorization ID preserved as
  `DOGWOOD-SHARP-PUB-PREP-01-PUBLICATION-1` to preserve accepted live plan identity.

## 6. Current remote availability

| Target | Observed |
|---|---|
| DogwoodSharp package index | HTTP 404 |
| DogwoodSharp 0.1.0-preview.1 nupkg | HTTP 404 |
| DogwoodSharp.CedarSharp package index | HTTP 404 |
| DogwoodSharp.CedarSharp 0.1.0-experimental.1 nupkg | HTTP 404 |
| Expected symbol PDBs | HTTP 403; inconclusive, not treated as availability or absence |

## 7. Production journal state

Remote `publication-state` journal:

- blob: `6bc2f64969dbafc1d82974b42ff18794f136b6ab`;
- one `journal-initialized` / `binding-verified` record;
- no `attempt-initiated`;
- no `upload-accepted`;
- no unresolved manual-reconciliation gate.

## 8. Dispatch readiness

All mandatory preconditions passed. Exactly one production workflow attempt is
ready for dispatch with `dry_run=false`.