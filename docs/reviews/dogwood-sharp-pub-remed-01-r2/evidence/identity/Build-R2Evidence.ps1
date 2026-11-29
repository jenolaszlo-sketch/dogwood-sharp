param(
    [Parameter(Mandatory = $true)][string] $RepositoryRoot,
    [Parameter(Mandatory = $true)][string] $ScratchRoot
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

$package = Join-Path $RepositoryRoot 'docs/reviews/dogwood-sharp-pub-remed-01-r2'
$utf8 = New-Object System.Text.UTF8Encoding($false)
function Ensure-Directory([string] $Path) { New-Item -ItemType Directory -Force -Path $Path | Out-Null }
function Write-Lf([string] $Path, [string] $Text) {
    Ensure-Directory (Split-Path $Path -Parent)
    [System.IO.File]::WriteAllText($Path, (($Text -replace "`r`n", "`n") -replace "`r", "`n"), $utf8)
}
function Copy-Evidence([string] $Source, [string] $Relative) {
    if (!(Test-Path -LiteralPath $Source -PathType Leaf)) { throw "Missing evidence source: $Source" }
    $target = Join-Path $package $Relative
    Ensure-Directory (Split-Path $target -Parent)
    Copy-Item -LiteralPath $Source -Destination $target -Force
}
function Git-Text([string[]] $Arguments) {
    $lines = @(& git -C $RepositoryRoot @Arguments)
    if ($LASTEXITCODE -ne 0) { throw "git $($Arguments -join ' ') failed" }
    return ($lines -join "`n") + "`n"
}

Ensure-Directory $package

# Independent reproduction: sources, runner observations and raw operation data.
$originalProbe = 'C:\Users\Laszlos\source\repos\Solo\dogwood-sharp-pub-qual-01-r1\probes\PartialSymbolProbe.ps1'
$derivedProbe = Join-Path $RepositoryRoot 'docs/reviews/dogwood-sharp-pub-remed-01-r1/evidence/reproduction/PartialSymbolProbe-Derived.ps1'
Copy-Evidence $originalProbe 'evidence/reproduction/PartialSymbolProbe-Original.ps1'
Copy-Evidence $derivedProbe 'evidence/reproduction/PartialSymbolProbe-Derived.ps1'
Copy-Evidence (Join-Path $ScratchRoot 'Run-Probe.ps1') 'evidence/reproduction/Run-Probe.ps1'
Copy-Evidence (Join-Path $ScratchRoot 'Dump-Journal.ps1') 'evidence/reproduction/Dump-Journal.ps1'
Copy-Evidence (Join-Path $ScratchRoot 'baseline/partial-symbol.runner.json') 'evidence/reproduction/baseline-original-probe.runner.json'
Copy-Evidence (Join-Path $ScratchRoot 'baseline/journal-dump.json') 'evidence/reproduction/baseline-journal.json'
Copy-Evidence (Join-Path $ScratchRoot 'successor/partial-symbol.runner.json') 'evidence/reproduction/successor-original-probe.runner.json'
Copy-Evidence (Join-Path $ScratchRoot 'successor/original-probe.json') 'evidence/reproduction/successor-original-probe.json'
Copy-Evidence (Join-Path $ScratchRoot 'successor/journal-dump.json') 'evidence/reproduction/successor-journal.json'
foreach ($case in @('baseline', 'successor')) {
    $work = Join-Path $ScratchRoot "$case/partial-symbol"
    foreach ($name in @('operation.stdout.txt', 'operation.stderr.txt', 'transport.log', 'mock-requests.jsonl', 'journal.jsonl')) {
        $source = Join-Path $work $name
        if (Test-Path -LiteralPath $source -PathType Leaf) {
            Copy-Evidence $source "evidence/reproduction/$case-$name"
        }
    }
}
$diffOutput = Join-Path $ScratchRoot 'derived-probe.diff'
& git diff --no-index -- $originalProbe $derivedProbe 2>&1 | Out-File -LiteralPath $diffOutput -Encoding utf8
Copy-Evidence $diffOutput 'evidence/reproduction/derived-probe.diff'

# All seven independently re-executed suites and their per-control raw results.
Copy-Evidence (Join-Path $ScratchRoot 'Run-Controls.ps1') 'evidence/controls/Run-Controls.ps1'
Get-ChildItem (Join-Path $ScratchRoot 'controls') -File | Where-Object { $_.Extension -in @('.json', '.log') } | ForEach-Object {
    Copy-Evidence $_.FullName "evidence/controls/$($_.Name)"
}
foreach ($directory in @('archive-evidence', 'github-journal-evidence', 'journal-evidence', 'recovery-evidence', 'symbol-recovery-evidence')) {
    $sourceDirectory = Join-Path $ScratchRoot "controls/$directory"
    Get-ChildItem $sourceDirectory -File | ForEach-Object {
        Copy-Evidence $_.FullName "evidence/controls/$directory/$($_.Name)"
    }
}

# Narrow independent probes added by R2. These are observation harnesses only;
# none changes the production implementation.
foreach ($probe in @(
    @{ source = 'Probe-RestartBypass.ps1'; result = 'restart-bypass/result.json'; name = 'restart-bypass' },
    @{ source = 'Probe-InitialUpload.ps1'; result = 'initial-upload/result.json'; name = 'initial-upload-positive-control' },
    @{ source = 'Probe-RestartAfterHold.ps1'; result = 'restart-after-hold/result.json'; name = 'full-availability-after-hold' },
    @{ source = 'Probe-PostUploadPartial.ps1'; result = 'post-upload-partial/result.json'; name = 'post-upload-transient-partial' }
)) {
    Copy-Evidence (Join-Path $ScratchRoot $probe.source) "evidence/probes/$($probe.name).ps1"
    Copy-Evidence (Join-Path $ScratchRoot $probe.result) "evidence/probes/$($probe.name).json"
}

# Hosted workflow evidence, downloaded independently from GitHub.
Copy-Evidence (Join-Path $ScratchRoot 'hosted/run.log') 'evidence/hosted/hosted-run.log'
Copy-Evidence (Join-Path $ScratchRoot 'hosted/artifact/publication-plan.json') 'evidence/hosted/publication-plan.json'
Copy-Evidence (Join-Path $ScratchRoot 'hosted/artifact/source-metadata.json') 'evidence/hosted/source-metadata.json'
$runJson = & gh run view 46182737860 --json status,conclusion,headSha,event,workflowName,url,createdAt,attempt,jobs
if ($LASTEXITCODE -ne 0) { throw 'gh run view failed' }
Write-Lf (Join-Path $package 'evidence/hosted/run.json') ($runJson -join "`n")

# Exact implementation identity and diffs.
$handoff = '2828c84d79ed5eb01ce84a4b42e027903a489a1d'
$candidate = 'a26bc1d6ebbec2423a04571336fa606c2847d84e'
$baseline = '141f85e948da6298d479fb843901b88343de1967'
Write-Lf (Join-Path $package 'evidence/identity/candidate-to-handoff-files.txt') (Git-Text @('diff', '--name-only', $candidate, $handoff))
Write-Lf (Join-Path $package 'evidence/identity/baseline-to-handoff-files.txt') (Git-Text @('diff', '--name-status', $baseline, $handoff))
Write-Lf (Join-Path $package 'evidence/identity/implementation-numstat.txt') (Git-Text @('diff', '--numstat', $baseline, $candidate, '--', 'scripts/publication/Reconcile-Publication.ps1', 'scripts/publication/Invoke-PublicationOperation.ps1', 'scripts/publication/tests/Mock-PublicationRegistry.ps1', 'scripts/publication/tests/Test-PublicationSymbolRecovery.ps1', 'docs/release-operations.md', 'docs/reviews/dogwood-sharp-pub-prep-01/publication-workflow.lock.json'))
Write-Lf (Join-Path $package 'evidence/identity/object-identities.txt') (Git-Text @('show', '--no-patch', '--format=commit %H%ntree %T%nparent %P', $candidate, $handoff, $baseline))

$declaredTree = '82e07f1cbd6beea9e5cf60f6d6cbb60ee6aee85d'
& git -C $RepositoryRoot cat-file -e $declaredTree 2>$null
$declaredTreeTypeExit = $LASTEXITCODE
$allObjects = @(& git -C $RepositoryRoot cat-file --batch-all-objects --batch-check='%(objectname)')
if ($LASTEXITCODE -ne 0) { throw 'Unable to enumerate Git objects' }
$prefixMatches = @($allObjects | Where-Object { $_.StartsWith('82e07f1') })

$artifactExpected = [ordered]@{
    'DogwoodSharp.0.1.0-preview.1.nupkg' = '384e013a236bfcb9b761a92ff861f0df54b2e8a736a5f2c1fb778268307b1911'
    'DogwoodSharp.0.1.0-preview.1.snupkg' = 'e35ae30ef409b44402f32361dcec800a57b7499cd610e2345773d6adafbad563'
    'DogwoodSharp.CedarSharp.0.1.0-experimental.1.nupkg' = '3d882e6be062ed998cf05e485b06dee4868819785e22fdf702d5050ba306daa4'
    'DogwoodSharp.CedarSharp.0.1.0-experimental.1.snupkg' = '49cefe0d69af687659c60decb141c56a1773b0583784586cd3ee09e5ea1803fd'
}
$artifactRows = @()
foreach ($name in $artifactExpected.Keys) {
    $path = "docs/reviews/dogwood-sharp-pub-prep-01/artifacts/$name"
    $full = Join-Path $RepositoryRoot $path
    $observed = (Get-FileHash -LiteralPath $full -Algorithm SHA256).Hash.ToLowerInvariant()
    $baselineBlob = (& git -C $RepositoryRoot rev-parse "$baseline`:$path").Trim()
    $handoffBlob = (& git -C $RepositoryRoot rev-parse "$handoff`:$path").Trim()
    $artifactRows += [ordered]@{
        file = $name
        expectedSha256 = $artifactExpected[$name]
        observedSha256 = $observed
        sha256Unchanged = ($observed -ceq $artifactExpected[$name])
        baselineBlob = $baselineBlob
        handoffBlob = $handoffBlob
        gitBlobUnchanged = ($baselineBlob -ceq $handoffBlob)
    }
}

$candidateToHandoff = @(& git -C $RepositoryRoot diff --name-only $candidate $handoff)
$baselineToHandoff = @(& git -C $RepositoryRoot diff --name-only $baseline $handoff)
$baselineToHandoffImplementation = @($baselineToHandoff | Where-Object { $_ -notlike 'docs/reviews/dogwood-sharp-pub-remed-01-r1/*' })
$expectedSix = @(
    'docs/release-operations.md',
    'docs/reviews/dogwood-sharp-pub-prep-01/publication-workflow.lock.json',
    'scripts/publication/Invoke-PublicationOperation.ps1',
    'scripts/publication/Reconcile-Publication.ps1',
    'scripts/publication/tests/Mock-PublicationRegistry.ps1',
    'scripts/publication/tests/Test-PublicationSymbolRecovery.ps1'
)
$identity = [ordered]@{
    schemaVersion = 1
    commission = 'DOGWOOD-SHARP-PUB-REMED-01-R2'
    recordedAtUtc = [DateTime]::UtcNow.ToString('o')
    handoff = [ordered]@{
        commit = $handoff
        tree = (& git -C $RepositoryRoot rev-parse "$handoff^{tree}").Trim()
        reconcileBlob = (& git -C $RepositoryRoot rev-parse "$handoff`:scripts/publication/Reconcile-Publication.ps1").Trim()
        invokeBlob = (& git -C $RepositoryRoot rev-parse "$handoff`:scripts/publication/Invoke-PublicationOperation.ps1").Trim()
    }
    implementationCandidate = [ordered]@{
        commit = $candidate
        resolvedTree = (& git -C $RepositoryRoot rev-parse "$candidate^{tree}").Trim()
        parent = (& git -C $RepositoryRoot rev-parse "$candidate^").Trim()
        declaredTree = $declaredTree
        declaredTreeCatFileExitCode = $declaredTreeTypeExit
        repositoryObjectCount = $allObjects.Count
        objectsWithDeclaredPrefix = $prefixMatches.Count
        declaredTreeExists = ($declaredTreeTypeExit -eq 0 -or $prefixMatches.Count -gt 0)
        reconcileBlob = (& git -C $RepositoryRoot rev-parse "$candidate`:scripts/publication/Reconcile-Publication.ps1").Trim()
        invokeBlob = (& git -C $RepositoryRoot rev-parse "$candidate`:scripts/publication/Invoke-PublicationOperation.ps1").Trim()
    }
    rejectedBaseline = [ordered]@{
        commit = $baseline
        tree = (& git -C $RepositoryRoot rev-parse "$baseline^{tree}").Trim()
        reconcileBlob = (& git -C $RepositoryRoot rev-parse "$baseline`:scripts/publication/Reconcile-Publication.ps1").Trim()
        invokeBlob = (& git -C $RepositoryRoot rev-parse "$baseline`:scripts/publication/Invoke-PublicationOperation.ps1").Trim()
    }
    acceptedReleaseCandidate = [ordered]@{
        commit = '58b0a3332391d85cdf19fd7b794d79516d2ecdfe'
        tree = '4c535ac8640ec5a1086d0956017e80b63850ef98'
    }
    executableImplementationIdenticalCandidateToHandoff = (
        ((& git -C $RepositoryRoot rev-parse "$candidate`:scripts/publication/Reconcile-Publication.ps1").Trim() -ceq (& git -C $RepositoryRoot rev-parse "$handoff`:scripts/publication/Reconcile-Publication.ps1").Trim()) -and
        ((& git -C $RepositoryRoot rev-parse "$candidate`:scripts/publication/Invoke-PublicationOperation.ps1").Trim() -ceq (& git -C $RepositoryRoot rev-parse "$handoff`:scripts/publication/Invoke-PublicationOperation.ps1").Trim())
    )
    candidateToHandoffChangedFileCount = $candidateToHandoff.Count
    candidateToHandoffChangesOnlyR1Package = (@($candidateToHandoff | Where-Object { $_ -notlike 'docs/reviews/dogwood-sharp-pub-remed-01-r1/*' }).Count -eq 0)
    baselineToHandoffChangedFileCount = $baselineToHandoff.Count
    baselineToHandoffNonPackageChangedFileCount = $baselineToHandoffImplementation.Count
    declaredSixFileImplementationInventory = $expectedSix
    sixFileImplementationInventoryExact = (@(Compare-Object @($expectedSix | Sort-Object) @($baselineToHandoffImplementation | Sort-Object)).Count -eq 0)
    artifacts = $artifactRows
}
Write-Lf (Join-Path $package 'evidence/identity/identity-reconciliation.json') (($identity | ConvertTo-Json -Depth 8) + "`n")

# Run the repository's own lock verifier independently.
$lockOutput = Join-Path $package 'evidence/identity/workflow-lock.log'
& powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $RepositoryRoot 'scripts/publication/Test-WorkflowLock.ps1') -RepositoryRoot $RepositoryRoot -LockPath (Join-Path $RepositoryRoot 'docs/reviews/dogwood-sharp-pub-prep-01/publication-workflow.lock.json') 2>&1 | Out-File -LiteralPath $lockOutput -Encoding utf8
if ($LASTEXITCODE -ne 0) { throw 'Workflow lock verification failed' }

Write-Host "R2 evidence copied to $package"
