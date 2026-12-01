# Upstream finding candidate — Cedar engine stack exhaustion on deeply nested policy expressions

**Recorded separately for potential upstream reporting. The upstream Cedar engine was NOT modified.**
Recorded during CEDAR-DOGWOOD-WASM-RESEARCH-01 / CEDAR-DOGWOOD-WASM-FEAS-02 (2026-12-01).
All evidence logs live in `C:\Users\Laszlos\source\repos\CedarDogwoodWasmResearch-01\logs\`.

## Observation

The official Cedar engine (wrapped here as `cedar-policy = 4.13.0` via CedarSharp, and
`cedar-policy-core = 4.11.0` via DogwoodSharp) parses and evaluates policy expressions with
unbounded recursion and no syntactic depth limit. On deeply nested input such as
`permit(...) when { ((((...(true)...)))) }`:

- **wasm32-unknown-emscripten** (5 MiB wasm stack, `-z stack-size=5242880`): evaluation survives
  depth ≤ 300, but at depth ≥ 500 the call stack is exhausted. In RESEARCH-01 the tab died hard
  (`[crash] page crashed`); in FEAS-02 the same input surfaced as
  `MONO_WASM: Maximum call stack size exceeded` (RangeError from recursive wasm frames in
  `dotnet.native.wasm`) with the scenario never completing — either way the tab is unrecoverable
  and no clean managed exception crosses the bridge.
  Evidence: `logs/cedar-browser-deep-{10,100,200,300,500,1000,2000,8000,32000}.log`,
  `logs/feas02-browser-rawdeep-500.log`.
  Root cause (source-verified): on `target_os = "emscripten"`, `stacker::remaining_stack()`
  returns `None`, so Cedar's `stack_size_check()` assumes sufficient stack
  (`unwrap_or(REQUIRED_STACK_SPACE)`), and the recursive descent through the expression never
  gets a guard signal before the linear wasm stack is gone.
- **Native win-x64, default 1 MiB main thread**: the *process* hard-crashes (stack overflow)
  already at depth ~100. On a 256 MiB-stack thread it survives depth 2000 but crashes at 32000.
  Evidence: `logs/native-baseline-deep.log`, `logs/native-baseline-deep-low.log`,
  `logs/native-baseline-deep-bigstack.log`.
- **Dogwood** (dogwood-language 1.1.2 @ 929f49e7) is immune on both platforms because its parser
  enforces an explicit limit: `"nesting exceeds the maximum depth of 32"`, returned as a
  structured diagnostic (status 0 reply) identically in browser and native.
  Evidence: `logs/dogwood-browser-deep-2000.log`, `logs/feas02-browser-root-full.log`
  (`dogwood.deep2000.firstDiagnostic`), `logs/native-baseline-deep.log`.

## Impact

Any host that feeds untrusted policy text to Cedar (a server process, or a browser tab) can be
killed by a ~1 KB crafted policy. In the browser the blast radius is one tab; on a server with
the default thread stack it is the whole process. This matters for any interactive playground
or API that accepts user-authored policies.

## Suggested upstream mitigation (for upstream consideration, not implemented here)

A parser/evaluator recursion-depth cap (Dogwood's depth-32 approach is a working precedent), or a
reliable remaining-stack check on emscripten (e.g. a linear-memory stack pointer check instead of
`stacker`, which reports `None` there).

## Scope note

This finding is about the upstream Cedar engine's behavior on adversarial input. The FEAS-02
input guard (`feas02/scenario/PlaygroundInputGuard.cs`) is a *playground-side* mitigation only
and is explicitly not claimed to be comprehensive denial-of-service protection.
