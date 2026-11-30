# DOGWOOD-SHARP-PUB-FINAL-01-R1 — Post-publication verification

Date: 2026-11-30

## 1. Applicability

Post-publication verification is **not applicable** because production
publication did not occur.

No claim of successful package publication, symbol publication, repository
signature, provenance, or terminal durable publication state is made.

## 2. Current remote observations

| Observation | Result |
|---|---|
| `DogwoodSharp 0.1.0-preview.1` package index | HTTP 404 |
| `DogwoodSharp 0.1.0-preview.1` nupkg | HTTP 404 |
| `DogwoodSharp.CedarSharp 0.1.0-experimental.1` package index | HTTP 404 |
| `DogwoodSharp.CedarSharp 0.1.0-experimental.1` nupkg | HTTP 404 |
| Authorized symbol PDB availability | HTTP 403; inconclusive, not availability or absence |

Evidence: `evidence/preflight/preflight-evidence.txt`.

## 3. Required verification after a future successful publication

A future post-publication verification must independently establish:

- exact package IDs and versions available on NuGet.org;
- published package content agreement with the accepted artifacts, accounting for
  authorized repository-signing transformations;
- required package signature and provenance properties;
- symbol publication using the qualified verification criteria;
- all four publication operations reach required terminal states;
- durable publication state absence of unresolved ambiguity.

A transport exit code alone will not be treated as successful publication.

## 4. NuGet URLs

No NuGet publication URLs exist yet because publication was blocked before
transport. Authorized destination remains:

`https://api.nuget.org/v3/index.json`