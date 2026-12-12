# DogwoodSharp.CedarSharp

The experimental adapter lowers Dogwood policies into Cedar policy bundles and uses CedarSharp to evaluate the resulting policy and schema.

| Package | Corrective graph | Role |
| --- | --- | --- |
| `DogwoodSharp.CedarSharp` | `0.1.0-experimental.2-rc.2` | Experimental authorization adapter |
| `DogwoodSharp` | `0.2.0-rc.2` | Dogwood lowering and native assets |
| `CedarSharp` | `1.1.0-rc.1` | Cedar evaluation and native assets |

The adapter is managed-only and has exact dependencies on both engines. The two engine RCs carry Windows x64 and Linux x64 glibc native assets. The three packages target .NET 8 and .NET 10. macOS ARM64 is deferred for this RC.

An enforcement host grants only on a completed, error-free authorization with `Authorized` and `IsCleanAllow` both true. Run both engines at startup. Keep the whole package graph and native manifests aligned. Treat operational failures as refusal and keep them distinct from policy denials.

The D3 historical results apply to the specific subjects in the [qualification records](../../docs/reviews/). This experimental corrective candidate has outstanding assurance work and no general production qualification. The [publication procedure](../../docs/ci-publishing.md) governs any later release.
