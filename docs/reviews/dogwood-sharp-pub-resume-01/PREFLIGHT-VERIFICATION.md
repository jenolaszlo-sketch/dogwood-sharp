# DOGWOOD-SHARP-PUB-RESUME-01 — Preflight verification

Date: 2026-12-01  
Commission: `DOGWOOD-SHARP-PUB-RESUME-01`

## 1. Authoritative baseline

Before publication dispatch:

- canonical main: `298dfd56da8f88405b16ecb67a68d021d0dce610`
- implementation commit for resumable publication:
  `2c2c51be711b099d4fdcacf5e17aed2c4a49aa83`
- owner authorization:
  `DOGWOOD-SHARP-PUB-FINAL-01-R5-PUBLICATION-1`
- workflow-bound authorization:
  `DOGWOOD-SHARP-PUB-PREP-01-PUBLICATION-1`

## 2. Repository synchronization and cleanliness

- `HEAD` and `origin/main` agreed.
- tracked working tree was clean.
- only the five pre-existing untracked leftovers were present.

## 3. Artifact integrity

| Artifact | SHA-256 | Result |
|---|---|---|
| `DogwoodSharp.0.1.0-preview.1.nupkg` | `384e013a236bfcb9b761a92ff861f0df54b2e8a736a5f2c1fb778268307b1911` | unchanged |
| `DogwoodSharp.0.1.0-preview.1.snupkg` | `e35ae30ef409b44402f32361dcec800a57b7499cd610e2345773d6adafbad563` | unchanged |
| `DogwoodSharp.CedarSharp.0.1.0-experimental.1.nupkg` | `3d882e6be062ed998cf05e485b06dee4868819785e22fdf702d5050ba306daa4` | unchanged |
| `DogwoodSharp.CedarSharp.0.1.0-experimental.1.snupkg` | `49cefe0d69af687659c60decb141c56a1773b0583784586cd3ee09e5ea1803fd` | unchanged |

## 4. Fresh read-only remote reconciliation

| Target | Observed |
|---|---|
| `DogwoodSharp` package index | HTTP 200 |
| `DogwoodSharp 0.1.0-preview.1` nupkg container | HTTP 200 |
| `DogwoodSharp.CedarSharp` package index | HTTP 404 |
| DogwoodSharp expected symbol PDBs | HTTP 404, absent |

The already-published package is not the CedarSharp package or any symbol
package.

## 5. Existing publication state

The durable journal before the resume attempt had:

1. `journal-initialized`;
2. operation 1 `attempt-initiated`;
3. operation 1 `upload-accepted`;
4. operation 1 `reconciliation-observed` /
   `accepted-by-publication-endpoint-but-not-yet-visible`.

Operations 2–4 had no durable attempt.

## 6. Authorization and Trusted Publishing

- `NUGET_USER` exists as a GitHub Actions repository secret; its value was not
  read or exposed.
- publication environment `nuget-publication` exists.
- NuGet Trusted Publishing administration is owner-provided and was operationally
  verified by the successful hosted OIDC credential exchange.
- The prior authorization remained bounded to the four accepted artifacts and the
  qualified workflow.

## 7. Plan and workflow lock

- accepted live plan SHA-256:
  `2d94a15a2c269d5847d5b9c030557f1788575c0989129ab0f257f04306e4f46b`
- accepted qualification plan SHA-256:
  `4212a5ed814da84a8750b81498e1d03737f4706048bc85e981f27b5f815ead01`
- workflow lock verification:
  `PUBLICATION_WORKFLOW_LOCK=VERIFIED`

The local PowerShell plan serialization has a different hash from the
GitHub-hosted plan because of host formatting; the hosted run cross-checked the
verified and live plans.