# DOGWOOD-SHARP-PUB-FINAL-01-R4 — Root cause

Date: 2026-11-30  
Commission: `DOGWOOD-SHARP-PUB-FINAL-01-R4`

## 1. Production symptom

Authorized production run `46409060821` failed at operation 1 before transport:

```text
PUBLICATION_OPERATION_REFUSED: Reconciliation did not return a state for DogwoodSharp.0.1.0-preview.1.nupkg.
```

That failure was not credential acquisition and not package transport. The durable
production journal remained at `journal-initialized`; the remote package probes
remained HTTP 404.

## 2. Rejected implementation boundary

The rejected implementation always passed an empty `-JournalPath` argv element to
`Reconcile-Publication.ps1` whenever operation 1 used repository-backed journal
storage without a local journal file.

The hosted rejected diagnostic established the argv mechanism:

- command-expression probe:
  `ConvertTo-Json: A parameter cannot be found that matches parameter name
  'JournalPath'`;
- file-script probe stdout:
  `["-JournalPath","-Sentinel","non-empty-sentinel"]`;
- `ARGUMENT_PROBE=EMPTY_ARGUMENT_LOST`.

The exact captured child invocation therefore showed `-JournalPath` consumed
`-AuthorizationId` as its value. This shifted all remaining named arguments and
left the reconcile script with unbound arguments. The reconcile script never
wrote the expected report row, and publication operation 1 refused before
transport.

## 3. Why this is production-only

The Windows qualification harness did not exercise the same Unix
`Start-Process` empty-argument behavior. The correction specifically preserves
existing Windows behavior while ensuring the optional parameter is omitted when
empty and remains after `-File` so it is passed to the child script rather than
interpreted by `pwsh`.

Raw evidence:

- `evidence/rejected-hosted/run.log`
- `evidence/rejected-hosted/failed.log`