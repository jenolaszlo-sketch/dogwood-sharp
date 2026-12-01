# DOGWOOD-SHARP-CONSOLIDATION-01 — WASM research preservation record

Date: 2026-12-01
Commission: `DOGWOOD-SHARP-CONSOLIDATION-01`

## 1. Location and recoverability status

| Attribute | Value |
|---|---|
| Location | `C:\Users\Laszlos\source\repos\CedarDogwoodWasmResearch-01` |
| Volume | 7 407 files, 805 327 760 bytes |
| Version control | **none** (not a git repository, no remote) |
| Remotely recoverable | **no** — this is the only copy |
| Disposition | **Preserved in place; not deleted** |

The research material is not present in the DogwoodSharp repository. Because it
is the only copy and is not remotely recoverable, it was preserved and its
integrity recorded rather than removed.

## 2. Integrity record

`evidence/wasm-research-integrity/wasm-research-integrity.txt` records the
SHA-256 of all 275 authoritative files (documentation, logs, native baselines and
native sources). The five large reproducible Blazor/build-output trees
(`cedar-app`, `combined-app`, `dogwood-app`, `poc`, `feas02/app`, ~5.7 GB
combined) are inventoried by file count and byte total and excluded from hashing;
they are reproducible from the preserved reproduction instructions.

Authoritative material additionally preserved inside this evidence package
(`evidence/wasm-research-preservation/`, 106 files, 1 595 658 bytes): the ten
root research documents, all 80 log files, the FEAS-02 report, the native
baseline source, and both native (Rust) source trees. This makes the research
*authoritative record* recoverable from the Git remote even though the working
research directory remains local-only.

## 3. Content confirmed present (per §7 of the commission)

| Required item | Evidence |
|---|---|
| `CEDAR-DOGWOOD-WASM-RESEARCH-01` | `RESEARCH-REPORT.md`, `APPROACH-COMPARISON.md`, `COMPATIBILITY-FINDINGS.md`, `FINAL-RECOMMENDATION.md`, `SOURCE-IDENTITIES.md`, `TOOLCHAIN-INVENTORY.md`, `REPRODUCTION.md`, `EVIDENCE-INDEX.md` |
| `CEDAR-DOGWOOD-WASM-FEAS-02` | `FEAS02-REPORT.md`, `FEAS02-UPSTREAM-STACK-EXHAUSTION.md`, `feas02/README.md` |
| Native and WASM comparison baselines | `native-baseline/` sources and `native-baseline-*.log` entries in the evidence index |
| 77/77 matching result keys | `FEAS02-REPORT.md`: browser-vs-native diff of all 77 comparable result keys, **ALL MATCH** after the documented normalizations; `feas02-diff-*.log` |
| Rust static library and Blazor WASM integration configuration | `cedar-native/`, `dogwood-native/` (preserved), `cedar-app`, `dogwood-app`, `combined-app`, `feas02/app` (reproducible outputs) |
| Adapter fail-closed behavior evidence | `cedar-browser-1..3.log`, `cedar-browser-deep-*.log`, `dogwood-browser-1..3.log` and the FEAS-02 guard/fail-closed scenario logs |
| Toolchain and dependency identities | `TOOLCHAIN-INVENTORY.md`; pinned Rust 1.94.0 (cedar) / 1.99.1 (dogwood), `--locked` builds recorded in the logs |
| Known feasibility qualifications | `FEAS02-UPSTREAM-STACK-EXHAUSTION.md` (wasm stack exhaustion at deep nesting), `COMPATIBILITY-FINDINGS.md` |
| Reproduction instructions | `REPRODUCTION.md` |
| Prototype source | `poc/`, `research/` prototypes in the repository (`research/CedarSharp.E1*`, `research/interop-spike`, `research/CedarSharp.Spike`) |

## 4. Recommendation for the next commission

`CEDAR-DOGWOOD-WASM-PLAYGROUND-01` should place this material under version
control in a remote repository as its first action. Until then it is preserved
locally with the integrity record above. No playground work was performed by
this commission.