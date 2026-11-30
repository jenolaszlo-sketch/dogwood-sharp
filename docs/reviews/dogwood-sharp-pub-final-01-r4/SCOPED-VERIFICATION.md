# DOGWOOD-SHARP-PUB-FINAL-01-R4 — Scoped regression verification

Date: 2026-11-30

## 1. Affected control suites

These suites exercise the publication operation, recovery, symbol recovery,
durable journal, and manual-gate behavior directly affected by the child
invocation correction.

| Suite | Result |
|---|---:|
| Original publication controls | 19/19 passed |
| Publication recovery controls | 21/21 passed |
| Targeted symbol recovery controls | 27/27 passed |

Total affected controls: **67 passed, 0 failed.**

Raw evidence:

- `evidence/controls/producer-19.json`
- `evidence/controls/recovery-21.json`
- `evidence/controls/symbol-recovery-27.json`

Product qualification and unrelated historical qualification were not repeated.

## 2. Safety properties independently re-checked

- Legitimate first-time publication reaches the authorized transport boundary.
- Failed local transport is treated as `publication-outcome-unknown`, not success.
- Reconciliation output remains required; missing rows still refuse transport.
- Partial-symbol and manual-reconciliation protections remain fail-closed.
- Durable journal recording remains required before transport.

## 3. Artifact and plan integrity

All four accepted artifacts matched their accepted inventory SHA-256 values:

| Artifact | Observed SHA-256 |
|---|---|
| `DogwoodSharp.0.1.0-preview.1.nupkg` | `384e013a236bfcb9b761a92ff861f0df54b2e8a736a5f2c1fb778268307b1911` |
| `DogwoodSharp.0.1.0-preview.1.snupkg` | `e35ae30ef409b44402f32361dcec800a57b7499cd610e2345773d6adafbad563` |
| `DogwoodSharp.CedarSharp.0.1.0-experimental.1.nupkg` | `3d882e6be062ed998cf05e485b06dee4868819785e22fdf702d5050ba306daa4` |
| `DogwoodSharp.CedarSharp.0.1.0-experimental.1.snupkg` | `49cefe0d69af687659c60decb141c56a1773b0583784586cd3ee09e5ea1803fd` |

Publication plan hashes:

- failed-production live plan:
  `2d94a15a2c269d5847d5b9c030557f1788575c0989129ab0f257f04306e4f46b`;
- previously accepted qualification plan:
  `4212a5ed814da84a8750b81498e1d03737f4706048bc85e981f27b5f815ead01`.

The two are related but distinct artifacts; the correction did not alter either.