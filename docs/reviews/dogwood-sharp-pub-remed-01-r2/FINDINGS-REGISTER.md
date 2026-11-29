# FINDINGS-REGISTER.md — R2 findings and observations

Commission: `DOGWOOD-SHARP-PUB-REMED-01-R2`  
Qualification date: 2026-11-29  
Qualification HEAD: `2828c84d79ed5eb01ce84a4b42e027903a489a1d`

## 1. Findings

### `R2-F01` — False declared remediation implementation tree

- **Status:** open, blocking
- **Severity:** mandatory identity contradiction
- **Class:** evidence/identity defect, not an executable-behavior defect

**Statement.** The producer package declares the remediation implementation tree
of `a26bc1d6ebbec2423a04571336fa606c2847d84e` as
`82e07f1cbd6beea9e5cf60f6d6cbb60ee6aee85d` in
`docs/reviews/dogwood-sharp-pub-remed-01-r1/README.md:53` and
`docs/reviews/dogwood-sharp-pub-remed-01-r1/R2-HANDOFF.md:50`.

**Independent facts.**

- `a26bc1d^{tree}` resolves to
  `6b35c38ced8c9b0cd3586a2eb884510b29bdce1d`.
- `82e07f1cbd6beea9e5cf60f6d6cbb60ee6aee85d` is not a valid Git object.
- The repository has 2905 objects and zero objects with prefix `82e07f1`.
- The real implementation blobs are present and identical across `a26bc1d` and
  `2828c84`:
  - `Reconcile-Publication.ps1`: `d4650924294ac4cbb9a89607d14d6aedd30c6586`
  - `Invoke-PublicationOperation.ps1`: `dfa6845122ab2f8afdfd52dd583e2aedd1b6ff9e`

**Materiality.** The commission requires exact commit/tree/blob identities. A
declared subject identity that does not exist makes the producer identity record
self-contradictory. This cannot be converted into a residual because the object
graph actively contradicts it: either the record is wrong, or the identity it
names is unverifiable. Both cases are unacceptable for an evidence chain that is
intended to let an independent qualifier know what code was tested.

**Boundary of the defect.** R2 found no production defect. The baseline failure
and successor hold reproduce exactly, all transport counts are correct, and the
accepted artifacts and workflow lock are unchanged. The defect prevents
qualification of the producer's identity record; it does not prove that the
remediation is unsafe.

**Disposition.** Documented and blocking. Not remediated here. R1 historical
bytes remain unmodified.

**Required next action.** Issue an append-only superseding identity record that
states the false value and the resolved value, and independently reverify the
implementation blobs at the resolved tree before any publication authorization.

Evidence: `evidence/identity/identity-reconciliation.json`,
`evidence/identity/object-identities.txt`.

### `R1-F03-01` functional status

- **Producer finding:** partial symbol availability authorized an upload.
- **R2 functional result:** remediated and verified.
- **Formal closure:** not granted by R2.

**Basis.** On `141f85e`, the unchanged original probe performed exactly 1
transport invocation of the partial `.snupkg`. On `2828c84`, the same probe
performed 0 invocations, recorded
`symbol-state-requires-manual-reconciliation`, and wrote a durable
`manual-reconciliation-required` record. The targeted suite provides 27/27
controls including one-of-N, N-1, mixed, ambiguous-attempt, accepted-upload, and
recorded-hold cases.

**Why formal closure is withheld.** The required correction is functionally
verified, but `R2-F01` blocks the commissioned requalification because the
identity record is contradicted.

Evidence: `PUBLICATION-GATE-REGISTER.md`,
`evidence/reproduction/`,
`evidence/controls/symbol-recovery-27.json`.

## 2. Non-blocking observations

### `O-R2-01` — Original probe serialization hang on the baseline

- **Severity:** harness observation only
- **Status:** closed, no production impact

The unchanged original probe reached the unsafe baseline state and then hung in
its final `ConvertTo-Json` step because the transport log was non-empty. R2 read
the transport count and journal directly from raw files. The same original probe
completes on the successor, where the transport log is empty.

This asymmetry confirms the failure is in probe serialization, not publication
logic. The producer's derived copy is a legitimate serialization-only projection.

Evidence: `evidence/reproduction/baseline-original-probe.runner.json`,
`evidence/reproduction/derived-probe.diff`,
`evidence/reproduction/successor-original-probe.runner.json`.

### `O-R2-02` — Legitimate first publication is not over-blocked

- **Severity:** none
- **Status:** pass

The R2 positive control proves the correction does not disable first publication.
With all expected PDBs absent, no durable attempt, a fresh consistent journal, and
symbols staged at the upload step, operation 2 performed exactly 1 transport
invocation and reached `symbols-available-and-verified`.

Evidence: `evidence/probes/initial-upload-positive-control.json`.

### `O-R2-03` — Post-upload partial indexing becomes a durable owner-required state

- **Severity:** operational consideration, not a safety failure
- **Status:** observed

In the R2 post-upload sequence, run 1 legitimately uploaded the symbol package
with exactly 1 transport invocation while only one of two expected PDBs became
visible. Run 2 then recorded a durable manual-reconciliation hold and performed 0
invocations. Run 3, after all PDBs became visible, was refused with 0 invocations
because the manual gate precedes reconciliation.

The safe behavior is correct: no unsafe transport occurred and the manual state
cannot be silently overwritten. The operational consequence is that owner
reconciliation is required to clear the state; it does not self-heal after
symbol indexing catches up.

Evidence: `evidence/probes/post-upload-transient-partial.json`.

### `O-R2-04` — Restart and full availability do not bypass the manual gate

- **Severity:** none
- **Status:** pass

With a recorded partial hold, two subsequent conditions both refuse before
transport:

- every expected PDB now absent (`transportCount = 0`, exit 1);
- every expected PDB now present and matching (`transportCount = 0`, exit 1).

No new `attempt-initiated`, no `upload-accepted`, and no journal rewrite occurs.

Evidence: `evidence/probes/restart-bypass.json`,
`evidence/probes/full-availability-after-hold.json`.

## 3. Prior findings and constraints preserved

The R2 package does not reinterpret the R1 independent findings. It preserves:

- `F-01` payload/signature constraints, including the un-pinned repository
  certificate fingerprint residual;
- `F-02` journal constraints, including the administrative rollback/truncation
  residual outside the agreed threat model;
- `R1-F03-01` as the subject defect, functionally remediated;
- `F-04` input-safety constraints;
- the four residual limitations from `DOGWOOD-SHARP-PUB-PREP-01`.

No finding is waived, and no finding is expanded.

## 4. Disposition linkage

`R2-F01` alone is sufficient to withhold support. The final disposition is
recorded in `QUALIFICATION.md`:

**C — NOT SUPPORTED; ONE OR MORE MANDATORY IDENTITY REQUIREMENTS ARE
CONTRADICTED.**