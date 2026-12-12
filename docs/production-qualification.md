# Public RC production qualification boundary

The public release candidates for Dogwood and its experimental CedarSharp adapter are `DogwoodSharp 0.2.0-rc.1` and `DogwoodSharp.CedarSharp 0.1.0-experimental.2-rc.1`. The latter requires `CedarSharp [1.1.0-rc.1]` and `DogwoodSharp [0.2.0-rc.1]`. The public engine packages carry Windows x64 and Linux x64 glibc natives. macOS ARM64 remains deferred.

The [Linux replay](https://github.com/jenolaszlo-sketch/dogwood-sharp/actions/runs/49014978911) uses the frozen 929f49e7 patched oracle, the unchanged 124-case corpus and the three authentic public packages. Removing locally staged native images eliminated the earlier Cedar SDK mismatch in both Linux framework cells. Two historical observations still differ. The wrong-parent fixture reaches a lowering exception before request conformance. The undeclared-action fixture is refused with a different stage or diagnostic result from the frozen register. Both remain visible as failed controls pending contract adjudication. This replay covers historical comparison against an older reference and has no implication of general upstream equivalence.

The source README and notice describe the public RC versions and platform scope. Public archive contents are immutable. Complete native dependency and notice review remains a prerequisite for a subsequent package release.
