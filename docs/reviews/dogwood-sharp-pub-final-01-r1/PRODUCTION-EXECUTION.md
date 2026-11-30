# DOGWOOD-SHARP-PUB-FINAL-01-R1 — Production execution record

Date: 2026-11-30

## 1. Execution outcome

**No production publication was executed.**

The mandatory preflight failed before credential acquisition. The production
workflow was not dispatched with `dry_run=false`.

## 2. Actions deliberately not taken

For auditability, the following actions were deliberately not taken:

- `gh workflow run` with `dry_run=false`;
- `NuGet/login`;
- GitHub Actions OIDC token request;
- production credential acquisition;
- direct `dotnet nuget push`;
- package transport;
- symbol transport;
- manual bypass of the qualified workflow;
- blind retry of an incomplete or failed operation;
- release tagging or GitHub release creation.

## 3. Workflow identity reserved for the authorized attempt

The intended production workflow inputs remain:

- `release_candidate`: `58b0a3332391d85cdf19fd7b794d79516d2ecdfe`;
- `source_run_id`: `46053558029`;
- `source_run_attempt`: `1`;
- `owner_authorization_id`: `DOGWOOD-SHARP-PUB-PREP-01-PUBLICATION-1`;
- `dry_run`: `false`;
- `publication_environment`: `nuget-publication`;
- `destination`: `https://api.nuget.org/v3/index.json`.

The workflow and implementation identities remained qualified:

- `.github/workflows/publish.yml`: `8a0bef1525a395d8e7f665887412db892bf9eac4`;
- `Reconcile-Publication.ps1`: `d4650924294ac4cbb9a89607d14d6aedd30c6586`;
- `Invoke-PublicationOperation.ps1`: `dfa6845122ab2f8afdfd52dd583e2aedd1b6ff9e`.

## 4. Existing non-production workflow evidence

Run `46182737860` remained the only qualified hosted dry-run evidence:

- conclusion `success`;
- verify job success;
- publish job skipped with `0` steps;
- publication plan SHA-256
  `4212a5ed814da84a8750b81498e1d03737f4706048bc85e981f27b5f815ead01`.

That run did not publish, acquire production credentials, or invoke production
transport.

## 5. Why publication stopped

The preflight found:

1. `NUGET_USER` repository variable absent;
2. NuGet Trusted Publishing policy not independently observed.

This is a pre-transport block, not a partial or ambiguous publication state.