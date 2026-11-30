# DOGWOOD-SHARP-PUB-FINAL-01 — Mandatory publication preflight

Date: 2026-11-30  
Phase: preflight before production credential acquisition or production transport

## 1. Preflight result

**Preflight did NOT pass.**

Production publication was **blocked before production credential acquisition
and before production transport**. No workflow dispatch with `dry_run=false`,
OIDC credential acquisition, `NuGet/login`, API key use, transport invocation,
symbol publication, release tag, or GitHub release was performed.

Raw evidence: `evidence/preflight/preflight-evidence.txt`,
`evidence/preflight/preflight-summary.json`.

## 2. Established prerequisites

| Prerequisite | Result | Evidence |
|---|---|---|
| Local main and `origin/main` agree | PASS | both at `823170f7fadcd366de69799a7bdd005edd8f8d2a` |
| Tracked working tree clean | PASS | `git diff --name-only HEAD` empty; `git diff --cached --name-only` empty |
| Qualified implementation tree | PASS | `a26bc1d...` tree `6b35c38ced8c9b0cd3586a2eb884510b29bdce1d` |
| Qualified executable blobs | PASS | Reconcile `d4650924294ac4cbb9a89607d14d6aedd30c6586`; Invoke `dfa6845122ab2f8afdfd52dd583e2aedd1b6ff9e` |
| Qualified workflow identity | PASS | `.github/workflows/publish.yml` blob `8a0bef1525a395d8e7f665887412db892bf9eac4` |
| Identity-correction manifest | PASS | 16 entries, 0 failures |
| Accepted publication plan | PASS | SHA-256 `4212a5ed814da84a8750b81498e1d03737f4706048bc85e981f27b5f815ead01` |
| Accepted artifact availability and identity | PASS | all four accepted artifacts matched inventory SHA-256 and size |
| Source artifact availability and retention | PASS | artifact `15226757191` not expired; expires `2027-02-25T19:00:24Z` |
| Publication workflow lock | PASS | `PUBLICATION_WORKFLOW_LOCK=VERIFIED` |
| Live owner authorization record present | PASS | `OWNER-AUTHORIZATION-PUBLICATION.json` created for this commission |
| Publication environment present | PASS | `nuget-publication` exists with owner reviewer |
| No unresolved manual-reconciliation gate | PASS | no live `publication-state` journal branch observed |

## 3. Failed or unestablished prerequisites

### Blocker 1 — `NUGET_USER` repository variable is not configured

Evidence:

- `gh api repos/jenolaszlo-sketch/dogwood-sharp/actions/variables` returned
  `total_count = 0`.

Effect: the qualified workflow refuses live publication before credentials and
transport because the `Require NUGET_USER for live publication` step fails.

Required owner action:

- set the repository variable `NUGET_USER` to the approved NuGet profile
  username.

### Blocker 2 — NuGet trusted publishing prerequisite not independently verified

Evidence:

- `evidence/preflight/publication-environment.json` verifies the GitHub
  publication environment;
- NuGet.org Trusted Publishing configuration cannot be confirmed without
  initiating live OIDC credential acquisition, which this commission prohibits
  before prerequisites are established.

Effect: the prerequisite is unverified, not failing. The correct action is to
stop before production publication rather than acquire production credentials.

Required owner action:

- confirm NuGet Trusted Publishing for repository
  `jenolaszlo-sketch/dogwood-sharp`, workflow `.github/workflows/publish.yml`,
  environment `nuget-publication`, and both package IDs;
- provide that confirmation before the next controlled publication attempt.

## 4. Remote availability observations

Package availability probes returned HTTP 404 for both authorized package IDs
and both authorized package versions. This is consistent with first publication.

Symbol availability probes returned HTTP 403. Under the qualified verification
criteria, HTTP 403 was not treated as either conclusive availability or
conclusive absence. Because production publication did not begin, symbol
availability was not expanded into a claim.

No partial, ambiguous, or unknown publication state was created.

## 5. Production execution state

| Check | Result |
|---|---|
| Production credentials acquired | No |
| Production OIDC requested | No |
| `dry_run=false` workflow dispatched | No |
| Production transport invoked | No |
| Package published | No |
| Symbols published | No |
| Live publication journal manual gate | None observed |

The next valid step is owner remediation of Blocker 1 and Blocker 2, followed by
a fresh preflight and a separately authorized controlled publication attempt.