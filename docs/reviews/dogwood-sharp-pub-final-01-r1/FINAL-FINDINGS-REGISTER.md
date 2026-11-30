# DOGWOOD-SHARP-PUB-FINAL-01-R1 — Final findings register

Date: 2026-11-30

## 1. Preserved closed findings

The following findings remain closed and were not reopened:

| Finding | Status |
|---|---|
| `R2-F01` | Closed by owner acceptance of independently verified identity correction |
| `R1-F03-01` | Closed by owner acceptance of inherited independently verified functional qualification |

The previous controlled-publication commission and its historical disposition
`C` remain unchanged.

## 2. New findings

| ID | Finding | Severity | Status |
|---|---|---|---|
| `FINAL-R1-F01` | `NUGET_USER` GitHub repository variable is absent despite owner instruction that prerequisites were addressed. | Mandatory publication prerequisite | Open, blocking production before credential acquisition and transport |
| `FINAL-R1-F02` | NuGet Trusted Publishing policy is not independently observable; owner-provided administrative claim only. | Mandatory publication prerequisite, unverified | Open, blocking production until independently verified or verified through the authorized mechanism before transport |

No production publication, OIDC credential acquisition, transport, or Git history
change occurred while investigating these findings.

## 3. Non-blocking observations

- Repository synchronization and tracked-tree cleanliness passed.
- The previous final evidence package manifest passed: 18/18, 0 uncovered.
- Qualified implementation, workflow, plan, workflow lock, artifact, source
  artifact, and retention checks all passed.
- Remote package probes remained HTTP 404, consistent with first publication.
- Symbol probes remained HTTP 403 and were not treated as availability or absence.
- The transient difference in the captured untracked-file count was caused by the
  active `docs/reviews/dogwood-sharp-pub-final-01-r1/` evidence directory and does
  not alter the five preserved legacy leftovers.
- No credential, token, secret, API key, or administrative password is recorded in
  this evidence package.

## 4. Preserved residual qualifications

1. Repository-admin journal truncation/rollback remains outside the accepted
   threat model.
2. No repository certificate fingerprint is pinned.
3. Publication is bounded by artifact retention ending
   `2027-02-25T19:00:24Z`.
4. Independent human administrative approval remains outside the requirement
   under the accepted solo-maintainer model.

## 5. Final disposition

**C — PUBLICATION BLOCKED BEFORE PRODUCTION TRANSPORT.**

No package or symbol was published. No partial or ambiguous publication state was
created.

## 6. Required owner action

1. Create repository variable `NUGET_USER`.
2. Provide or independently confirm NuGet Trusted Publishing for owner
   `jenolaszlo-sketch`, repository `dogwood-sharp`, workflow `publish.yml`,
   environment `nuget-publication`, both package IDs, and new-package permission.
3. Resume only after a fresh preflight can observe both prerequisites.