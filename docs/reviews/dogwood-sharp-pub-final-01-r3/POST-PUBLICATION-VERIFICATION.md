# DOGWOOD-SHARP-PUB-FINAL-01-R3 — Post-publication verification

Date: 2026-11-30

## 1. Applicability

Post-publication verification is **not satisfied**. No authorized package or
symbol package was published.

## 2. Package publication status

| Package | Version | NuGet URL | Status |
|---|---|---|---|
| `DogwoodSharp` | `0.1.0-preview.1` | `https://www.nuget.org/packages/DogwoodSharp/0.1.0-preview.1` | Not published |
| `DogwoodSharp.CedarSharp` | `0.1.0-experimental.1` | `https://www.nuget.org/packages/DogwoodSharp.CedarSharp/0.1.0-experimental.1` | Not published |

Raw evidence: `evidence/post-run-remote-package-probes.txt`.

## 3. Symbol publication status

All four expected symbol PDB probes returned HTTP 403. Under the qualified
decision matrix, HTTP 403 is inconclusive and was not treated as either symbol
availability or absence. No successful symbol publication is claimed.

Raw evidence: `evidence/post-run-remote-symbol-probes.txt`.

## 4. Signature and provenance verification

Not applicable because no published package exists. No repository signing,
package-content equivalence, or provenance verification could be performed
against NuGet.

## 5. Durable operation states

The durable journal contains only `journal-initialized` / `binding-verified`.
There are no terminal publication-completion records:

- operation 1: not terminal;
- operation 2: not terminal;
- operation 3: not terminal;
- operation 4: not terminal.

No unresolved ambiguity was created because no durable publication attempt was
recorded.