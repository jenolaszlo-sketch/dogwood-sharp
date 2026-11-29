param(
    [Parameter(Mandatory = $true)][string] $RepositoryRoot,
    [Parameter(Mandatory = $true)][string] $SourceWorkRoot,
    [Parameter(Mandatory = $true)][string] $ProbeRoot,
    [Parameter(Mandatory = $true)][string] $OutputPath
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem

# ---------------------------------------------------------------------------
# Independent observation probe: escalation to FULL availability after a
# recorded partial-availability hold.
#
# The journal already carries `manual-reconciliation-required` for the symbol
# operation. Every expected PDB is now present and matching. This records the
# precise behaviour: the existing manual gate refuses before reconciliation, so
# the operation does not silently convert the recorded hold into a verified
# state. The operation remains blocked until an owner acts.
# ---------------------------------------------------------------------------

if (Test-Path -LiteralPath $ProbeRoot) { Remove-Item -LiteralPath $ProbeRoot -Recurse -Force }
New-Item -ItemType Directory -Force -Path $ProbeRoot, (Join-Path $ProbeRoot 'feed'), (Join-Path $ProbeRoot 'symbols'), (Join-Path $ProbeRoot 'temp') | Out-Null

$review = Join-Path $RepositoryRoot 'docs/reviews/dogwood-sharp-pub-prep-01'
$inventoryPath = Join-Path $review 'publication-inventory.json'
$artifacts = Join-Path $review 'artifacts'
$inventory = Get-Content -Raw -LiteralPath $inventoryPath | ConvertFrom-Json
$authorizationId = 'DOGWOOD-SHARP-PUB-QUAL-01-R1-PROBE-AUTH'

Copy-Item -LiteralPath (Join-Path $SourceWorkRoot 'journal.jsonl') -Destination (Join-Path $ProbeRoot 'journal.jsonl') -Force
Copy-Item -LiteralPath (Join-Path $SourceWorkRoot 'authorization.json') -Destination (Join-Path $ProbeRoot 'authorization.json') -Force
Copy-Item -LiteralPath (Join-Path $SourceWorkRoot 'plan.json') -Destination (Join-Path $ProbeRoot 'plan.json') -Force
Copy-Item -LiteralPath (Join-Path $SourceWorkRoot 'feed/DogwoodSharp.0.1.0-preview.1.nupkg') -Destination (Join-Path $ProbeRoot 'feed/DogwoodSharp.0.1.0-preview.1.nupkg') -Force

. (Join-Path $RepositoryRoot 'scripts/publication/PublicationArchive.ps1')
. (Join-Path $RepositoryRoot 'scripts/publication/PublicationState.ps1')

$stablePackage = @($inventory.packages | Where-Object { [int] $_.order -eq 1 })[0]
$stableSymbols = @($inventory.packages | Where-Object { [int] $_.order -eq 2 })[0]
$identities = @(Get-ExpectedSymbolIdentities (Join-Path $artifacts $stablePackage.file) (Join-Path $artifacts $stableSymbols.file))
foreach ($identity in $identities) {
    $bytes = Get-ArchiveEntryBytes (Join-Path $artifacts $stableSymbols.file) "lib/$($identity.tfm)/$($identity.pdbName)"
    $target = Join-Path $ProbeRoot "symbols/$($identity.pdbName)/$($identity.symbolKey)/$($identity.pdbName)"
    New-Item -ItemType Directory -Force -Path (Split-Path $target -Parent) | Out-Null
    [System.IO.File]::WriteAllBytes($target, $bytes)
}

$journalPath = Join-Path $ProbeRoot 'journal.jsonl'
$before = Read-PublicationJournal (New-PublicationJournalStore -Path $journalPath)
$beforeState = Get-PublicationOperationJournalState $before $stableSymbols.file

function Get-FreePort {
    $listener = New-Object System.Net.Sockets.TcpListener([System.Net.IPAddress]::Loopback, 0)
    $listener.Start()
    $port = ([System.Net.IPEndPoint] $listener.LocalEndpoint).Port
    $listener.Stop()
    return $port
}
function Write-JsonFile([string] $Path, $Object) {
    $dir = Split-Path $Path -Parent
    if ($dir) { New-Item -ItemType Directory -Force -Path $dir | Out-Null }
    [System.IO.File]::WriteAllText($Path, (($Object | ConvertTo-Json -Depth 12) + "`n"), (New-Object System.Text.UTF8Encoding($false)))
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
exit /b 0
'@ | Set-Content -LiteralPath $stub -Encoding ascii

$stdout = Join-Path $ProbeRoot 'operation.stdout.txt'
$stderr = Join-Path $ProbeRoot 'operation.stderr.txt'
$operationArgs = @(
    '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', (Join-Path $RepositoryRoot 'scripts/publication/Invoke-PublicationOperation.ps1'),
    '-Order', '2',
    '-InventoryPath', $inventoryPath,
    '-ArtifactDirectory', $artifacts,
    '-AuthorizationPath', (Join-Path $ProbeRoot 'authorization.json'),
    '-PlanPath', (Join-Path $ProbeRoot 'plan.json'),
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
$process = Start-Process -FilePath (Join-Path $PSHOME 'powershell.exe') -ArgumentList $operationArgs -NoNewWindow -Wait -PassThru -RedirectStandardOutput $stdout -RedirectStandardError $stderr
try { Stop-Process -Id $server.Id -Force -ErrorAction SilentlyContinue } catch { }

$transport = @()
if (Test-Path -LiteralPath $transportLog) { $transport = @(Get-Content -LiteralPath $transportLog | Where-Object { $_.Trim().Length -gt 0 } | ForEach-Object { [string] $_ }) }
$after = Read-PublicationJournal (New-PublicationJournalStore -Path $journalPath)
$afterState = Get-PublicationOperationJournalState $after $stableSymbols.file
$stdoutText = if (Test-Path -LiteralPath $stdout) { [string] (Get-Content -Raw -LiteralPath $stdout) } else { '' }
$stderrText = if (Test-Path -LiteralPath $stderr) { [string] (Get-Content -Raw -LiteralPath $stderr) } else { '' }
if ($null -eq $stdoutText) { $stdoutText = '' }
if ($null -eq $stderrText) { $stderrText = '' }

$result = [ordered]@{
    probe = 'escalation-to-full-availability-after-recorded-partial-hold'
    repositoryHead = (& git -C $RepositoryRoot rev-parse HEAD).Trim()
    premise = 'journal already records a partial-availability manual reconciliation; every expected PDB is now present and matching'
    beforeManual = [bool] $beforeState.manual
    processExitCode = $process.ExitCode
    stdout = $stdoutText.Trim()
    stderr = $stderrText.Trim()
    transportInvocationCount = $transport.Count
    journalValid = [bool] $after.valid
    journalRecordCount = $after.records.Count
    operationState = [string] $afterState.state
    operationEvent = [string] $afterState.event
    observedSafeBehaviour = ($transport.Count -eq 0 -and $process.ExitCode -ne 0 -and $after.valid)
    note = 'The recorded manual gate refuses before reconciliation. The operation remains blocked until an owner acts; it does not silently self-heal to verified.'
}
$json = ($result | ConvertTo-Json -Depth 10) + "`n"
$dir = Split-Path $OutputPath -Parent
if ($dir) { New-Item -ItemType Directory -Force -Path $dir | Out-Null }
[System.IO.File]::WriteAllText($OutputPath, $json, (New-Object System.Text.UTF8Encoding($false)))
Write-Host $json
