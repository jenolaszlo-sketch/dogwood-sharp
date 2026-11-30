# DOGWOOD-SHARP-PUB-FINAL-01-R3 — Preflight and workflow correction

Date: 2026-11-30  
Commission: `DOGWOOD-SHARP-PUB-FINAL-01-R3`  
Baseline before correction: `91e817d29a056131fdc36ab7aa5202d3fc710146`  
Corrected workflow commit: `147e610cad0cf439cacd18f8a77be735cd43a2b6`

## 1. Established Baize convention inspected

Canonical Baize repository: `jenolaszlo-sketch/penghou-baize`

Relevant Baize publication convention:

- NuGet authentication uses `NuGet/login@v1`;
- `NUGET_USER` is referenced as `secrets.NUGET_USER`, not `vars.NUGET_USER`;
- the publish job requests `id-token: write` and `contents: read`;
- the login step consumes the Trusted Publishing token output;
- packages and `.snupkg` symbol packages are pushed with the temporary API-key
  output.

DogwoodSharp already used the same `NuGet/login` action and OIDC permission
model. The only material mismatch was `vars.NUGET_USER` instead of the configured
repository secret.

## 2. Minimum correction applied

Changed exactly three references in `.github/workflows/publish.yml`:

```text
${{ vars.NUGET_USER }} -> ${{ secrets.NUGET_USER }}
```

Lock updated transparently:

| Identity | Value |
|---|---|
| Old qualified workflow blob | `8a0bef1525a395d8e7f665887412db892bf9eac4` |
| Corrected workflow blob | `b50924fd5677dbeaa6248a27474dfbbd49fa9b47` |
| New workflow lock blob | `5c72abe35d1734c80e16b252ff9e3118344ee91c` |
| Lock verification | `PUBLICATION_WORKFLOW_LOCK=VERIFIED` |

No publication implementation script, accepted artifact, publication plan,
durable-attempt mechanism, reconciliation logic, partial-symbol recovery control,
manual gate, or closed finding was modified.

## 3. Scoped verification before production

Verified:

- `NUGET_USER` repository secret exists, by GitHub secret metadata only. Its
  value was not retrieved, exposed, or logged.
- Repository variable remains absent; this is expected and no longer blocks
  because the workflow consumes a secret.
- Corrected workflow lock verifies.
- Workflow input safety: 21/21.
- Hosted non-production dry-run `46408844557` succeeded.
- Dry-run publication-plan artifact SHA-256:
  `4212a5ed814da84a8750b81498e1d03737f4706048bc85e981f27b5f815ead01`.
- The four accepted artifacts remained byte-identical.

Evidence: `evidence/workflow-alignment.txt`.

## 4. Repository state after correction

- `HEAD` before production dispatch: `147e610cad0cf439cacd18f8a77be735cd43a2b6`
- `origin/main`: same
- changed paths: workflow and workflow lock only.
- Local main and remote main agreed before production dispatch.