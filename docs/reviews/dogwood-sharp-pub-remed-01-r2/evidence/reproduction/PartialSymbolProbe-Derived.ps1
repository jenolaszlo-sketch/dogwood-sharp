# PartialSymbolProbe-Derived.ps1
#
# Derived from the preserved independent R1 reproducer:
#   C:\Users\Laszlos\source\repos\Solo\dogwood-sharp-pub-qual-01-r1\probes\PartialSymbolProbe.ps1
#
# The preserved original probe is NOT modified. This derived copy differs from it
# by exactly one behavioural edit, plus a defaulted output path:
#
#   1. RESULT-SERIALIZATION ONLY. The original collects the transport log with
#      `@(Get-Content $transportLog | Where-Object { $_.Trim().Length -gt 0 })`.
#      In Windows PowerShell 5.1 those objects are ETS-augmented strings that
#      carry PSPath / PSParentPath / PSChildName / PSDrive / PSProvider note
#      properties. PSProvider holds the live provider instance, which holds the
#      session state, which holds the pipeline, so `ConvertTo-Json` on that
#      object graph does not terminate on this host. The derived copy adds
#      `| ForEach-Object { [string]$_ }`, which projects the plain string
#      before serialization. Nothing about the observation of the publication
#      operation, the journal, the mock registry or the transport is changed.
#   2. The default `-OutputPath` is redirected away from the preserved R1
#      package so that the preserved package is never written to.
#
# The edit is a harness/serialization change only. It cannot change the
# classified symbol state, the transport invocation count, the journal
# sequence, or the exit code, because those values are captured before the
# serialization step and are unaffected by it.
#
# Observed consequence of the original defect: on the rejected baseline the
# transport log contains one invocation, so the ETS-augmented array is
# non-empty and the original probe hangs at its final JSON write. On the
# successor the transport log is empty, so the original probe completes
# unmodified. Both runs are recorded.

[CmdletBinding()]
param(
    [string] $RepositoryRoot = 'D:\projects\dogwood-sharp',
    [string] $OutputPath = 'D:\dogwood-sharp-qual-r1-work\remed-01\derived-partial-symbol-probe.json',
    [string] $WorkRoot = 'D:\dogwood-sharp-qual-r1-work\derived-partial-symbol'
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem

if (Test-Path $WorkRoot) { Remove-Item $WorkRoot -Recurse -Force }
New-Item -ItemType Directory -Force -Path $WorkRoot, (Join-Path $WorkRoot 'feed'), (Join-Path $WorkRoot 'symbols'), (Join-Path $WorkRoot 'symbol-stage') | Out-Null

$review = Join-Path $RepositoryRoot 'docs/reviews/dogwood-sharp-pub-prep-01'
$inventoryPath = Join-Path $review 'publication-inventory.json'
$artifacts = Join-Path $review 'artifacts'
$inventory = Get-Content -Raw -LiteralPath $inventoryPath | ConvertFrom-Json
$inventoryHash = (Get-FileHash -LiteralPath $inventoryPath -Algorithm SHA256).Hash.ToLowerInvariant()
$authorizationId = 'DOGWOOD-SHARP-PUB-QUAL-01-R1-PROBE-AUTH'

function Write-JsonFile([string] $Path, $Object) {
    $dir = Split-Path $Path -Parent
    if ($dir) { New-Item -ItemType Directory -Force -Path $dir | Out-Null }
    [System.IO.File]::WriteAllText($Path, (($Object | ConvertTo-Json -Depth 12) + "`n"), (New-Object System.Text.UTF8Encoding($false)))
}

function Get-FreePort {
    $listener = New-Object System.Net.Sockets.TcpListener([System.Net.IPAddress]::Loopback, 0)
    $listener.Start()
    $port = ([System.Net.IPEndPoint] $listener.LocalEndpoint).Port
    $listener.Stop()
    return $port
}

$authPath = Join-Path $WorkRoot 'authorization.json'
Write-JsonFile $authPath ([ordered]@{
    authorizationId = $authorizationId
    scope = 'publication'
    dryRunAuthorized = $false
    publicationAuthorized = $true
    inventoryId = [string] $inventory.inventoryId
    inventorySha256 = $inventoryHash
    releaseCandidate = [string] $inventory.releaseCandidate.commit
    sourceRunId = [int64] $inventory.source.runId
    environment = [string] $inventory.environment
    destination = [string] $inventory.destination
    packages = @($inventory.packages | ForEach-Object { [ordered]@{ file = [string] $_.file; sha256 = [string] $_.sha256 } })
    note = 'Independent qualification fixture only; not a publication authorization.'
})
$planPath = Join-Path $WorkRoot 'plan.json'
Write-JsonFile $planPath ([ordered]@{
    schemaVersion = 1
    status = 'verified'
    dryRun = $false
    credentialsRequested = $false
    uploadPerformed = $false
    inventorySha256 = $inventoryHash
    authorizationId = $authorizationId
    releaseCandidate = [string] $inventory.releaseCandidate.commit
})

. (Join-Path $RepositoryRoot 'scripts/publication/PublicationArchive.ps1')
. (Join-Path $RepositoryRoot 'scripts/publication/PublicationState.ps1')
$store = New-PublicationJournalStore -Path (Join-Path $WorkRoot 'journal.jsonl')
$binding = [pscustomobject]@{
    inventoryId = [string] $inventory.inventoryId
    inventorySha256 = $inventoryHash
    authorizationId = $authorizationId
    releaseCandidate = [string] $inventory.releaseCandidate.commit
}
Add-PublicationJournalRecord -Store $store -Binding $binding -Event 'journal-initialized' -State 'binding-verified' -Detail @{ test = $true } | Out-Null

function Add-Record([int] $Order, [string] $Event, [string] $State) {
    $operation = @($inventory.packages | Where-Object { [int] $_.order -eq $Order })[0]
    Add-PublicationJournalRecord -Store $store -Binding $binding -Event $Event -State $State `
        -OperationOrder ([string] $operation.order) -OperationKind ([string] $operation.kind) `
        -OperationId ([string] $operation.id) -OperationVersion ([string] $operation.version) `
        -OperationFile ([string] $operation.file) -OperationSha256 ([string] $operation.sha256) `
        -OperationSize ([string] $operation.size) -AttemptId 'probe-seed' -Detail @{ seed = $true } | Out-Null
}
Add-Record 1 'attempt-initiated' 'publication-attempt-initiated'
Add-Record 1 'upload-accepted' 'accepted-by-publication-endpoint-but-not-yet-visible'
Add-Record 1 'published-verified' 'published-and-verified-matching'

# Stage the core package so operation 1 is publicly matching.
Copy-Item -LiteralPath (Join-Path $artifacts 'DogwoodSharp.0.1.0-preview.1.nupkg') -Destination (Join-Path $WorkRoot 'feed/DogwoodSharp.0.1.0-preview.1.nupkg') -Force

# Stage only the net10.0 PDB. The net8.0 PDB is deliberately missing.
$stablePackage = @($inventory.packages | Where-Object { [int] $_.order -eq 1 })[0]
$stableSymbols = @($inventory.packages | Where-Object { [int] $_.order -eq 2 })[0]
$identities = @(Get-ExpectedSymbolIdentities (Join-Path $artifacts $stablePackage.file) (Join-Path $artifacts $stableSymbols.file))
$staged = @()
foreach ($identity in $identities) {
    $bytes = Get-ArchiveEntryBytes (Join-Path $artifacts $stableSymbols.file) "lib/$($identity.tfm)/$($identity.pdbName)"
    $target = Join-Path $WorkRoot "symbols/$($identity.pdbName)/$($identity.symbolKey)/$($identity.pdbName)"
    $dir = Split-Path $target -Parent
    New-Item -ItemType Directory -Force -Path $dir | Out-Null
    if ($identity.tfm -eq 'net10.0') {
        [System.IO.File]::WriteAllBytes($target, $bytes)
        $staged += [string] $identity.tfm
    }
}
if ($staged.Count -ne 1) { throw 'Probe setup did not stage exactly one PDB.' }

$port = Get-FreePort
$configPath = Join-Path $WorkRoot 'mock-config.json'
$mockLog = Join-Path $WorkRoot 'mock-requests.jsonl'
$ready = Join-Path $WorkRoot 'mock-ready.txt'
Write-JsonFile $configPath ([ordered]@{
    package = [ordered]@{ mode = 'file'; directory = (Join-Path $WorkRoot 'feed'); file = $null; sourceFile = $null; delayCount = 2 }
    symbols = [ordered]@{ mode = 'file'; directory = (Join-Path $WorkRoot 'symbols'); requireChecksum = $true; conflictFile = ''; delayCount = 2 }
})
$server = Start-Process -FilePath (Join-Path $PSHOME 'powershell.exe') -ArgumentList @(
    '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', (Join-Path $RepositoryRoot 'scripts/publication/tests/Mock-PublicationRegistry.ps1'),
    '-Port', ([string] $port), '-ConfigPath', $configPath, '-LogPath', $mockLog, '-ReadyPath', $ready
) -NoNewWindow -PassThru -RedirectStandardOutput (Join-Path $WorkRoot 'mock.stdout.txt') -RedirectStandardError (Join-Path $WorkRoot 'mock.stderr.txt')
$deadline = [DateTime]::UtcNow.AddSeconds(15)
while ([DateTime]::UtcNow -lt $deadline -and !(Test-Path $ready)) { Start-Sleep -Milliseconds 100 }
if (!(Test-Path $ready)) { throw 'Mock registry did not start.' }
$env:TEMP = Join-Path $WorkRoot 'temp'
$env:TMP = $env:TEMP
New-Item -ItemType Directory -Force -Path $env:TEMP | Out-Null

$transportLog = Join-Path $WorkRoot 'transport.log'
$stub = Join-Path $WorkRoot 'dotnet-stub.cmd'
@'
@echo off
setlocal
echo %*>>"%DOGWOOD_TRANSPORT_LOG%"
exit /b 0
'@ | Set-Content -LiteralPath $stub -Encoding ascii

$operationScript = Join-Path $RepositoryRoot 'scripts/publication/Invoke-PublicationOperation.ps1'
$stdout = Join-Path $WorkRoot 'operation.stdout.txt'
$stderr = Join-Path $WorkRoot 'operation.stderr.txt'
$args = @(
    '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', $operationScript,
    '-Order', '2',
    '-InventoryPath', $inventoryPath,
    '-ArtifactDirectory', $artifacts,
    '-AuthorizationPath', $authPath,
    '-PlanPath', $planPath,
    '-ReleaseCandidate', [string] $inventory.releaseCandidate.commit,
    '-SourceRunId', [string] $inventory.source.runId,
    '-SourceRunAttempt', [string] $inventory.source.runAttempt,
    '-Environment', [string] $inventory.environment,
    '-Destination', [string] $inventory.destination,
    '-OwnerAuthorizationId', $authorizationId,
    '-JournalPath', (Join-Path $WorkRoot 'journal.jsonl'),
    '-FlatContainerBaseUrl', "http://127.0.0.1:$port/flatcontainer",
    '-SymbolServerBaseUrl', "http://127.0.0.1:$port/symbols",
    '-SignatureVerification', 'None',
    '-PollAttempts', '2',
    '-PollDelaySeconds', '0',
    '-DotnetPath', $stub,
    '-ReportDirectory', (Join-Path $WorkRoot 'reconcile'),
    '-SkipPlanChecks'
)
$env:DOGWOOD_TRANSPORT_LOG = $transportLog
$process = Start-Process -FilePath (Join-Path $PSHOME 'powershell.exe') -ArgumentList $args -NoNewWindow -Wait -PassThru -RedirectStandardOutput $stdout -RedirectStandardError $stderr
try { Stop-Process -Id $server.Id -Force -ErrorAction SilentlyContinue } catch { }
$stdoutText = if (Test-Path $stdout) { [string] (Get-Content -Raw $stdout) } else { '' }
$stderrText = if (Test-Path $stderr) { [string] (Get-Content -Raw $stderr) } else { '' }
if ($null -eq $stdoutText) { $stdoutText = '' }
if ($null -eq $stderrText) { $stderrText = '' }
$transport = @()
if (Test-Path $transportLog) { $transport = @(Get-Content $transportLog | Where-Object { $_.Trim().Length -gt 0 } | ForEach-Object { [string]$_ }) }
$journal = Read-PublicationJournal $store
$opState = Get-PublicationOperationJournalState $journal $stableSymbols.file
$result = [ordered]@{
    probe = 'partial-symbol-availability-no-prior-attempt'
    processExitCode = $process.ExitCode
    stdout = $stdoutText.Trim()
    stderr = $stderrText.Trim()
    transportInvocationCount = $transport.Count
    transportCommands = $transport
    journalValid = $journal.valid
    journalLastEvent = if ($journal.records.Count -gt 0) { [string] $journal.records[$journal.records.Count - 1].record.event } else { $null }
    operationState = $opState.state
    operationEvent = $opState.event
    expectedSafeBehaviour = 'hold or manual reconciliation; no transport invocation'
    observedSafeBehaviour = ($transport.Count -eq 0 -and $opState.state -in @('symbol-indexing-pending', 'symbol-state-requires-manual-reconciliation', 'symbol-upload-outcome-unknown', 'symbols-inconsistent-or-conflicting'))
}
Write-JsonFile $OutputPath $result
$result | ConvertTo-Json -Depth 6
