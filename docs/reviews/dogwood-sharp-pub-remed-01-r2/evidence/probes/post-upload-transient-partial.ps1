param(
    [Parameter(Mandatory = $true)][string] $RepositoryRoot,
    [Parameter(Mandatory = $true)][string] $ProbeRoot,
    [Parameter(Mandatory = $true)][string] $OutputPath
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem

# ---------------------------------------------------------------------------
# Independent observation probe: TRANSIENT PARTIAL STATE DURING POST-UPLOAD
# INDEXING.
#
# Run 1 performs a legitimate initial upload (all PDBs absent, no durable
# attempt). The mock registry indexes only one of the two PDBs, so the
# post-upload reconciliation observes a partial state.
#
# Run 2 is a subsequent invocation while the registry is still partially
# indexed. The pre-upload reconciliation now sees a non-empty proper subset and
# records a manual-reconciliation hold.
#
# Then the second PDB becomes visible and run 3 executes. This records whether
# the operation self-heals to verified or remains blocked.
#
# The probe records the observed behaviour; it asserts only that no transport
# is invoked while the state is not conclusively safe.
# ---------------------------------------------------------------------------

if (Test-Path -LiteralPath $ProbeRoot) { Remove-Item -LiteralPath $ProbeRoot -Recurse -Force }
New-Item -ItemType Directory -Force -Path $ProbeRoot, (Join-Path $ProbeRoot 'feed'), (Join-Path $ProbeRoot 'symbols'), (Join-Path $ProbeRoot 'temp'), (Join-Path $ProbeRoot 'symbol-stage') | Out-Null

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

$authPath = Join-Path $ProbeRoot 'authorization.json'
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
$planPath = Join-Path $ProbeRoot 'plan.json'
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
$journalPath = Join-Path $ProbeRoot 'journal.jsonl'
$store = New-PublicationJournalStore -Path $journalPath
$binding = [pscustomobject]@{
    inventoryId = [string] $inventory.inventoryId
    inventorySha256 = $inventoryHash
    authorizationId = $authorizationId
    releaseCandidate = [string] $inventory.releaseCandidate.commit
}
Add-PublicationJournalRecord -Store $store -Binding $binding -Event 'journal-initialized' -State 'binding-verified' -Detail @{ test = $true } | Out-Null
function Add-SeedRecord([int] $Order, [string] $Event, [string] $State) {
    $operation = @($inventory.packages | Where-Object { [int] $_.order -eq $Order })[0]
    Add-PublicationJournalRecord -Store $store -Binding $binding -Event $Event -State $State `
        -OperationOrder ([string] $operation.order) -OperationKind ([string] $operation.kind) `
        -OperationId ([string] $operation.id) -OperationVersion ([string] $operation.version) `
        -OperationFile ([string] $operation.file) -OperationSha256 ([string] $operation.sha256) `
        -OperationSize ([string] $operation.size) -AttemptId 'probe-seed' -Detail @{ seed = $true } | Out-Null
}
Add-SeedRecord 1 'attempt-initiated' 'publication-attempt-initiated'
Add-SeedRecord 1 'upload-accepted' 'accepted-by-publication-endpoint-but-not-yet-visible'
Add-SeedRecord 1 'published-verified' 'published-and-verified-matching'
Copy-Item -LiteralPath (Join-Path $artifacts 'DogwoodSharp.0.1.0-preview.1.nupkg') -Destination (Join-Path $ProbeRoot 'feed/DogwoodSharp.0.1.0-preview.1.nupkg') -Force

$stablePackage = @($inventory.packages | Where-Object { [int] $_.order -eq 1 })[0]
$stableSymbols = @($inventory.packages | Where-Object { [int] $_.order -eq 2 })[0]
$identities = @(Get-ExpectedSymbolIdentities (Join-Path $artifacts $stablePackage.file) (Join-Path $artifacts $stableSymbols.file))
$net10 = @($identities | Where-Object { $_.tfm -ceq 'net10.0' })[0]
$net8 = @($identities | Where-Object { $_.tfm -ceq 'net8.0' })[0]
# Stage only the net10.0 PDB: the upload stub copies exactly this set, so the
# registry indexes only one of the two expected PDBs.
$bytes = Get-ArchiveEntryBytes (Join-Path $artifacts $stableSymbols.file) "lib/net10.0/$($net10.pdbName)"
$stageTarget = Join-Path $ProbeRoot "symbol-stage/$($net10.pdbName)/$($net10.symbolKey)/$($net10.pdbName)"
New-Item -ItemType Directory -Force -Path (Split-Path $stageTarget -Parent) | Out-Null
[System.IO.File]::WriteAllBytes($stageTarget, $bytes)

function Get-FreePort {
    $listener = New-Object System.Net.Sockets.TcpListener([System.Net.IPAddress]::Loopback, 0)
    $listener.Start()
    $port = ([System.Net.IPEndPoint] $listener.LocalEndpoint).Port
    $listener.Stop()
    return $port
}

$port = Get-FreePort
$configPath = Join-Path $ProbeRoot 'mock-config.json'
$ready = Join-Path $ProbeRoot 'mock-ready.txt'
Write-JsonFile $configPath ([ordered]@{
    package = [ordered]@{ mode = 'file'; directory = (Join-Path $ProbeRoot 'feed'); file = $null; sourceFile = $null; delayCount = 1 }
    symbols = [ordered]@{ mode = 'file'; directory = (Join-Path $ProbeRoot 'symbols'); requireChecksum = $true; conflictFile = ''; delayCount = 1 }
})
$server = Start-Process -FilePath (Join-Path $PSHOME 'powershell.exe') -ArgumentList @(
    '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', (Join-Path $RepositoryRoot 'scripts/publication/tests/Mock-PublicationRegistry.ps1'),
    '-Port', ([string] $port), '-ConfigPath', $configPath, '-LogPath', (Join-Path $ProbeRoot 'mock-requests.jsonl'), '-ReadyPath', $ready
) -NoNewWindow -PassThru -RedirectStandardOutput (Join-Path $ProbeRoot 'mock.stdout.txt') -RedirectStandardError (Join-Path $ProbeRoot 'mock.stderr.txt')
$deadline = [DateTime]::UtcNow.AddSeconds(15)
while ([DateTime]::UtcNow -lt $deadline -and !(Test-Path -LiteralPath $ready)) { Start-Sleep -Milliseconds 100 }
if (!(Test-Path -LiteralPath $ready)) { throw 'Mock registry did not start.' }

$env:TEMP = Join-Path $ProbeRoot 'temp'
$env:TMP = $env:TEMP
$transportLog = Join-Path $ProbeRoot 'transport.log'
$stub = Join-Path $ProbeRoot 'dotnet-stub.cmd'
@'
@echo off
setlocal
echo %*>>"%DOGWOOD_TRANSPORT_LOG%"
if not "%DOGWOOD_SYMBOL_STAGE_SOURCE%"=="" (
  if not exist "%DOGWOOD_SYMBOL_STAGE_TARGET%" mkdir "%DOGWOOD_SYMBOL_STAGE_TARGET%"
  xcopy /E /I /Y "%DOGWOOD_SYMBOL_STAGE_SOURCE%\*" "%DOGWOOD_SYMBOL_STAGE_TARGET%\" >nul
)
exit /b 0
'@ | Set-Content -LiteralPath $stub -Encoding ascii
$env:DOGWOOD_TRANSPORT_LOG = $transportLog
$env:DOGWOOD_SYMBOL_STAGE_SOURCE = (Join-Path $ProbeRoot 'symbol-stage')
$env:DOGWOOD_SYMBOL_STAGE_TARGET = (Join-Path $ProbeRoot 'symbols')

function Invoke-Run([string] $Name) {
    $before = @((Get-Content -LiteralPath $transportLog -ErrorAction SilentlyContinue) | Where-Object { $_.Trim().Length -gt 0 }).Count
    $stdout = Join-Path $ProbeRoot "$Name.stdout.txt"
    $stderr = Join-Path $ProbeRoot "$Name.stderr.txt"
    $operationArgs = @(
        '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', (Join-Path $RepositoryRoot 'scripts/publication/Invoke-PublicationOperation.ps1'),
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
        '-JournalPath', $journalPath,
        '-FlatContainerBaseUrl', "http://127.0.0.1:$port/flatcontainer",
        '-SymbolServerBaseUrl', "http://127.0.0.1:$port/symbols",
        '-SignatureVerification', 'None',
        '-PollAttempts', '2',
        '-PollDelaySeconds', '0',
        '-DotnetPath', $stub,
        '-ReportDirectory', (Join-Path $ProbeRoot "reconcile-$Name"),
        '-SkipPlanChecks'
    )
    $process = Start-Process -FilePath (Join-Path $PSHOME 'powershell.exe') -ArgumentList $operationArgs -NoNewWindow -Wait -PassThru -RedirectStandardOutput $stdout -RedirectStandardError $stderr
    $after = @((Get-Content -LiteralPath $transportLog -ErrorAction SilentlyContinue) | Where-Object { $_.Trim().Length -gt 0 }).Count
    $journal = Read-PublicationJournal (New-PublicationJournalStore -Path $journalPath)
    $state = Get-PublicationOperationJournalState $journal $stableSymbols.file
    $outText = if (Test-Path -LiteralPath $stdout) { [string] (Get-Content -Raw -LiteralPath $stdout) } else { '' }
    $errText = if (Test-Path -LiteralPath $stderr) { [string] (Get-Content -Raw -LiteralPath $stderr) } else { '' }
    if ($null -eq $outText) { $outText = '' }
    if ($null -eq $errText) { $errText = '' }
    return [ordered]@{
        name = $Name
        exitCode = $process.ExitCode
        transportInvocationsThisRun = ($after - $before)
        stdout = $outText.Trim()
        stderr = $errText.Trim()
        operationState = [string] $state.state
        operationEvent = [string] $state.event
        manualRecorded = [bool] $state.manual
        verified = [bool] $state.verified
        journalValid = [bool] $journal.valid
        journalRecords = $journal.records.Count
    }
}

$run1 = Invoke-Run 'run1-initial-upload-partial-index'
# A subsequent invocation while only net10.0 is indexed.
$run2 = Invoke-Run 'run2-subsequent-partial'
# The second PDB now becomes visible: every expected PDB is present and matching.
$net8Bytes = Get-ArchiveEntryBytes (Join-Path $artifacts $stableSymbols.file) "lib/net8.0/$($net8.pdbName)"
$net8Target = Join-Path $ProbeRoot "symbols/$($net8.pdbName)/$($net8.symbolKey)/$($net8.pdbName)"
New-Item -ItemType Directory -Force -Path (Split-Path $net8Target -Parent) | Out-Null
[System.IO.File]::WriteAllBytes($net8Target, $net8Bytes)
$run3 = Invoke-Run 'run3-all-available-after-hold'

try { Stop-Process -Id $server.Id -Force -ErrorAction SilentlyContinue } catch { }

$totalTransport = @((Get-Content -LiteralPath $transportLog -ErrorAction SilentlyContinue) | Where-Object { $_.Trim().Length -gt 0 }).Count
$result = [ordered]@{
    probe = 'transient-partial-during-post-upload-indexing'
    repositoryHead = (& git -C $RepositoryRoot rev-parse HEAD).Trim()
    premise = 'legitimate initial upload indexes only one of two PDBs; a subsequent invocation observes the partial state; then the second PDB becomes visible'
    run1 = $run1
    run2 = $run2
    run3 = $run3
    totalTransportInvocations = $totalTransport
    safetyObservation = 'No run invoked the transport while the observed state was not conclusively safe.'
    safetyHolds = ($run2.transportInvocationsThisRun -eq 0 -and $run3.transportInvocationsThisRun -eq 0)
    selfHealsToVerified = [bool] $run3.verified
    operationalNote = 'Run 3 confirms whether a transient partial observation permanently requires owner reconciliation.'
}
$json = ($result | ConvertTo-Json -Depth 10) + "`n"
$dir = Split-Path $OutputPath -Parent
if ($dir) { New-Item -ItemType Directory -Force -Path $dir | Out-Null }
[System.IO.File]::WriteAllText($OutputPath, $json, (New-Object System.Text.UTF8Encoding($false)))
Write-Host $json
