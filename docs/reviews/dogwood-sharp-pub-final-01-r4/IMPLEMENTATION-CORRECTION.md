# DOGWOOD-SHARP-PUB-FINAL-01-R4 — Minimal implementation correction

Date: 2026-11-30

## 1. Correction scope

The only production implementation correction is in
`scripts/publication/Invoke-PublicationOperation.ps1`.

The child reconciliation argv builder now:

1. omits `-JournalPath` when it is null, empty, or whitespace;
2. keeps `-JournalPath` after `-File` and before child-script parameters so it is
   passed to `Reconcile-Publication.ps1`, not interpreted by `pwsh`;
3. preserves all other argument order and values.

No decision semantics were changed.

## 2. Preserved behavior

The correction does not:

- replace missing reconciliation results with a permissive default;
- classify HTTP 403 as availability or absence;
- alter durable-attempt recording;
- alter package or symbol reconciliation;
- alter manual-reconciliation or partial-symbol recovery gates;
- rebuild, repack, re-sign, substitute, or modify accepted artifacts;
- change the accepted publication plan;
- change the production publication workflow.

The unchanged expected behavior was demonstrated by the corrected hosted run:
an absent legitimate first package was `not-previously-attempted-and-absent` with
action `push`, while a durable local attempt followed by blocker exit 77 became
`publication-outcome-unknown` / hold rather than silently succeeding.

## 3. Transparent lock update

The publication workflow lock was updated transparently:

| Identity | Value |
|---|---|
| Approved lock baseline commit | `d8966ad6c798098ab4333a4ff8ed21c3df246f97` |
| Corrected `Invoke-PublicationOperation.ps1` blob | `26f4a735e4947fcda5b89dcd0d85e1c5be90b714` |
| Lock verifier output | `PUBLICATION_WORKFLOW_LOCK=VERIFIED` |

The rejected workflow blob was not revalidated as the production workflow
identity: `publish.yml` remains `b50924fd5677dbeaa6248a27474dfbbd49fa9b47`.

Evidence:

- `evidence/identity/identity-artifact-workflow-evidence.txt`
- `evidence/controls/`