# Milestone roadmap

| Phase | Milestones | Decision gate |
| --- | --- | --- |
| Foundation | D0 discovery and build scaffolds | Accepted with qualifications |
| Language bridge | D1 parsing | **Accepted with qualifications and closed**; see [the owner record](d1-acceptance.md) |
| Validation | D2 lowering/schema validation | **Accepted with qualifications and closed**; see [the owner record](d2-acceptance.md) and [D2-QUAL-02](reviews/d2-qualification-02/README.md). |
| Execution feasibility | D3 CedarSharp; D4 events/reference temporal | **D3 closed with qualifications.** See the [D3 closure and release preparation record](reviews/d3-close-release-prep-01/README.md) and the [Q3-R1 independent requalification](reviews/d3-qualification-01-q3-r1/README.md). D4 and D5 remain separately unauthorized. |
| Reference conformance | D5 temporal authorization | Corpus parity and owner acceptance |
| Extensibility | D6 backend/provider contracts | Avoid undefined provider/failure behavior |
| Hardening | D7 threat-driven controls | Security qualification distinct from parity |
| Distribution | D8 packages, D9 preview, D10 stable | Exact artifact evidence and explicit release authorization |

D3 was implemented and independently requalified, and the owner accepted the
Q3-R1 disposition B with the documented residual qualifications. A preview
release candidate is prepared under `DOGWOOD-SHARP-D3-CLOSE-RELEASE-PREP-01`;
publication remains subject to separate explicit owner authorization. D4 and
D5 require separate commissions. A D3 host must account for the resident D2
bridge, validated bundle completeness and rule IDs reported separately from
Cedar text. Plugins can share the
default-context DogwoodSharp instance. Hot reload and unloadable
`AssemblyLoadContext` boundaries cannot reclaim the native image. Process
isolation is a future hosting option for image replacement or native-memory
reclamation. D6 is optional for an initial smaller preview and its included
features must pass D7. Dates depend on agreed scope and acceptance.

Separate roadmap items: durable temporal stores and recovery, production-grade
incremental temporal evaluation, distributed multi-agent reservation coordination,
additional RIDs, and a future Penghou.Hufu.Dogwood adapter. These belong to
separately commissioned work; Hufu integration never becomes a core dependency.

---

## Deferred Research Initiatives

### TI-001 — Temporal Authorization Intelligence

**Status:** DEFERRED — PENDING ARCHITECTURE AND FEASIBILITY COMMISSION

**Objective:** Investigate a database-backed, queryable, bitemporal authorization platform using existing CedarSharp, DogwoodSharp and MinigrafSharp libraries.

**Motivation:** Cedar provides expressive policy-based authorization but primarily addresses individual authorization decisions. We want to investigate complementary capabilities:
- Enumerate all principals with access to a resource
- Enumerate all resources accessible to a principal
- Explain why a permission exists
- Identify excessive, redundant or conflicting permissions
- Simulate the impact of policy and entity changes
- Reconstruct historical authorization decisions
- Distinguish what was effective at a particular time from what the system knew at that time
- Evaluate scheduled and future permissions
- Support both Cedar and Dogwood policies through a unified authorization and auditing interface

**Existing Components:**
- **CedarSharp:** Stable .NET binding to native Cedar engine; authoritative evaluation semantics; potential reference oracle for differential qualification
- **DogwoodSharp:** Temporal policy parsing, macro expansion, validation and lowering; experimental CedarSharp evaluation adapter; temporal policy expressions beyond ordinary Cedar policies
- **MinigrafSharp:** Embedded bitemporal graph database with recursive Datalog queries; prepared queries, explicit transactions, valid-time and transaction-time queries; potential persistence and query backend

**Architectural Direction:**
- Separate integration library (no cross-dependencies between component repositories)
- Distinguish: policy ingestion/validation → normalization/representation → temporal persistence → candidate discovery/query planning → authoritative evaluation → explanation/provenance → historical reconstruction/impact analysis
- Three independent temporal concepts: Dogwood policy temporal conditions, valid time, transaction time
- Pluggable persistence/query interfaces (MinigrafSharp not an irreversible dependency)
- Alternative backends: in-memory reference, Zhinu/SQLite, LatticeDbSharp

**Proposed Research Milestones:**
- **M0** — Existing component and upstream assessment
- **M1** — Common authorization representation
- **M2** — In-memory reference implementation
- **M3** — Temporal persistence feasibility
- **M4** — Authorization intelligence (ListPrincipalsAsync, ListResourcesAsync, ExplainAccessAsync, AuthorizeAtAsync, GetPermissionHistoryAsync, SimulatePolicyChangeAsync)
- **M5** — Policy-to-query compilation (Cedar partial evaluation, Datalog translation, sound candidate discovery)
- **M6** — Reliability and security qualification
- **M7** — Optional managed implementation research (only if justified)

**Dependencies:** CedarSharp stabilization, DogwoodSharp D3 closure, MinigrafSharp capabilities assessment

**Commission Boundaries:** Roadmap registration only. Do not commence implementation, create repository, modify existing libraries, or launch extensive research. Separate architecture and feasibility commission required.

---

## Reusable Publication Resilience Pattern

**Status:** RECORDED FOR ADOPTION ACROSS OTHER PENGHOU REPOSITORIES

**Objective:** Treat delayed package validation/indexing as a normal publication
lifecycle state instead of an exceptional failure.

**Required properties for reusable workflow adaptation:**

- Capture exact artifact identity before transport and preserve it across runs.
- Persist a write-ahead attempt record before transport and an accepted-upload
  record immediately after a successful transport response.
- Distinguish `attempt-initiated`, `upload-accepted`,
  `awaiting-visibility`, `verified`, `conflicting`, and `outcome-unknown`
  states.
- Resume from durable journal state; skip operations already verified.
- Poll accepted-but-not-visible states with bounded intervals and a maximum
  per-execution window.
- Reconcile current public state before applying escalation or timeout rules.
- Never automatically retry an ambiguous upload solely because a public endpoint
  returns HTTP 404.
- Use repository-signature-aware content verification for published packages.
- Verify symbol availability separately using symbol-server responses.
- Preserve an explicit manual-reconciliation gate for partial, conflicting or
  unresolved states.

**Adoption boundary:** Do not adopt this pattern by weakening publication
authorization, durable state, or manual reconciliation. Adapt it only with
owner-approved authorization and repository-specific qualification.

**Current DogwoodSharp adoption status:** CI publication continuation is
complete. All four authorized operations are published and verified, the
owner-authorized append-only manual-gate resolutions are recorded in the durable
journal, and the release tag and GitHub release are created against the accepted
product source. Evidence:
`docs/reviews/dogwood-sharp-pub-resume-01-r5/`.

## Maintenance mode (declared 2026-12-01, `DOGWOOD-SHARP-CONSOLIDATION-01`)

The repository is in **maintenance mode**: publication of
`DogwoodSharp 0.1.0-preview.1` is complete and verified, the publication
findings are closed, and the publication workstream is concluded. Only separately
authorized defect correction, security remediation and compatibility maintenance
is permitted; speculative enhancements, dependency upgrades, new versions and
automatic releases are not. Future product development requires explicit owner
reactivation. The future `CEDAR-DOGWOOD-WASM-PLAYGROUND-01` workstream is
separate and does not implicitly reactivate core library development. Full
declaration: `docs/MAINTENANCE-MODE.md`. Consolidation evidence:
`docs/reviews/dogwood-sharp-consolidation-01/`.
