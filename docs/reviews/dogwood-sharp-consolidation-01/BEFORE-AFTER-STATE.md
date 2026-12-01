# DOGWOOD-SHARP-CONSOLIDATION-01 — Before-and-after repository state

Date: 2026-12-01
Commission: `DOGWOOD-SHARP-CONSOLIDATION-01`

Repository: `D:\projects\dogwood-sharp` → `origin/main`
(`https://github.com/jenolaszlo-sketch/dogwood-sharp.git`)

## 1. Baseline acceptance check

The `DOGWOOD-SHARP-PUB-RESUME-01-R5` baseline was independently re-established
before any destructive action:

| Baseline identity | Expected | Observed | Match |
|---|---|---|---|
| `main` | `133d6d4b0e7952a136c1d44414bdc4ba954627e8` | `133d6d4b0e7952a136c1d44414bdc4ba954627e8` | yes |
| `origin/main` | same | same | yes |
| main tree | — | `80bb00b0c2c0e0e02940923d48f10e6d5639b190` | recorded |
| Tag `v0.1.0-preview.1` target | `58b0a3332391d85cdf19fd7b794d79516d2ecdfe` | `58b0a3332391d85cdf19fd7b794d79516d2ecdfe` | yes |
| GitHub release | `464696215` | `464696215` (prerelease, `v0.1.0-preview.1`) | yes |
| Journal branch | `publication-state` | present, blob `e5cb91d64fee9971d50001fe939c39ad95fe78b2` | yes |
| Journal records | 30, `sequence-completed` | 30, `sequence-completed` | yes |
| R3 evidence manifest | 26/26 | 26/26 verified | yes |
| R4 evidence manifest | 7/7 | 7/7 verified | yes |
| R5 evidence manifest | 26/26 | 26/26 verified | yes |

No discrepancy from the accepted baseline was found.

## 2. Before state

| Property | Before |
|---|---|
| Working copies | 5 (1 canonical + 4 linked worktrees) |
| Local branches | `main` |
| Remote branches | `main`, `publication-state`, 8 × `publication-state-qual-r1*` |
| Stashes | none |
| Working tree | 7 untracked files/dirs (unique local R5-R1 material) |
| `main` vs `origin/main` | identical |
| Tags | `v0.1.0-preview.1` |

## 3. After state

| Property | After |
|---|---|
| Working copies | 1 (canonical only) |
| Linked worktrees | none |
| Local branches | `main` only |
| Remote branches | unchanged (all retained) |
| Stashes | none |
| Working tree | clean (consolidation evidence package tracked) |
| `main` vs `origin/main` | identical |
| Tags | `v0.1.0-preview.1` (unchanged) |
| `publication-state` | unchanged, 30 records, final `sequence-completed` |

## 4. Raw dumps

`evidence/state-dumps/before-state.txt` and
`evidence/state-dumps/after-state.txt` are the literal command outputs captured at
each stage.