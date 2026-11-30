# DOGWOOD-SHARP-PUB-FINAL-01-R4 — Identities and reproduction

Date: 2026-11-30

## 1. Baseline and successor identities

| Subject | Commit | Tree / Blob |
|---|---|---|
| R4 baseline | `0e77fc9b5c3c6bd5614d3aa69b2acfea8fca1406` | `d7370a5f366565086fc0a154b61252ccbc32a923` |
| R4 corrected successor | `1bdff003d34b190f2c6e5f9f4bcf4416c2e9d4af` | `dd59bbabefae19e8c2a16e636dfcd4d347998f30` |
| Rejected `Invoke-PublicationOperation.ps1` | at baseline | `dfa6845122ab2f8afdfd52dd583e2aedd1b6ff9e` |
| Corrected `Invoke-PublicationOperation.ps1` | at successor | `26f4a735e4947fcda5b89dcd0d85e1c5be90b714` |
| `Reconcile-Publication.ps1` | unchanged | `d4650924294ac4cbb9a89607d14d6aedd30c6586` |
| `.github/workflows/publish.yml` | unchanged | `b50924fd5677dbeaa6248a27474dfbbd49fa9b47` |

## 2. Reproduced rejected failure

Hosted run:

- `46451738834`;
- log: `evidence/rejected-hosted/run.log`;
- observed:
  `PUBLICATION_OPERATION_REFUSED: Reconciliation did not return a state for
  DogwoodSharp.0.1.0-preview.1.nupkg`;
- transport marker absent;
- production journal unchanged.

This reproduced the original production failure at the actual
`Invoke-PublicationOperation` → `Reconcile-Publication` → report-consumer boundary.

## 3. Corrected hosted verification

Hosted run:

- `46455180318`;
- log: `evidence/corrected-hosted/run.log`;
- conclusion success;
- operating system: Ubuntu 26.04.1 LTS;
- PowerShell 7.6.10.

Corrected production path evidence:

- reconciliation stdout:
  `PACKAGE DogwoodSharp 0.1.0-preview.1 not-previously-attempted-and-absent push`;
- report row status: `not-previously-attempted-and-absent`;
- report row action: `push`;
- report result: `no-conflict`;
- durable authorizer reached journal-write boundary and stopped with read-only
  HTTP 403;
- production transport marker absent;
- production journal SHA unchanged.

Corrected local legitimate-boundary evidence:

- local journal initialized;
- operation reached transport with blocker:
  `PUBLICATION_OPERATION=1 TRANSPORT=package
  FILE=DogwoodSharp.0.1.0-preview.1.nupkg`;
- blocker exit 77 produced operation exit 2 and
  `publication-outcome-unknown`, as required after a durable attempted-but-
  unknown transport;
- no real remote transport or remote durable attempt occurred.