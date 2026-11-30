# DOGWOOD-SHARP-PUB-FINAL-01 — Publication execution record

Date: 2026-11-30

## 1. Execution outcome

**No production publication was executed.**

The mandatory preflight failed before credential acquisition. The production
workflow was not dispatched with `dry_run=false`.

## 2. Exact actions not taken

For auditability, the following actions were deliberately not taken:

- `gh workflow run` with `dry_run=false`;
- `NuGet/login`;
- GitHub Actions OIDC token request;
- production credential acquisition;
- direct `dotnet nuget push`;
- symbol transport;
- manual bypass of the qualified workflow;
- blind retry of an incomplete publication operation;
- release tagging;
- GitHub release publication.

## 3. Pre-existing qualified workflow run

Only the previously qualified hosted dry-run was used as evidence:

- workflow run `46182737860`;
- conclusion `success`;
- verify job success;
- publish job skipped with `0` steps;
- accepted plan SHA-256
  `4212a5ed814da84a8750b81498e1d03737f4706048bc85e981f27b5f815ead01`.

That run is not a production publication.

## 4. Workflow inputs reserved for the authorized attempt

The intended workflow inputs remain constrained to:

- `release_candidate`: `58b0a3332391d85cdf19fd7b794d79516d2ecdfe`;
- `source_run_id`: `46053558029`;
- `source_run_attempt`: `1`;
- `owner_authorization_id`: `DOGWOOD-SHARP-PUB-PREP-01-PUBLICATION-1`;
- `dry_run`: `false`;
- `publication_environment`: `nuget-publication`;
- `destination`: `https://api.nuget.org/v3/index.json`.

Any future dispatch must use these values only after the failed prerequisites are
remediated and a fresh preflight passes.

## 5. Why publication stopped

The preflight found:

1. `NUGET_USER` repository variable absent;
2. NuGet Trusted Publishing prerequisite not independently verified.

This is disposition `C`, blocked before production transport. It is not a partial
or ambiguous publication state.