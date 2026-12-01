# DOGWOOD-SHARP-PUB-RESUME-01-R4 — Specific release blocker

Date: 2026-12-01
Commission: `DOGWOOD-SHARP-PUB-RESUME-01`

## 1. Blocker

`RESUME-F04` — the CedarSharp **net8.0** symbol PDB is not available on the NuGet
symbol service after an accepted symbol-package upload.

- Artifact: `DogwoodSharp.CedarSharp.0.1.0-experimental.1.snupkg`
  (`49cefe0d69af687659c60decb141c56a1773b0583784585cd3ee09e5ea1803fd`)
- Symbol key: `AAB34EC1682D4A44B1B5B8497C44187Affffffff`
  (`lib/net8.0/DogwoodSharp.CedarSharp.pdb`)
- Upload accepted by the endpoint in production run `46608783713`
  (`Created https://www.nuget.org/api/v2/symbolpackage/ 904ms`,
  "Your package was pushed."; journal sequences 20–21, 09:44 UTC).
- Observed state at 2026-12-01 11:17 local (10:17 UTC), ~93 minutes after
  acceptance: HTTP **404**.

The accepted artifact contains the net8.0 PDB with the expected identity
(`4ab913b2f208f72578be593210a5a370f67dad6de12c8c19d4242e2d66de1981`), so the
uploaded content is complete and correct
(`evidence/artifact/cedar-snupkg-pdb-hashes.txt`).

## 2. Control probes (same method, same time)

| Key | Result |
|---|---|
| CedarSharp net8.0 (`AAB34EC1…87Affffffff`) | **404** |
| CedarSharp net10.0 (`81AEB2DE…A176ffffffff`) | 200, 18 752 bytes |
| DogwoodSharp net8.0 (verified control) | 200, 22 636 bytes |
| DogwoodSharp net10.0 (verified control) | 200, 22 912 bytes |

Probes use `GET` with the `SymbolChecksum: SHA256:<expected pdb checksum>` header,
the same request the qualified reconciliation uses. Plain `GET`/`HEAD` without
that header returns 403 for every key, including verified controls, so unheadered
probes prove nothing and are not used as evidence.

Evidence: `evidence/direct-probes/symbol-server-direct-probes.txt`.

## 3. Observation history

| Time (UTC) | CedarSharp net10.0 | CedarSharp net8.0 | Source |
|---|---|---|---|
| 09:53 | available-matching | 404 | production run gate (journal seq 23) |
| ~10:00 | 404 | 404 | read-only reconciliation |
| 10:17–10:22 | available-matching | 404 (6 polls, 60 s apart) | `evidence/reconciliation/operation4-partial-symbol-availability.json` |
| 11:17 | 200 (18 752 B) | 404 | `evidence/direct-probes/symbol-server-direct-probes.txt` |

The net10.0 PDB is intermittent; the net8.0 PDB has **never** been observed in any
probe over ~93 minutes. The qualified reconciliation therefore reports
`symbol-state-requires-manual-reconciliation` (partial: 1 of 2 expected PDBs
present) and the durable journal holds
`manual-reconciliation-required` for this operation
(`evidence/production/publication-state-journal.jsonl`, sequences 23–24).

## 4. Why this is not resolvable in this cycle

1. No automatic retry is authorized: the durable partial-symbol gate exists to
   prevent re-upload without owner reconciliation.
2. The owner-authorized manual-gate resolution transition
   (`Resolve-PublicationManualGate.ps1`) refuses unless the operation is publicly
   observed in its verified state (`symbols-available-and-verified`). Operation 4
   does not meet that condition, and the owner authorization
   (`DOGWOOD-SHARP-PUB-PREP-01-PUBLICATION-1`, `manualGateResolution`) covers
   operation 1 only.
3. The content is proven correct and already accepted, so re-uploading the same
   artifact would not fix an indexing-side absence and would require a new owner
   decision outside this commission's prohibitions.

## 5. Required owner action

Investigate the NuGet symbol service for this accepted symbol package
(`DogwoodSharp.CedarSharp/0.1.0-experimental.1` symbol ingestion, net8.0 PDB,
key `AAB34EC1682D4A44B1B5B8497C44187Affffffff`). If the net8.0 PDB becomes
available and matching, an explicit owner-authorized append-only manual-gate
resolution for operation 4 may be recorded and verified. If it stays absent, the
release cannot be closed from this artifact set and the owner must decide the
disposition (including whether a corrected symbol package requires a new
commissioned build).

## 6. Current release state

Operations 1–3 are published and verified. Operation 4 is behind the durable
gate. No Git tag, no GitHub release, no release announcement. Terminal
disposition: **B — PUBLICATION PENDING WITH DURABLE STATE**.