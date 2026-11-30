# DOGWOOD-SHARP-PUB-FINAL-01 — Post-publication verification

Date: 2026-11-30

## 1. Applicability

Post-publication verification is **not applicable** because production
publication did not occur.

No claim of successful package publication, symbol publication, repository
signing, provenance, or terminal publication state is made.

## 2. Current remote observations

| Observation | Result |
|---|---|
| `DogwoodSharp 0.1.0-preview.1` package index | HTTP 404 |
| `DogwoodSharp 0.1.0-preview.1` nupkg | HTTP 404 |
| `DogwoodSharp.CedarSharp 0.1.0-experimental.1` package index | HTTP 404 |
| `DogwoodSharp.CedarSharp 0.1.0-experimental.1` nupkg | HTTP 404 |
| Authorized symbol PDB availability | HTTP 403; not treated as conclusive availability or absence |

Evidence: `evidence/preflight/remote-package-probes.txt`,
`evidence/preflight/remote-symbol-probes.txt`.

## 3. Required verification after a future successful publication

A future post-publication verification must independently establish:

- exact expected package IDs and versions available from NuGet;
- published package contents correspond to the accepted artifacts;
- repository signing and package provenance satisfy the established requirements;
- symbol availability satisfies the qualified verification criteria;
- all four publication operations reach required terminal states;
- no unresolved publication ambiguity remains.

Where raw SHA-256 equality is a valid expectation, it must be used. Where
repository signing or another authorized repository transformation changes
package bytes, the established verification procedure must be used instead.

Symbol success must not be claimed from a transport exit code alone.

## 4. Publication URLs

No NuGet publication URL exists yet because no package was published. The
authorized destination remains:

`https://api.nuget.org/v3/index.json`