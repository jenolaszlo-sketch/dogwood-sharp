# DOGWOOD-SHARP-PUB-FINAL-01 — Publication authorization

Date: 2026-11-30  
Owner authorization ID: `DOGWOOD-SHARP-PUB-PREP-01-PUBLICATION-1`

## 1. Authorized scope

One controlled production publication attempt through the existing workflow:

`.github/workflows/publish.yml`

Authorized publication destination:

`https://api.nuget.org/v3/index.json`

Authorized publication environment:

`nuget-publication`

Authorized release candidate:

`58b0a3332391d85cdf19fd7b794d79516d2ecdfe`

Authorized source run:

`46053558029`, attempt `1`

Accepted inventory identity:

`DOGWOOD-SHARP-PUB-PREP-01-INVENTORY-1`

Accepted inventory SHA-256:

`524819fcea620889e45e62c5645a11fec0c8a01a7062973dd8c80bd3901bf252`

Accepted publication plan SHA-256:

`4212a5ed814da84a8750b81498e1d03737f4706048bc85e981f27b5f815ead01`

## 2. Authorized artifact identities

Only these four sealed artifacts are authorized. No rebuild, repack, re-sign,
substitution or transformation is authorized.

| Order | Kind | Package ID | Version | File | SHA-256 |
|---:|---|---|---|---|---|
| 1 | package | `DogwoodSharp` | `0.1.0-preview.1` | `DogwoodSharp.0.1.0-preview.1.nupkg` | `384e013a236bfcb9b761a92ff861f0df54b2e8a736a5f2c1fb778268307b1911` |
| 2 | symbols | `DogwoodSharp` | `0.1.0-preview.1` | `DogwoodSharp.0.1.0-preview.1.snupkg` | `e35ae30ef409b44402f32361dcec800a57b7499cd610e2345773d6adafbad563` |
| 3 | package | `DogwoodSharp.CedarSharp` | `0.1.0-experimental.1` | `DogwoodSharp.CedarSharp.0.1.0-experimental.1.nupkg` | `3d882e6be062ed998cf05e485b06dee4868819785e22fdf702d5050ba306daa4` |
| 4 | symbols | `DogwoodSharp.CedarSharp` | `0.1.0-experimental.1` | `DogwoodSharp.CedarSharp.0.1.0-experimental.1.snupkg` | `49cefe0d69af687659c60decb141c56a1773b0583784586cd3ee09e5ea1803fd` |

Exclusions preserved:

- no other package ID or version is authorized;
- no other destination is authorized;
- `CedarSharp.1.0.0.nupkg` is a dependency and not a publication artifact.

## 3. Authorized workflow and implementation identities

| Subject | Identity |
|---|---|
| Qualified remediation implementation commit | `a26bc1d6ebbec2423a04571336fa606c2847d84e` |
| Corrected implementation tree | `6b35c38ced8c9b0cd3586a2eb884510b29bdce1d` |
| `Reconcile-Publication.ps1` blob | `d4650924294ac4cbb9a89607d14d6aedd30c6586` |
| `Invoke-PublicationOperation.ps1` blob | `dfa6845122ab2f8afdfd52dd583e2aedd1b6ff9e` |
| Publication workflow blob | `8a0bef1525a395d8e7f665887412db892bf9eac4` |
| Production workflow file | `.github/workflows/publish.yml` |
| Live authorization record | `docs/reviews/dogwood-sharp-pub-prep-01/OWNER-AUTHORIZATION-PUBLICATION.json` |

## 4. Conditions

Publication is authorized only after the mandatory preflight established in
`PREFLIGHT-VERIFICATION.md` passes. Conditions include:

- local main and `origin/main` agree;
- tracked working tree is clean;
- qualified implementation and workflow identities verify;
- identity-correction manifest verifies;
- accepted publication plan verifies;
- all four accepted artifacts are byte-identical;
- source artifact retention has not expired;
- publication workflow lock verifies;
- NuGet trusted publishing and all owner-side administrative prerequisites are
  established;
- no unresolved manual-reconciliation gate prohibits publication.

## 5. Failure and ambiguity handling

If production execution is attempted after prerequisites pass:

- use only the authorized workflow;
- follow the durable-attempt and reconciliation protocol;
- do not manually bypass the workflow;
- do not blindly retry an interrupted or failed operation;
- if an ambiguous publication state, partial symbol inventory or inconsistent
  remote observation occurs, enforce the manual-reconciliation gate and stop.

This authorization expires for one publication attempt and does not authorize a
new attempt without a separately established production state.