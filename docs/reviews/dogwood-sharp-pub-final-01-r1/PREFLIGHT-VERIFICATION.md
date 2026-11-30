# DOGWOOD-SHARP-PUB-FINAL-01-R1 — Mandatory preflight re-establishment

Date: 2026-11-30  
Commission: `DOGWOOD-SHARP-PUB-FINAL-01-R1`  
Canonical main at preflight: `afdb490414ea6519a875fa7f6c672d045bff3840`, tree `cedc5fa3e4ea0fa80b37f626256f90a7ea21ad13`

## 1. Preflight result

**Preflight did NOT pass.**

Production publication was again **blocked before production credential acquisition and before production transport**. No production workflow was dispatched.

Raw evidence:

- `evidence/preflight/preflight-evidence.txt`
- `evidence/preflight/preflight-summary.json`
- `evidence/preflight/nuget-user-variable-observation.txt`
- `evidence/preflight/previous-final-manifest-verification.txt`
- `evidence/preflight/repository-variables.json`
- `evidence/preflight/publication-environment.json`

## 2. Established prerequisites

| Prerequisite | Independent result | Evidence |
|---|---|---|
| Repository synchronization | PASS | `HEAD` and `origin/main` both `afdb490414ea6519a875fa7f6c672d045bff3840` |
| Tracked tree cleanliness | PASS | tracked diff and staged diff empty |
| Previous final evidence manifest | PASS | 18/18 entries, 0 failures, 0 uncovered, 0 extra; manifest SHA-256 `abd9e9d77e2fda1032a7a4316116e3b7d12677a1e2b7fa978ee5a9c9dc925715` |
| Qualified implementation tree | PASS | `a26bc1d...` tree `6b35c38ced8c9b0cd3586a2eb884510b29bdce1d` |
| Qualified executable blobs | PASS | Reconcile `d4650924294ac4cbb9a89607d14d6aedd30c6586`; Invoke `dfa6845122ab2f8afdfd52dd583e2aedd1b6ff9e` |
| Qualified workflow blob | PASS | `.github/workflows/publish.yml` blob `8a0bef1525a395d8e7f665887412db892bf9eac4` |
| Accepted publication plan | PASS | SHA-256 `4212a5ed814da84a8750b81498e1d03737f4706048bc85e981f27b5f815ead01` |
| Workflow lock | PASS | `PUBLICATION_WORKFLOW_LOCK=VERIFIED` |
| Owner authorization applicability | PASS | `OWNER-AUTHORIZATION-PUBLICATION.json` remains present and bound to accepted inventory |
| Four authorized artifact hashes and sizes | PASS | all four artifacts matched the accepted inventory |
| Source artifact availability and retention | PASS | source artifact `15226757191` not expired; expires `2027-02-25T19:00:24Z` |
| Publication environment present | PASS | `nuget-publication` exists with owner reviewer |
| No unresolved manual-reconciliation gate | PASS | no live `publication-state` journal branch was observed |

## 3. Failed or unestablished prerequisites

### Blocker `FINAL-R1-F01` — `NUGET_USER` is still absent

Owner instruction stated that the required GitHub repository variable had been
addressed. Independent observation contradicts that statement for this variable:

- `gh api repos/jenolaszlo-sketch/dogwood-sharp/actions/variables` returned
  `{"variables":[],"total_count":0}`;
- `gh api repos/jenolaszlo-sketch/dogwood-sharp/actions/variables/NUGET_USER`
  returned HTTP 404 `Not Found`.

Effect: the qualified live publication workflow would fail before credentials and
transport at `Require NUGET_USER for live publication`.

Required owner action:

- set repository variable `NUGET_USER` to the approved NuGet profile username;
- allow independent re-observation through the repository variables API before
  dispatching production publication.

### Qualification `FINAL-R1-F02` — NuGet Trusted Publishing policy not independently observed

Owner instruction stated that the NuGet Trusted Publishing administrative
prerequisite had been addressed. The publisher’s private NuGet.org administrative
trust policy cannot be inspected through an authorized public API or repository
API available to this commission.

This is recorded as owner-provided administrative evidence only. It is **not**
claimed as independently verified. It does not release the obligation to verify
the policy before production publication.

Because the stronger independent blocker `FINAL-R1-F01` exists, the commission
did not attempt to use an authenticated workflow run as a substitute for
preflight policy verification. Doing so would have risked treating a failed
OIDC/login step as the first verification action after the preflight gate.

## 4. Remote availability observations

Package probes remained HTTP 404 for both authorized package IDs and versions.
This is consistent with first publication.

Symbol probes remained HTTP 403 for all four expected PDB keys. Per the qualified
decision matrix and explicit commission restriction, HTTP 403 was recorded as an
inconclusive observation and was not interpreted as availability or absence.

No current remote package or symbol publication was claimed.

## 5. Production state observed

| Check | Result |
|---|---|
| Production credentials acquired | No |
| Production OIDC requested | No |
| `dry_run=false` workflow dispatched | No |
| Production transport invoked | No |
| Live publication journal manual gate | None observed |
| Existing qualified non-production hosted run | `46182737860`, publish job skipped with `0` steps |

## 6. Stop decision

The only authorized next step is owner remediation of `FINAL-R1-F01` and explicit
verification of `FINAL-R1-F02`, followed by a fresh preflight in a subsequent
resumption commission. No production publication was attempted.