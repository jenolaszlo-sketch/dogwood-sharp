# DOGWOOD-SHARP-PUB-FINAL-01-R5 — Final findings register

Date: 2026-11-30

## 1. Findings

| ID | Finding | Severity | Status |
|---|---|---|---|
| `R5-F01` | Operation 1 transport endpoint accepted the `DogwoodSharp 0.1.0-preview.1` push, but the package is not publicly visible and the workflow stopped before all four authorized publication operations completed. | Mandatory publication-incompleteness | Open, blocking, owner reconciliation required |
| `R5-F02` | Public symbol availability probes return HTTP 403 and do not resolve publication state. | Inconclusive observation | Open, non-success, non-absence |

The durable manual-reconciliation gate is preserved by the journal. The workflow
was not redispatched, no transport was repeated, and no implementation change was
made.

## 2. Confirmed successful controls

- Owner acceptance and R5 authorization are recorded.
- Accepted baseline and administrative successor commit are identified.
- Production workflow plan identity verified:
  `2d94a15a2c269d5847d5b9c030557f1788575c0989129ab0f257f04306e4f46b`.
- Workflow lock verified.
- Four accepted artifacts remained byte-identical before execution.
- NuGet OIDC credential exchange succeeded.
- Durable journal correctly recorded attempt, upload acceptance, and the
  not-yet-visible reconciliation state.

## 3. Preserved constraints

- No rebuild or artifact substitution occurred.
- No implementation change was made under this commission.
- No unrelated code, dependency, or infrastructure change was introduced by this commission. An unrelated later `docs/roadmap.md` commit is disclosed in `REPOSITORY-STATE.md`; it did not alter publication-critical identities.
- Historical evidence and prior residuals preserved.
- The five pre-existing untracked leftovers remain preserved.
- No new qualification scope was introduced.

## 4. Required owner action

The owner must reconcile the NuGet.org accepted-but-not-visible operation 1 state
before any further publication action. The next valid action is a narrowly scoped
publication-state reconciliation commission, not an automatic retry.