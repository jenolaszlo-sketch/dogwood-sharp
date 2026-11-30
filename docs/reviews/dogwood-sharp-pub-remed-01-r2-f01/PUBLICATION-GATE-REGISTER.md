# DOGWOOD-SHARP-PUB-REMED-01-R2-F01 — Publication and identity gate register

Commission: `DOGWOOD-SHARP-PUB-REMED-01-R2-F01`  
Date: 2026-11-30  
Scope: identity correction plus scoped evidence-integrity gates. Functional
publication gates are inherited, not re-executed here.

## 1. Functional publication gates (inherited)

The following independently established R2 functional gates remain applicable to
the corrected implementation identity:

| Gate | Inherited result | Basis |
|---|---|---|
| Partial availability cannot authorize transport | PASS | baseline 1 incorrect transport; successor 0 transport |
| Classification is journal-independent | PASS | partial hold regardless of no attempt, ambiguous attempt, or accepted upload |
| Restart cannot bypass manual gate | PASS | recorded hold blocks later absent/full observations with 0 transport |
| Complete/empty inventories keep prior behavior | PASS | all matching 0; all absent first publication authorized with exactly 1 |
| Manual reconciliation cannot be implicitly replaced by automatic retry | PASS | later observations refused with 0 transport |
| Both packages and variable PDB counts consistent | PASS | both packages and synthetic three-PDB controls pass |
| Ambiguous observations cannot authorize publication | PASS | unavailable/429/503/unknown/conflict/journal-inconsistent cases refuse or hold |
| Targeted and regression controls | PASS | 106/106 controls |
| Legitimate first publication positive control | PASS | exactly 1 transport where allowed |
| Hosted publication gate | PASS | verify success; publish skipped with 0 steps |

These results were not re-executed during this commission. Applicability is
established by unchanged executable blobs and unchanged artifacts/workflow/plan.

Evidence: `EVIDENCE-INHERITANCE.md`.

## 2. Identity and provenance gates (independently verified here)

| Gate | Verified result | Evidence |
|---|---|---|
| Correct implementation tree resolved directly from Git | PASS | `a26bc1d -> 6b35c38ced8c9b0cd3586a2eb884510b29bdce1d` |
| Withdrawn false tree is not a Git object | PASS | `cat-file` exit `128`; `rev-parse --verify` exit `128` |
| False-tree prefix absent from object database | PASS | `3036` objects; `0` prefix matches |
| Producer correction commit identity exact | PASS | `6e731f04d9cd81331ab12b04544839eef63eda4b`, tree `e91556611685818b66744b011018b2070bc8de33` |
| Producer parent equals canonical baseline | PASS | parent `37b729b42e354b1c97ce93e4932e24a25630b11d`, tree `b4724c33fbe96ea227a4805c206d2816623a5f0b` |
| Executable implementation blobs identical across reviewed commits | PASS | `d465...c6586` and `dfa6...ff9e` at `a26bc1d`, `2828c84`, `37b729b`, `6e731f0` |
| No production implementation change since successor | PASS | `scripts/`, `src/`, `.github/` diffs empty |
| Historical identity references bounded to documentation | PASS | 47 false-tree references; 0 outside `docs/reviews`, 0 in scripts/workflows/dependencies |
| Historical evidence preserved | PASS | 92/92 R1; 83/83 preserved R1; 42/42 original; 61/61 successor; 130/130 R2 |
| Accepted artifacts unchanged | PASS | artifact/inventory/lock/plan/workflow blobs unchanged |
| Workflow lock preserved and verified | PASS | exit `0`, `PUBLICATION_WORKFLOW_LOCK=VERIFIED` |
| Hosted provenance reconciled | PASS | run `46182737860` head SHA `a26bc1d`, publish job skipped 0 steps |
| Publication plan unchanged | PASS | SHA-256 `4212a5ed814da84a8750b81498e1d03737f4706048bc85e981f27b5f815ead01` |

## 3. Publication-activity gate

No prohibited publication or credential activity occurred in this commission:

- no NuGet package publication;
- no symbol publication;
- no production OIDC credential acquisition;
- no live owner publication authorization;
- no release tag or GitHub release;
- no production implementation change;
- no dependency change;
- no historical evidence rewrite.

## 4. Remaining gate

Identity correction is verified. The remaining mandatory release gate before any
publication is a separate, explicit owner publication authorization decision.
This register grants no such authorization.