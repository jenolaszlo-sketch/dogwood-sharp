# Re-run the archived D2 corpus in a disposable, production-gated copy.
param(
    [Parameter(Mandatory)][ValidateSet('win-x64', 'linux-x64', 'osx-arm64')]
    [string] $RuntimeIdentifier,
    # Run only the archived-evidence integrity guard. This is a test-only
    # entry point for the disposable regression harness; CI never sets it.
    [switch] $GuardOnly
)

$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $true
Set-StrictMode -Version Latest

# The archive and its qualification baseline are immutable evidence. Keep this
# list deliberately narrower than docs/reviews: later qualification reports
# are allowed, while this archive and the two historical workflows/records
# are not.
$archiveRevision = 'b79fdffa07ac45cb49c5ee2ef100299f2d2adcf5'
$protectedPaths = @(
    'docs/reviews/d2-qualification',
    'docs/d1-acceptance.md',
    '.github/workflows/d1-qualification.yml',
    '.github/workflows/d2-qualification.yml'
)

function Get-GuardChanges([string] $Root) {
    $changes = @()
    $lines = @(& git -C $Root diff --name-status --find-renames --no-ext-diff --no-textconv $archiveRevision HEAD -- $protectedPaths)
    foreach ($line in $lines) {
        if ([string]::IsNullOrWhiteSpace($line)) {
            continue
        }
        $parts = $line -split "`t"
        $code = $parts[0]
        $kind = switch -Regex ($code) {
            '^A' { 'unauthorized addition' }
            '^D' { 'deletion' }
            '^M' { 'modification or replacement' }
            '^R' { 'replacement or rename' }
            '^C' { 'unauthorized copy' }
            '^T' { 'replacement (type changed)' }
            default { "unexpected change ($code)" }
        }
        $paths = if ($parts.Count -gt 1) { $parts[1..($parts.Count - 1)] -join ' -> ' } else { '<unknown path>' }
        $changes += [pscustomobject]@{ Code = $code; Kind = $kind; Path = $paths }
    }
    return $changes
}

function Assert-ArchivedR2Evidence([string] $Root) {
    if (-not (Test-Path (Join-Path $Root '.git'))) {
        throw "The archived-R2 guard requires a Git checkout at $Root."
    }

    $ancestor = $false
    try {
        & git -C $Root merge-base --is-ancestor $archiveRevision HEAD
        $ancestor = ($LASTEXITCODE -eq 0)
    }
    catch {
        $ancestor = $false
    }
    if (-not $ancestor) {
        throw "The archived-R2 baseline $archiveRevision is not an ancestor of HEAD."
    }

    $changes = @(Get-GuardChanges $Root)
    if ($changes.Count) {
        $details = ($changes | ForEach-Object { "  - $($_.Kind): $($_.Path) [$($_.Code)]" }) -join "`n"
        throw "Archived-R2 evidence integrity failed; protected paths changed since ${archiveRevision}:`n$details"
    }

    $worktree = @(& git -C $Root status --porcelain=v1 --untracked-files=all)
    if ($worktree.Count) {
        $details = ($worktree | ForEach-Object { "  - $_" }) -join "`n"
        throw "Archived-R2 evidence integrity requires a clean checkout; pending changes:`n$details"
    }
}

function Replace-Control([string] $Text, [string] $Original, [string] $Adapted) {
    if ([regex]::Matches($Text, [regex]::Escape($Original)).Count -ne 1) {
        throw "Expected exactly one archived D2 control matching $Original"
    }
    $Text.Replace($Original, $Adapted)
}

Push-Location (Split-Path $PSScriptRoot -Parent)
try {
    $root = (Get-Location).Path
    Assert-ArchivedR2Evidence $root
    if ($GuardOnly) {
        Write-Output 'Archived-R2 evidence guard passed.'
        return
    }

    $archive = 'docs/reviews/d2-qualification'
    $copy = 'artifacts/d2-r2/qualification'
    $tracked = @(git ls-files -- "$archive/")
    foreach ($file in $tracked | Where-Object { $_ -like "$archive/harness/*" -or $_ -eq "$archive/run.ps1" }) {
        $destination = Join-Path $copy $file.Substring($archive.Length + 1)
        New-Item -ItemType Directory -Force -Path (Split-Path -Parent $destination) | Out-Null
        Copy-Item -LiteralPath $file -Destination $destination -Force
    }

    $runner = Join-Path $copy 'run.ps1'
    $source = (Get-Content -Raw -LiteralPath $runner) -replace "`r`n", "`n"
    $source = Replace-Control $source @'
    $unexpected = @(git diff --name-only $baseline HEAD | Where-Object {
        $_ -notlike 'docs/reviews/d2-qualification/*' -and $_ -ne '.github/workflows/d2-qualification.yml'
    })
    if ($unexpected.Count -or (git status --porcelain)) {
        throw "Qualification requires a clean tree with only authorized changes: $unexpected"
    }
'@ @'
    $archiveRevision = 'b79fdffa07ac45cb49c5ee2ef100299f2d2adcf5'
    git merge-base --is-ancestor $archiveRevision HEAD
    $unexpected = @(git diff --name-only $archiveRevision HEAD -- docs/reviews/d2-qualification docs/d1-acceptance.md .github/workflows/d1-qualification.yml .github/workflows/d2-qualification.yml)
    if ($unexpected.Count -or (git status --porcelain)) {
        throw "R2 producer verification requires a clean checkout with intact historical evidence: $unexpected"
    }
'@
    $source = Replace-Control $source 'artifacts/d2-qualification/$RuntimeIdentifier' 'artifacts/d2-r2/corpus/$RuntimeIdentifier'
    $source = Replace-Control $source '    if ($ownershipFailures.Count) {' @'
    # Mixed D2 use followed by unload is a retained, unsupported diagnostic.
    $ownershipFailures = @($ownershipFailures | Where-Object { $_ -ne 'mixed-unload' })
    if ($ownershipFailures.Count) {
'@
    Set-Content -LiteralPath $runner -Value $source -Encoding utf8NoBOM -NoNewline

    # G3-ALIGN-02/ECR-04: the producer pin moved to dogwood-language 1.2.1 @
    # 0fd0c6c7 (Cedar exactly 4.14.0). Repoint the disposable copy's graph
    # assertions, managed identity check, and oracle at the aligned identity
    # recorded in the built native manifest; the archived original-D2 graph
    # keeps the historical 929f49e7 / 1.1.2 / 4.11.0 pin as an integrity check.
    $manifest = Get-Content -Raw -LiteralPath (
        Join-Path $root "artifacts/native/runtimes/$RuntimeIdentifier/native/dogwoodsharp-native.json") |
        ConvertFrom-Json
    $oldRevision = '929f49e7305534ac61ef06cf8e47269c596dc851'
    $revision = $manifest.dogwoodRevision
    $dogwoodVersion = $manifest.dogwoodVersion
    $cedarVersion = $manifest.cedarVersion
    if ($revision -eq $oldRevision) { throw 'The aligned pin is not recorded in the built manifest.' }

    $graph = Join-Path $copy 'harness/graph.py'
    $source = [IO.File]::ReadAllText($graph)
    $source = Replace-Control $source 'import sys' "import sys`nimport os"
    # G3-ALIGN-02: the bridge records the dogwood git source as branch=main
    # while the oracle copy pins rev=; compare git dependencies by commit.
    $source = Replace-Control $source @'
    versions = {entry["id"]: (entry["name"], entry["version"], entry["source"])
                for entry in data["packages"] if entry["source"] is not None}
'@ @'
    def normalize(source):
        if source.startswith("git+"):
            return source.split("#", 1)[1]
        return source
    versions = {entry["id"]: (entry["name"], entry["version"], normalize(entry["source"]))
                for entry in data["packages"] if entry["source"] is not None}
'@
    $source = Replace-Control $source @'
assert bridge == oracle == original
named = {key[0]: (key, value[0]) for key, value in bridge.items()}
for name in ("cedar-policy", "cedar-policy-core", "cedar-policy-formatter", "dogwood-language"):
    assert sum(key[0] == name for key in bridge) == 1
for name in ("cedar-policy", "cedar-policy-core"):
    assert named[name][0][1] == "4.11.0"
    assert set(named[name][1]) - {"default"} == {"datetime", "decimal", "ipaddr"}
assert named["cedar-policy-formatter"][0][1] == "4.11.0" and not named["cedar-policy-formatter"][1]
dogwood, features = named["dogwood-language"]
assert dogwood[1] == "1.1.2" and dogwood[2].endswith("#929f49e7305534ac61ef06cf8e47269c596dc851") and not features
'@ @"
assert bridge == oracle
named = {key[0]: (key, value[0]) for key, value in bridge.items()}
for name in ("cedar-policy", "cedar-policy-core", "cedar-policy-formatter", "dogwood-language"):
    assert sum(key[0] == name for key in bridge) == 1
cedar = os.environ["D2R2_CEDAR_VERSION"]
dogwood_version = os.environ["D2R2_DOGWOOD_VERSION"]
revision = os.environ["D2R2_DOGWOOD_REVISION"]
for name in ("cedar-policy", "cedar-policy-core"):
    assert named[name][0][1] == cedar
    assert set(named[name][1]) - {"default"} == {"datetime", "decimal", "ipaddr"}
assert named["cedar-policy-formatter"][0][1] == cedar and not named["cedar-policy-formatter"][1]
dogwood, features = named["dogwood-language"]
assert dogwood[1] == dogwood_version and dogwood[2] == revision and not features
# The archived original-D2 graph keeps the historical pin as an integrity check.
original_named = {key[0]: (key, value[0]) for key, value in original.items()}
assert original_named["cedar-policy"][0][1] == "4.11.0"
dogwood_original, _ = original_named["dogwood-language"]
assert dogwood_original[1] == "1.1.2" and dogwood_original[2] == "$oldRevision"
"@
    [IO.File]::WriteAllText($graph, $source)

    $consumer = Join-Path $copy 'harness/managed/Program.cs'
    $source = [IO.File]::ReadAllText($consumer)
    $oldIdentity = 'version.DogwoodRevision == "' + $oldRevision + '"'
    $newIdentity = 'version.DogwoodRevision == "' + $revision + '"'
    $source = Replace-Control $source $oldIdentity $newIdentity
    [IO.File]::WriteAllText($consumer, $source)

    $oracleToml = Join-Path $copy 'harness/oracle/Cargo.toml'
    $source = [IO.File]::ReadAllText($oracleToml)
    $oldRevPin = 'rev = "' + $oldRevision + '"'
    $newRevPin = 'rev = "' + $revision + '"'
    $source = Replace-Control $source $oldRevPin $newRevPin
    $oldCedarPolicy = 'cedar-policy = { version = "=4.11.0", default-features = false }'
    $newCedarPolicy = 'cedar-policy = { version = "=' + $cedarVersion + '", default-features = false }'
    $source = Replace-Control $source $oldCedarPolicy $newCedarPolicy
    $oldCedarCore = 'cedar-policy-core = { version = "=4.11.0", default-features = false }'
    $newCedarCore = 'cedar-policy-core = { version = "=' + $cedarVersion + '", default-features = false }'
    $source = Replace-Control $source $oldCedarCore $newCedarCore
    [IO.File]::WriteAllText($oracleToml, $source)
    # Seed the oracle lock from the bridge lock so the resolved third-party
    # graph is identical by construction, then let cargo touch the lock
    # minimally (root package rename, rev-pin source form) without upgrading.
    Copy-Item -LiteralPath (Join-Path $root 'native/dogwoodsharp-bridge/Cargo.lock') `
        -Destination (Join-Path $copy 'harness/oracle/Cargo.lock') -Force
    & (Get-Command cargo).Source metadata --format-version 1 --manifest-path $oracleToml |
        Out-Null

    # G3-ALIGN-02/ECR-04 changed two qualified behaviors the archived corpus
    # intents encode at 929f49e7: a declared reserved temporal field is now
    # rejected at schema augmentation (terminal "lower", no export) instead of
    # reaching the collision-check stage, and `when { false }` is a Cedar
    # validation error instead of a warning. Re-label those intents in the
    # disposable copy; the archive itself keeps the historical labels.
    $corpus = Join-Path $copy 'harness/corpus.py'
    $source = [IO.File]::ReadAllText($corpus)
    $intentPatches = @(
        @('add("cedar-warning-only", "warn",', 'add("cedar-warning-only", "validation",'),
        @('add("original-overwrite", "collision",', 'add("original-overwrite", "lower",'),
        @('add("equal-required-type", "collision",', 'add("equal-required-type", "lower",'),
        @('add("equal-optional-type", "collision",', 'add("equal-optional-type", "lower",'),
        @('add("shared-alias-chain", "collision",', 'add("shared-alias-chain", "lower",'),
        @('add("cross-namespace-alias", "collision",', 'add("cross-namespace-alias", "lower",'),
        @('add("transitive-group", "collision",', 'add("transitive-group", "lower",'),
        @('add("unconstrained-target", "collision",', 'add("unconstrained-target", "lower",'),
        @('add("multiple-affected-actions", "collision",', 'add("multiple-affected-actions", "lower",'),
        @('add("second-generated-field", "collision",', 'add("second-generated-field", "lower",'),
        @('add("first-of-many-conflicts", "collision",', 'add("first-of-many-conflicts", "lower",'),
        @('add("custom-distincter-collision", "collision",', 'add("custom-distincter-collision", "lower",'),
        @('add("unaffected-action", "export",', 'add("unaffected-action", "lower",'),
        @('add("list-scope", "collision",', 'add("list-scope", "lower",')
    )
    foreach ($pair in $intentPatches) {
        $source = Replace-Control $source $pair[0] $pair[1]
    }
    [IO.File]::WriteAllText($corpus, $source)

    # The historical overwrite assert assumed the collision case reached the
    # collision-check stage with augmented fields; assert the aligned contract
    # instead (reserved name rejected at augmentation, nothing exported).
    $qualify = Join-Path $copy 'harness/qualify.py'
    $source = [IO.File]::ReadAllText($qualify)
    $oldOverwrite = @'
    overwrite = next(row for row in evidence if row["case"] == "original-overwrite")["generated"][0]
    assert overwrite["original"]["type"] != overwrite["augmented"]["type"] and overwrite["augmented"]["required"]
'@
    $newOverwrite = @'
    # G3-ALIGN-02/ECR-04: the reserved generated name is rejected at schema
    # augmentation, so the historical collision case terminates at "lower"
    # with no export instead of reaching the collision-check stage.
    overwrite_row = next(row for row in evidence if row["case"] == "original-overwrite")
    assert overwrite_row["upstreamStage"] == "lower" and not overwrite_row["exported"]
'@
    $source = Replace-Control $source $oldOverwrite $newOverwrite
    [IO.File]::WriteAllText($qualify, $source)

    $env:D2R2_CEDAR_VERSION = $cedarVersion
    $env:D2R2_DOGWOOD_VERSION = $dogwoodVersion
    $env:D2R2_DOGWOOD_REVISION = $revision
    try {
        & "./$runner" -RuntimeIdentifier $RuntimeIdentifier -UseExistingProducerAssets
    }
    finally {
        Remove-Item -Path Env:D2R2_CEDAR_VERSION, Env:D2R2_DOGWOOD_VERSION, Env:D2R2_DOGWOOD_REVISION -ErrorAction SilentlyContinue
    }

    $out = "artifacts/d2-r2/corpus/$RuntimeIdentifier"
    foreach ($framework in @('net8.0', 'net10.0')) {
        $result = (Get-Content -Raw "$out/decoder-$framework.log").Trim()
        if ($result -cne 'DECODER controls=3 rejected=18 partial-schema-text-accepted=False') {
            throw "Archived decoder controls or QD2-01 remediation failed on ${framework}: $result"
        }
    }
}
finally {
    Pop-Location
}
