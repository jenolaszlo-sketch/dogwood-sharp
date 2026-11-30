# DOGWOOD-SHARP-PUB-FINAL-01-R4 — Hosted production-path verification

Date: 2026-11-30

## 1. Purpose

This hosted verification exercised the actual Ubuntu GitHub Actions production
boundary, not only a conventional pre-credential dry run.

It established that the corrected implementation:

- produces the expected reconciliation report;
- makes the expected package row consumable by the publication operation;
- reaches the legitimate initial-publication authorization boundary;
- still enforces durable-attempt and fail-closed recovery semantics;
- does not invoke real production transport.

## 2. Rejected reproduction run

Run: `46451738834`

Observed failure:

```text
PUBLICATION_OPERATION_REFUSED: Reconciliation did not return a state for DogwoodSharp.0.1.0-preview.1.nupkg.
```

Raw log: `evidence/rejected-hosted/run.log`.

## 3. Corrected host run

Run: `46455180318`

Observed production-path behavior:

- verify publication script identities;
- setup .NET `10.0.404`;
- read-only production journal;
- real live publication plan hash assertion;
- reconcile report row exists;
- package row:
  `not-previously-attempted-and-absent` / action `push`;
- operation reaches durable journal write and stops under read-only diagnostic
  permissions;
- production transport marker absent;
- production journal SHA unchanged.

Observed local legitimate-boundary behavior:

- local journal initialized;
- real package row is consumed;
- operation reaches transport blocker;
- transport marker records:
  `nuget push ... DogwoodSharp.0.1.0-preview.1.nupkg`;
- blocker exit yields operation exit 2 and
  `publication-outcome-unknown`.

Raw log: `evidence/corrected-hosted/run.log`.

## 4. Credential and transport boundary

No production credential, OIDC token, or real package transport was used. The
local transport boundary used an explicit diagnostic transport blocker. It proved
that the corrected workflow reaches transport only after successful durable
write-ahead and reconciliation, and that failed transport is not treated as
success.