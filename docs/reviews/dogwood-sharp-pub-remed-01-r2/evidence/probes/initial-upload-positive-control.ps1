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
# Independent narrow probe: POSITIVE CONTROL.
#
# A fresh, consistent journal with no durable attempt for the symbol operation,
# and a symbol server that reports every expected PDB as absent. This is the
# one state that must still authorize an initial upload. It guards against the
# remediation over-blocking legitimate first publication.
#
# Expected: exactly one transport invocation of the symbol package.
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

function Add-Record([int] $Order, [string] $Event, [string] $State) {
    $operation = @($inventory.packages | Where-Object { [int] $_.order -eq $Order })[0]
    Add-PublicationJournalRecord -Store $store -Binding $binding -Event $Event -State $State `
        -OperationOrder ([string] $operation.order) -OperationKind ([string] $operation.kind) `
        -OperationId ([string] $operation.id) -OperationVersion ([string] $operation.version) `
        -OperationFile ([string] $operation.file) -OperationSha256 ([string] $operation.sha256) `
        -OperationSize ([string] $operation.size) -AttemptId 'probe-seed' -Detail @{ seed = $true } | Out-Null
}
# Operation 1 is fully published and verified; the symbol operation (2) has no record at all.
Add-Record 1 'attempt-initiated' 'publication-attempt-initiated'
Add-Record 1 'upload-accepted' 'accepted-by-publication-endpoint-but-not-yet-visible'
Add-Record 1 'published-verified' 'published-and-verified-matching'
Copy-Item -LiteralPath (Join-Path $artifacts 'DogwoodSharp.0.1.0-preview.1.nupkg') -Destination (Join-Path $ProbeRoot 'feed/DogwoodSharp.0.1.0-preview.1.nupkg') -Force

# Stage the expected PDBs into a stage root so the authorized upload can proceed,
# but leave the symbol server directory empty: every expected PDB is absent.
$stablePackage = @($inventory.packages | Where-Object { [int] $_.order -eq 1 })[0]
$stableSymbols = @($inventory.packages | Where-Object { [int] $_.order -eq 2 })[0]
$identities = @(Get-ExpectedSymbolIdentities (Join-Path $artifacts $stablePackage.file) (Join-Path $artifacts $stableSymbols.file))
foreach ($identity in $identities) {
    $bytes = Get-ArchiveEntryBytes (Join-Path $artifacts $stableSymbols.file) "lib/$($identity.tfm)/$($identity.pdbName)"
    $target = Join-Path $ProbeRoot "symbol-stage/$($identity.pdbName)/$($identity.symbolKey)/$($identity.pdbName)"
    New-Item -ItemType Directory -Force -Path (Split-Path $target -Parent) | Out-Null
    [System.IO.File]::WriteAllBytes($target, $bytes)
}

function Get-FreePort {
    $listener = New-Object System.Net.Sockets.TcpListener([System.Net.IPAddress]::Loopback, 0)
    $listener.Start()
    $port = ([System.Net.IPEndPoint] $listener.LocalEndpoint).Port
    $listener.Stop()
    return $port
}

$port = Get-FreePort
$configPath = Join-Path $ProbeRoot 'mock-config.json'
$mockLog = Join-Path $ProbeRoot 'mock-requests.jsonl'
$ready = Join-Path $ProbeRoot 'mock-ready.txt'
Write-JsonFile $configPath ([ordered]@{
    package = [ordered]@{ mode = 'file'; directory = (Join-Path $ProbeRoot 'feed'); file = $null; sourceFile = $null; delayCount = 1 }
    symbols = [ordered]@{ mode = 'file'; directory = (Join-Path $ProbeRoot 'symbols'); requireChecksum = $true; conflictFile = ''; delayCount = 1 }
})
$server = Start-Process -FilePath (Join-Path $PSHOME 'powershell.exe') -ArgumentList @(
    '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', (Join-Path $RepositoryRoot 'scripts/publication/tests/Mock-PublicationRegistry.ps1'),
    '-Port', ([string] $port), '-ConfigPath', $configPath, '-LogPath', $mockLog, '-ReadyPath', $ready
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

$stdout = Join-Path $ProbeRoot 'operation.stdout.txt'
$stderr = Join-Path $ProbeRoot 'operation.stderr.txt'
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
    '-ReportDirectory', (Join-Path $ProbeRoot 'reconcile'),
    '-SkipPlanChecks'
)
$env:DOGWOOD_TRANSPORT_LOG = $transportLog
$env:DOGWOOD_SYMBOL_STAGE_SOURCE = (Join-Path $ProbeRoot 'symbol-stage')
$env:DOGWOOD_SYMBOL_STAGE_TARGET = (Join-Path $ProbeRoot 'symbols')
$process = Start-Process -FilePath (Join-Path $PSHOME 'powershell.exe') -ArgumentList $operationArgs -NoNewWindow -Wait -PassThru -RedirectStandardOutput $stdout -RedirectStandardError $stderr
try { Stop-Process -Id $server.Id -Force -ErrorAction SilentlyContinue } catch { }

$transport = @()
if (Test-Path -LiteralPath $transportLog) { $transport = @(Get-Content -LiteralPath $transportLog | Where-Object { $_.Trim().Length -gt 0 } | ForEach-Object { [string] $_ }) }
$journal = Read-PublicationJournal (New-PublicationJournalStore -Path $journalPath)
$state = Get-PublicationOperationJournalState $journal $stableSymbols.file
$stdoutText = if (Test-Path -LiteralPath $stdout) { [string] (Get-Content -Raw -LiteralPath $stdout) } else { '' }
$stderrText = if (Test-Path -LiteralPath $stderr) { [string] (Get-Content -Raw -LiteralPath $stderr) } else { '' }
if ($null -eq $stdoutText) { $stdoutText = '' }
if ($null -eq $stderrText) { $stderrText = '' }

# The safety contract for a legitimate first publication is: exactly one
# transport invocation of the symbol package, a durable attempt record, and a
# journal that remains valid. The post-upload classification may legitimately
# be `symbol-indexing-pending` (accepted but not yet visible) or
# `symbols-available-and-verified`; both are previously qualified states.
$postUploadStates = @('symbol-indexing-pending', 'symbols-available-and-verified')
$passed = ($transport.Count -eq 1) -and
    ($transport[0] -match [regex]::Escape($stableSymbols.file)) -and
    ($journal.valid -eq $true) -and
    ($state.hasAttempt -eq $true) -and
    ($postUploadStates -contains [string] $state.state)

$result = [ordered]@{
    probe = 'all-absent-no-prior-attempt-initial-upload-authorized'
    repositoryHead = (& git -C $RepositoryRoot rev-parse HEAD).Trim()
    premise = 'fresh consistent journal, no durable attempt for the symbol operation, every expected PDB absent'
    processExitCode = $process.ExitCode
    stdout = $stdoutText.Trim()
    stderr = $stderrText.Trim()
    transportInvocationCount = $transport.Count
    transportCommands = $transport
    journalValid = [bool] $journal.valid
    operationState = [string] $state.state
    operationEvent = [string] $state.event
    attemptRecorded = [bool] $state.hasAttempt
    expectedSafeBehaviour = 'exactly one transport invocation of the symbol package'
    observedSafeBehaviour = $passed
}
$json = ($result | ConvertTo-Json -Depth 10) + "`n"
$dir = Split-Path $OutputPath -Parent
if ($dir) { New-Item -ItemType Directory -Force -Path $dir | Out-Null }
[System.IO.File]::WriteAllText($OutputPath, $json, (New-Object System.Text.UTF8Encoding($false)))
Write-Host $json
if (-not $passed) { exit 1 }
