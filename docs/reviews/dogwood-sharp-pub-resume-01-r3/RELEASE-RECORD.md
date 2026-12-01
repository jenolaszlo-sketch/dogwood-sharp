# DOGWOOD-SHARP-PUB-RESUME-01-R3 — Release record

Date: 2026-12-01  
Commission: `DOGWOOD-SHARP-PUB-RESUME-01`

## 1. Release status

Release finalization did not occur.

No Git tag was created. No GitHub release was created. No public release
announcement was made.

The reason is the open CedarSharp symbol manual gate `RESUME-F04`.

## 2. Published release components

| Component | Version | Status | Public URL |
|---|---|---|---|
| `DogwoodSharp` | `0.1.0-preview.1` | Published and verified | `https://www.nuget.org/packages/DogwoodSharp/0.1.0-preview.1` |
| DogwoodSharp symbols | `0.1.0-preview.1` | Published and verified | NuGet symbol service |
| `DogwoodSharp.CedarSharp` | `0.1.0-experimental.1` | Published and verified | `https://www.nuget.org/packages/DogwoodSharp.CedarSharp/0.1.0-experimental.1` |
| DogwoodSharp.CedarSharp symbols | `0.1.0-experimental.1` | Pending behind durable manual gate | NuGet symbol service |

## 3. Required finalization gate

Before any tag or GitHub release:

1. all four publication operations must be verified;
2. CedarSharp symbols must be available and matching;
3. the CedarSharp symbol manual gate must be resolved only by explicit owner
   authorization;
4. final evidence must be sealed and repository synchronization verified.

Any future tag must reference accepted product source commit:

`58b0a3332391d85cdf19fd7b794d79516d2ecdfe`.