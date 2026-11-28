[CmdletBinding()]
param(
    [string] $RepositoryRoot,
    [string] $OutputPath,
    [string] $LogPath,
    [string] $WorkRoot
)

$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $false
Set-StrictMode -Version Latest
Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem

if (!$RepositoryRoot) { $RepositoryRoot = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot '../../..')) }
$review = Join-Path $RepositoryRoot 'docs/reviews/dogwood-sharp-pub-prep-01'
$inventoryPath = Join-Path $review 'publication-inventory.json'
$artifacts = Join-Path $review 'artifacts'
if (!$OutputPath) { $OutputPath = Join-Path $RepositoryRoot 'docs/reviews/dogwood-sharp-pub-remed-01-r1/evidence/symbol-recovery-controls.json' }
if (!$LogPath) { $LogPath = Join-Path $RepositoryRoot 'docs/reviews/dogwood-sharp-pub-remed-01-r1/evidence/symbol-recovery-controls.log' }
if (!$WorkRoot) { $WorkRoot = Join-Path ([System.IO.Path]::GetTempPath()) ('dogwoodsharp-symbol-recovery-' + [Guid]::NewGuid().ToString('N')) }

$inventory = Get-Content -Raw -LiteralPath $inventoryPath | ConvertFrom-Json
$inventoryHash = (Get-FileHash -LiteralPath $inventoryPath -Algorithm SHA256).Hash.ToLowerInvariant()
$authorizationId = 'DOGWOOD-SHARP-PUB-REMED-01-R1-SYMBOL-CONTROL-AUTHORIZATION'
New-Item -ItemType Directory -Force -Path $WorkRoot | Out-Null

$script:log = New-Object System.Text.StringBuilder
function Add-Log([string] $Text) {
    [void] $script:log.AppendLine($Text)
    Write-Host $Text
}

function Write-JsonFile([string] $Path, $Object) {
    $dir = Split-Path $Path -Parent
    if ($dir) { New-Item -ItemType Directory -Force -Path $dir | Out-Null }
    [System.IO.File]::WriteAllText($Path, (($Object | ConvertTo-Json -Depth 15) + "`n"), (New-Object System.Text.UTF8Encoding($false)))
}

function Get-FreePort {
    $listener = New-Object System.Net.Sockets.TcpListener([System.Net.IPAddress]::Loopback, 0)
    $listener.Start()
    $port = ([System.Net.IPEndPoint] $listener.LocalEndpoint).Port
    $listener.Stop()
    return $port
}

function Start-MockRegistry($Name, $PackageMode, $PackageDirectory, $SymbolMode, $SymbolDirectory, [bool] $RequireChecksum = $false, $SymbolConflictFile = $null, $SymbolRules = $null) {
    $dir = Join-Path $WorkRoot $Name
    New-Item -ItemType Directory -Force -Path $dir | Out-Null
    $port = Get-FreePort
    $configPath = Join-Path $dir 'mock-config.json'
    $logPath = Join-Path $dir 'mock-requests.jsonl'
    $readyPath = Join-Path $dir 'mock-ready.txt'
    $symbolConfig = [ordered]@{
        mode = $SymbolMode
        directory = $SymbolDirectory
        requireChecksum = $RequireChecksum
        conflictFile = $SymbolConflictFile
        delayCount = 2
    }
    if ($null -ne $SymbolRules) { $symbolConfig['rules'] = $SymbolRules }
    $config = [ordered]@{
        package = [ordered]@{ mode = $PackageMode; directory = $PackageDirectory; file = $null; sourceFile = $null; delayCount = 2 }
        symbols = $symbolConfig
    }
    Write-JsonFile $configPath $config
    $arguments = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', (Join-Path $PSScriptRoot 'Mock-PublicationRegistry.ps1'), '-Port', ([string] $port), '-ConfigPath', $configPath, '-LogPath', $logPath, '-ReadyPath', $readyPath)
    $process = Start-Process -FilePath (Join-Path $PSHOME 'powershell.exe') -ArgumentList $arguments -NoNewWindow -PassThru
    $deadline = [DateTime]::UtcNow.AddSeconds(15)
    while ([DateTime]::UtcNow -lt $deadline -and !(Test-Path -LiteralPath $readyPath)) {
        if ($process.HasExited) { throw "Mock registry process exited before becoming ready: $Name" }
        Start-Sleep -Milliseconds 100
    }
    if (!(Test-Path -LiteralPath $readyPath)) { throw "Mock registry did not become ready: $Name" }
    return [pscustomobject]@{
        name = $Name
        process = $process
        port = $port
        baseUrl = "http://127.0.0.1:$port"
        configPath = $configPath
        logPath = $logPath
        directory = $dir
    }
}

function Stop-MockRegistry($Mock) {
    if ($null -eq $Mock) { return }
    try { Stop-Process -Id $Mock.process.Id -Force -ErrorAction SilentlyContinue } catch { }
    try { $Mock.process.WaitForExit(5000) | Out-Null } catch { }
}

function Get-JournalBinding([string] $InventoryIdOverride = $null, [string] $InventorySha256Override = $null) {
    return [pscustomobject]@{
        inventoryId = $(if ($InventoryIdOverride) { $InventoryIdOverride } else { [string] $inventory.inventoryId })
        inventorySha256 = $(if ($InventorySha256Override) { $InventorySha256Override } else { $inventoryHash })
        authorizationId = $authorizationId
        releaseCandidate = [string] $inventory.releaseCandidate.commit
    }
}

function Initialize-TestJournal([string] $JournalPath, [string] $InventoryIdOverride = $null, [string] $InventorySha256Override = $null) {
    . (Join-Path $RepositoryRoot 'scripts/publication/PublicationState.ps1')
    if (Test-Path -LiteralPath $JournalPath) { Remove-Item -LiteralPath $JournalPath -Force }
    $store = New-PublicationJournalStore -Path $JournalPath
    $binding = Get-JournalBinding -InventoryIdOverride $InventoryIdOverride -InventorySha256Override $InventorySha256Override
    Add-PublicationJournalRecord -Store $store -Binding $binding -Event 'journal-initialized' -State 'binding-verified' -Detail @{ test = $true } | Out-Null
}

function Add-TestJournalRecord([string] $JournalPath, [string] $Order, [string] $Event, [string] $State, [string] $AttemptId, $Detail, [string] $InventoryIdOverride = $null, [string] $InventorySha256Override = $null) {
    . (Join-Path $RepositoryRoot 'scripts/publication/PublicationState.ps1')
    $operation = @($inventory.packages | Where-Object { [int] $_.order -eq [int] $Order })[0]
    $store = New-PublicationJournalStore -Path $JournalPath
    $binding = Get-JournalBinding -InventoryIdOverride $InventoryIdOverride -InventorySha256Override $InventorySha256Override
    Add-PublicationJournalRecord -Store $store -Binding $binding -Event $Event -State $State `
        -OperationOrder ([string] $operation.order) -OperationKind ([string] $operation.kind) `
        -OperationId ([string] $operation.id) -OperationVersion ([string] $operation.version) `
        -OperationFile ([string] $operation.file) -OperationSha256 ([string] $operation.sha256) -OperationSize ([string] $operation.size) `
        -AttemptId $AttemptId -Detail $Detail | Out-Null
}

function Seed-VerifiedOperation([string] $JournalPath, [int] $Order, [string] $InventoryIdOverride = $null, [string] $InventorySha256Override = $null) {
    Add-TestJournalRecord $JournalPath ([string] $Order) 'attempt-initiated' 'publication-attempt-initiated' 'seed' ([ordered]@{ seed = $true }) $InventoryIdOverride $InventorySha256Override
    Add-TestJournalRecord $JournalPath ([string] $Order) 'upload-accepted' 'accepted-by-publication-endpoint-but-not-yet-visible' 'seed' ([ordered]@{ seed = $true }) $InventoryIdOverride $InventorySha256Override
    $operation = @($inventory.packages | Where-Object { [int] $_.order -eq $Order })[0]
    $event = if ($operation.kind -eq 'package') { 'published-verified' } else { 'symbols-verified' }
    $state = if ($operation.kind -eq 'package') { 'published-and-verified-matching' } else { 'symbols-available-and-verified' }
    Add-TestJournalRecord $JournalPath ([string] $Order) $event $state 'seed' ([ordered]@{ seed = $true }) $InventoryIdOverride $InventorySha256Override
}

function New-TestAuthorization([string] $Path) {
    $authorization = [ordered]@{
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
        authorizedBy = 'remediation-test-fixture'
        authorizedAt = '2026-11-28'
        note = 'Local controlled-recovery test fixture. It is not an owner publication authorization and cannot authorize a real upload.'
    }
    Write-JsonFile $Path $authorization
}

function New-TestPlan([string] $Path) {
    $plan = [ordered]@{
        schemaVersion = 1
        status = 'verified'
        dryRun = $false
        credentialsRequested = $false
        uploadPerformed = $false
        inventorySha256 = $inventoryHash
        authorizationId = $authorizationId
        releaseCandidate = [string] $inventory.releaseCandidate.commit
    }
    Write-JsonFile $Path $plan
}

function Invoke-Operation([string] $Name, [int] $Order, [string] $JournalPath, $Mock, [hashtable] $Environment, [int] $PollAttempts = 2, [int] $PollDelaySeconds = 0, [string] $InventoryPathOverride = $null, [string] $ArtifactDirectoryOverride = $null, [string] $AuthorizationIdOverride = $null, [string] $AuthorizationPathOverride = $null) {
    $dir = Join-Path $WorkRoot $Name
    New-Item -ItemType Directory -Force -Path $dir | Out-Null
    $stdout = Join-Path $dir 'stdout.txt'
    $stderr = Join-Path $dir 'stderr.txt'
    $arguments = @(
        '-NoProfile', '-ExecutionPolicy', 'Bypass',
        '-File', (Join-Path $RepositoryRoot 'scripts/publication/Invoke-PublicationOperation.ps1'),
        '-Order', ([string] $Order),
        '-InventoryPath', $(if ($InventoryPathOverride) { $InventoryPathOverride } else { $inventoryPath }),
        '-ArtifactDirectory', $(if ($ArtifactDirectoryOverride) { $ArtifactDirectoryOverride } else { $artifacts }),
        '-AuthorizationPath', $(if ($AuthorizationPathOverride) { $AuthorizationPathOverride } else { (Join-Path $WorkRoot 'authorization.json') }),
        '-PlanPath', (Join-Path $WorkRoot 'plan.json'),
        '-ReleaseCandidate', [string] $inventory.releaseCandidate.commit,
        '-SourceRunId', [string] $inventory.source.runId,
        '-SourceRunAttempt', [string] $inventory.source.runAttempt,
        '-Environment', [string] $inventory.environment,
        '-Destination', [string] $inventory.destination,
        '-OwnerAuthorizationId', $(if ($AuthorizationIdOverride) { $AuthorizationIdOverride } else { $authorizationId }),
        '-JournalPath', $JournalPath,
        '-FlatContainerBaseUrl', "$($Mock.baseUrl)/flatcontainer",
        '-SymbolServerBaseUrl', "$($Mock.baseUrl)/symbols",
        '-SignatureVerification', 'None',
        '-PollAttempts', ([string] $PollAttempts),
        '-PollDelaySeconds', ([string] $PollDelaySeconds),
        '-DotnetPath', (Join-Path $WorkRoot 'dotnet-stub.cmd'),
        '-ReportDirectory', (Join-Path $dir 'reconcile'),
        '-SkipPlanChecks'
    )
    $saved = @{}
    foreach ($key in $Environment.Keys) {
        $saved[$key] = [Environment]::GetEnvironmentVariable($key, 'Process')
        [Environment]::SetEnvironmentVariable($key, [string] $Environment[$key], 'Process')
    }
    try {
        $process = Start-Process -FilePath (Join-Path $PSHOME 'powershell.exe') -ArgumentList $arguments -NoNewWindow -Wait -PassThru -RedirectStandardOutput $stdout -RedirectStandardError $stderr
    }
    finally {
        foreach ($key in $saved.Keys) {
            [Environment]::SetEnvironmentVariable($key, $saved[$key], 'Process')
        }
    }
    $stdoutText = if (Test-Path $stdout) { [string] (Get-Content -Raw $stdout) } else { '' }
    $stderrText = if (Test-Path $stderr) { [string] (Get-Content -Raw $stderr) } else { '' }
    if ($null -eq $stdoutText) { $stdoutText = '' }
    if ($null -eq $stderrText) { $stderrText = '' }
    return [pscustomobject]@{
        name = $Name
        order = $Order
        exitCode = $process.ExitCode
        stdout = $stdoutText.Trim()
        stderr = $stderrText.Trim()
    }
}

function Get-JournalSummary([string] $JournalPath) {
    . (Join-Path $RepositoryRoot 'scripts/publication/PublicationState.ps1')
    $store = New-PublicationJournalStore -Path $JournalPath
    $journal = Read-PublicationJournal $store
    $operations = @()
    foreach ($operation in @($inventory.packages)) {
        $state = Get-PublicationOperationJournalState $journal $operation.file
        $operations += [ordered]@{
            order = [int] $operation.order
            file = [string] $operation.file
            state = $state.state
            event = $state.event
            attemptPending = $state.attemptPending
            verified = $state.verified
            conflict = $state.conflict
            manual = $state.manual
            hasAttempt = $state.hasAttempt
            accepted = $state.accepted
        }
    }
    return [pscustomobject]@{
        valid = $journal.valid
        error = $journal.error
        records = $journal.records.Count
        lastEvent = if ($journal.records.Count -gt 0) { [string] $journal.records[$journal.records.Count - 1].record.event } else { $null }
        operations = $operations
    }
}

function Get-JournalOperationEvents([string] $JournalPath, [string] $OperationFile) {
    . (Join-Path $RepositoryRoot 'scripts/publication/PublicationState.ps1')
    $store = New-PublicationJournalStore -Path $JournalPath
    $journal = Read-PublicationJournal $store
    return @($journal.records | Where-Object { [string] $_.record.operationFile -ceq $OperationFile } | ForEach-Object { [string] $_.record.event })
}

function Get-TransportLines([string] $TransportLog) {
    $lines = New-Object System.Collections.ArrayList
    if (Test-Path -LiteralPath $TransportLog) {
        foreach ($line in Get-Content -LiteralPath $TransportLog) {
            if ($line.Trim().Length -gt 0) { [void] $lines.Add([string] $line) }
        }
    }
    return $lines
}

$script:controls = @()
function Add-Result([string] $Name, [bool] $Passed, [string] $Detail, $Extra) {
    $evidencePath = $null
    if ($null -ne $Extra) {
        $evidenceDirectory = Join-Path (Split-Path $OutputPath -Parent) 'symbol-recovery-evidence'
        New-Item -ItemType Directory -Force -Path $evidenceDirectory | Out-Null
        $safeName = $Name -replace '[^A-Za-z0-9._-]', '-'
        $evidencePath = Join-Path $evidenceDirectory "$safeName.json"
        Write-JsonFile $evidencePath $Extra
    }
    $script:controls += [ordered]@{
        name = $Name
        passed = $Passed
        detail = $Detail
        evidenceFile = $evidencePath
    }
    if ($Passed) { Add-Log "CONTROL PASS $Name" }
    else { Add-Log "CONTROL FAIL $Name :: $Detail" }
}

# ---------------------------------------------------------------------------
# Controlled transport stub. It records every invocation and may simulate a
# successful publication by staging the package and the symbol payloads.
# ---------------------------------------------------------------------------
New-TestAuthorization (Join-Path $WorkRoot 'authorization.json')
New-TestPlan (Join-Path $WorkRoot 'plan.json')
$transportStub = @'
@echo off
setlocal
echo %*>>"%DOGWOOD_TRANSPORT_LOG%"
if not "%DOGWOOD_TRANSPORT_MARKER%"=="" echo started>"%DOGWOOD_TRANSPORT_MARKER%"
if not "%DOGWOOD_TRANSPORT_STAGE%"=="" (
  if not exist "%DOGWOOD_TRANSPORT_STAGE%" mkdir "%DOGWOOD_TRANSPORT_STAGE%"
  copy /Y "%~3" "%DOGWOOD_TRANSPORT_STAGE%\" >nul
)
if not "%DOGWOOD_SYMBOL_STAGE_SOURCE%"=="" (
  if not exist "%DOGWOOD_SYMBOL_STAGE_TARGET%" mkdir "%DOGWOOD_SYMBOL_STAGE_TARGET%"
  xcopy /E /I /Y "%DOGWOOD_SYMBOL_STAGE_SOURCE%\*" "%DOGWOOD_SYMBOL_STAGE_TARGET%\" >nul
)
if not "%DOGWOOD_TRANSPORT_SLEEP%"=="" ping -n %DOGWOOD_TRANSPORT_SLEEP% 127.0.0.1 >nul
if not "%DOGWOOD_TRANSPORT_EXIT%"=="" exit /b %DOGWOOD_TRANSPORT_EXIT%
exit /b 0
'@
[System.IO.File]::WriteAllText((Join-Path $WorkRoot 'dotnet-stub.cmd'), $transportStub + "`r`n", (New-Object System.Text.UTF8Encoding($false)))

. (Join-Path $RepositoryRoot 'scripts/publication/PublicationArchive.ps1')

# Expected PDB identities and staged symbol payloads for every authorized symbol package.
$symbolFixtures = @()
foreach ($symbolPackage in @($inventory.packages | Where-Object { $_.kind -eq 'symbols' } | Sort-Object { [int] $_.order })) {
    $corePackage = @($inventory.packages | Where-Object { $_.kind -eq 'package' -and $_.id -ceq $symbolPackage.id })[0]
    $identities = @(Get-ExpectedSymbolIdentities (Join-Path $artifacts $corePackage.file) (Join-Path $artifacts $symbolPackage.file))
    $stageRoot = Join-Path $WorkRoot ("symbol-stage/" + $symbolPackage.id)
    foreach ($identity in $identities) {
        $bytes = Get-ArchiveEntryBytes (Join-Path $artifacts $symbolPackage.file) "lib/$($identity.tfm)/$($identity.pdbName)"
        $target = Join-Path $stageRoot "$($identity.pdbName)/$($identity.symbolKey)/$($identity.pdbName)"
        New-Item -ItemType Directory -Force -Path (Split-Path $target -Parent) | Out-Null
        [System.IO.File]::WriteAllBytes($target, $bytes)
    }
    $symbolFixtures += [ordered]@{
        id = [string] $symbolPackage.id
        order = [int] $symbolPackage.order
        symbolFile = [string] $symbolPackage.file
        coreFile = [string] $corePackage.file
        dependencyOrder = if ([int] $symbolPackage.order -eq 2) { 1 } else { 3 }
        identities = $identities
        stageRoot = $stageRoot
    }
}

function New-SymbolScenario([string] $Name, $Fixture, [string] $SymbolMode, [string[]] $StageTfms, [switch] $SeedAccepted, [switch] $SeedAttempt, $SymbolRules = $null, [switch] $TamperJournal) {    $scenarioDir = Join-Path $WorkRoot $Name
    New-Item -ItemType Directory -Force -Path $scenarioDir | Out-Null
    $feed = Join-Path $scenarioDir 'feed'
    $symbols = Join-Path $scenarioDir 'symbols'
    New-Item -ItemType Directory -Force -Path $feed, $symbols | Out-Null
    Copy-Item -LiteralPath (Join-Path $artifacts $Fixture.coreFile) -Destination (Join-Path $feed $Fixture.coreFile) -Force
    foreach ($identity in $Fixture.identities) {
        if (@($StageTfms) -notcontains [string] $identity.tfm) { continue }
        $source = Join-Path $Fixture.stageRoot "$($identity.pdbName)/$($identity.symbolKey)/$($identity.pdbName)"
        $target = Join-Path $symbols "$($identity.pdbName)/$($identity.symbolKey)/$($identity.pdbName)"
        New-Item -ItemType Directory -Force -Path (Split-Path $target -Parent) | Out-Null
        Copy-Item -LiteralPath $source -Destination $target -Force
    }
    $journal = Join-Path $scenarioDir 'journal.jsonl'
    Initialize-TestJournal $journal
    Seed-VerifiedOperation $journal $Fixture.dependencyOrder
    if ($SeedAccepted) { Add-TestJournalRecord $journal ([string] $Fixture.order) 'upload-accepted' 'accepted-by-publication-endpoint-but-not-yet-visible' 'seed' ([ordered]@{ seed = $true }) }
    if ($SeedAttempt) { Add-TestJournalRecord $journal ([string] $Fixture.order) 'attempt-initiated' 'publication-attempt-initiated' 'seed' ([ordered]@{ seed = $true }) }
    if ($TamperJournal) {
        $line = ([System.IO.File]::ReadAllText($journal)).TrimEnd("`n")
        $parts = $line.Split("`t")
        $decoded = [System.Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($parts[2]))
        $tampered = $decoded.Replace([string] $inventory.inventoryId, 'TAMPERED')
        $parts[2] = [Convert]::ToBase64String([System.Text.Encoding]::UTF8.GetBytes($tampered))
        [System.IO.File]::WriteAllText($journal, ($parts -join "`t") + "`n")
    }
    $mock = Start-MockRegistry -Name "$Name-mock" -PackageMode 'file' -PackageDirectory $feed -SymbolMode $SymbolMode -SymbolDirectory $symbols -RequireChecksum $true -SymbolRules $SymbolRules
    return [pscustomobject]@{ dir = $scenarioDir; journal = $journal; mock = $mock; transportLog = (Join-Path $scenarioDir 'transport.log') }
}

function Get-SymbolOperationState([string] $JournalPath, [string] $OperationFile) {
    $summary = Get-JournalSummary $JournalPath
    return @($summary.operations | Where-Object { $_.file -ceq $OperationFile })[0]
}

# ---------------------------------------------------------------------------
# Part A: the binding reconciliation matrix for every authorized symbol package.
# ---------------------------------------------------------------------------
foreach ($fixture in $symbolFixtures) {
    $tfms = @($fixture.identities | ForEach-Object { [string] $_.tfm })
    $net10 = @($tfms | Where-Object { $_ -ceq 'net10.0' })[0]
    $net8 = @($tfms | Where-Object { $_ -ceq 'net8.0' })[0]
    $prefix = ([string] $fixture.id)

    # A1: all expected PDBs absent, no durable attempt: initial upload is authorized.
    $scenario = $null
    try {
        $scenario = New-SymbolScenario -Name "$prefix-a1-all-absent" -Fixture $fixture -SymbolMode 'file' -StageTfms @()
        $result = Invoke-Operation -Name "$prefix-a1" -Order $fixture.order -JournalPath $scenario.journal -Mock $scenario.mock -Environment @{
            DOGWOOD_TRANSPORT_LOG = $scenario.transportLog
            DOGWOOD_SYMBOL_STAGE_SOURCE = $fixture.stageRoot
            DOGWOOD_SYMBOL_STAGE_TARGET = (Join-Path $scenario.dir 'symbols')
        }
        $transport = @(Get-TransportLines $scenario.transportLog)
        $state = Get-SymbolOperationState $scenario.journal $fixture.symbolFile
        Add-Result "$prefix-all-absent-no-prior-attempt-initial-upload-authorized" `
            ($result.exitCode -eq 0 -and $transport.Count -eq 1 -and $state.verified -and $transport[0] -match [regex]::Escape($fixture.symbolFile)) `
            "exit=$($result.exitCode) transport=$($transport.Count) state=$($state.state) verified=$($state.verified)" `
            ([ordered]@{ result = $result; journal = (Get-JournalSummary $scenario.journal); transport = $transport })
    }
    finally { if ($scenario) { Stop-MockRegistry $scenario.mock } }

    # A2: all expected PDBs absent, durable attempt exists: hold, no transport.
    $scenario = $null
    try {
        $scenario = New-SymbolScenario -Name "$prefix-a2-all-absent-prior-attempt" -Fixture $fixture -SymbolMode 'file' -StageTfms @() -SeedAttempt
        $result = Invoke-Operation -Name "$prefix-a2" -Order $fixture.order -JournalPath $scenario.journal -Mock $scenario.mock -Environment @{ DOGWOOD_TRANSPORT_LOG = $scenario.transportLog }
        $transport = @(Get-TransportLines $scenario.transportLog)
        $state = Get-SymbolOperationState $scenario.journal $fixture.symbolFile
        Add-Result "$prefix-all-absent-prior-attempt-holds" `
            ($result.exitCode -eq 2 -and $transport.Count -eq 0 -and $state.state -eq 'symbol-upload-outcome-unknown') `
            "exit=$($result.exitCode) transport=$($transport.Count) state=$($state.state)" `
            ([ordered]@{ result = $result; journal = (Get-JournalSummary $scenario.journal); transport = $transport })
    }
    finally { if ($scenario) { Stop-MockRegistry $scenario.mock } }

    # A3: net8.0 matching, net10.0 absent: partial availability holds.
    $scenario = $null
    try {
        $scenario = New-SymbolScenario -Name "$prefix-a3-net8-only" -Fixture $fixture -SymbolMode 'file' -StageTfms @($net8)
        $result = Invoke-Operation -Name "$prefix-a3" -Order $fixture.order -JournalPath $scenario.journal -Mock $scenario.mock -Environment @{ DOGWOOD_TRANSPORT_LOG = $scenario.transportLog }
        $transport = @(Get-TransportLines $scenario.transportLog)
        $state = Get-SymbolOperationState $scenario.journal $fixture.symbolFile
        Add-Result "$prefix-partial-net8-only-holds" `
            ($result.exitCode -eq 2 -and $transport.Count -eq 0 -and $state.state -eq 'symbol-state-requires-manual-reconciliation') `
            "exit=$($result.exitCode) transport=$($transport.Count) state=$($state.state)" `
            ([ordered]@{ result = $result; journal = (Get-JournalSummary $scenario.journal); transport = $transport })
    }
    finally { if ($scenario) { Stop-MockRegistry $scenario.mock } }

    # A4: net10.0 matching, net8.0 absent: partial availability holds.
    $scenario = $null
    try {
        $scenario = New-SymbolScenario -Name "$prefix-a4-net10-only" -Fixture $fixture -SymbolMode 'file' -StageTfms @($net10)
        $result = Invoke-Operation -Name "$prefix-a4" -Order $fixture.order -JournalPath $scenario.journal -Mock $scenario.mock -Environment @{ DOGWOOD_TRANSPORT_LOG = $scenario.transportLog }
        $transport = @(Get-TransportLines $scenario.transportLog)
        $state = Get-SymbolOperationState $scenario.journal $fixture.symbolFile
        $events = @(Get-JournalOperationEvents $scenario.journal $fixture.symbolFile)
        $attemptAdded = @($events | Where-Object { $_ -ceq 'attempt-initiated' }).Count -gt 0
        $acceptedAdded = @($events | Where-Object { $_ -ceq 'upload-accepted' }).Count -gt 0
        Add-Result "$prefix-partial-net10-only-holds-no-transport-no-attempt" `
            ($result.exitCode -eq 2 -and $transport.Count -eq 0 -and $state.state -eq 'symbol-state-requires-manual-reconciliation' -and !$attemptAdded -and !$acceptedAdded) `
            "exit=$($result.exitCode) transport=$($transport.Count) state=$($state.state) attempt-initiated=$attemptAdded upload-accepted=$acceptedAdded" `
            ([ordered]@{ result = $result; journal = (Get-JournalSummary $scenario.journal); transport = $transport; operationEvents = $events })
    }
    finally { if ($scenario) { Stop-MockRegistry $scenario.mock } }

    # A5: partial availability with an ambiguous prior attempt: hold, no transport.
    $scenario = $null
    try {
        $scenario = New-SymbolScenario -Name "$prefix-a5-partial-ambiguous-attempt" -Fixture $fixture -SymbolMode 'file' -StageTfms @($net10) -SeedAttempt
        $result = Invoke-Operation -Name "$prefix-a5" -Order $fixture.order -JournalPath $scenario.journal -Mock $scenario.mock -Environment @{ DOGWOOD_TRANSPORT_LOG = $scenario.transportLog }
        $transport = @(Get-TransportLines $scenario.transportLog)
        $state = Get-SymbolOperationState $scenario.journal $fixture.symbolFile
        Add-Result "$prefix-partial-with-ambiguous-prior-attempt-holds" `
            ($result.exitCode -eq 2 -and $transport.Count -eq 0 -and $state.state -eq 'symbol-state-requires-manual-reconciliation') `
            "exit=$($result.exitCode) transport=$($transport.Count) state=$($state.state)" `
            ([ordered]@{ result = $result; journal = (Get-JournalSummary $scenario.journal); transport = $transport })
    }
    finally { if ($scenario) { Stop-MockRegistry $scenario.mock } }

    # A6: partial availability with an accepted prior upload: hold, no transport.
    $scenario = $null
    try {
        $scenario = New-SymbolScenario -Name "$prefix-a6-partial-accepted-upload" -Fixture $fixture -SymbolMode 'file' -StageTfms @($net10) -SeedAccepted
        $result = Invoke-Operation -Name "$prefix-a6" -Order $fixture.order -JournalPath $scenario.journal -Mock $scenario.mock -Environment @{ DOGWOOD_TRANSPORT_LOG = $scenario.transportLog }
        $transport = @(Get-TransportLines $scenario.transportLog)
        $state = Get-SymbolOperationState $scenario.journal $fixture.symbolFile
        Add-Result "$prefix-partial-with-accepted-prior-upload-holds" `
            ($result.exitCode -eq 2 -and $transport.Count -eq 0 -and $state.state -eq 'symbol-state-requires-manual-reconciliation') `
            "exit=$($result.exitCode) transport=$($transport.Count) state=$($state.state)" `
            ([ordered]@{ result = $result; journal = (Get-JournalSummary $scenario.journal); transport = $transport })
    }
    finally { if ($scenario) { Stop-MockRegistry $scenario.mock } }

    # A7: all expected PDBs matching: verified, no transport.
    $scenario = $null
    try {
        $scenario = New-SymbolScenario -Name "$prefix-a7-all-present" -Fixture $fixture -SymbolMode 'file' -StageTfms $tfms
        $result = Invoke-Operation -Name "$prefix-a7" -Order $fixture.order -JournalPath $scenario.journal -Mock $scenario.mock -Environment @{ DOGWOOD_TRANSPORT_LOG = $scenario.transportLog }
        $transport = @(Get-TransportLines $scenario.transportLog)
        $state = Get-SymbolOperationState $scenario.journal $fixture.symbolFile
        Add-Result "$prefix-all-matching-verified-no-transport" `
            ($result.exitCode -eq 0 -and $transport.Count -eq 0 -and $state.verified) `
            "exit=$($result.exitCode) transport=$($transport.Count) state=$($state.state) verified=$($state.verified)" `
            ([ordered]@{ result = $result; journal = (Get-JournalSummary $scenario.journal); transport = $transport })
    }
    finally { if ($scenario) { Stop-MockRegistry $scenario.mock } }

    # A8: an available symbol conflicts: refuse, no transport.
    $scenario = $null
    try {
        $conflictRule = @([ordered]@{ pdbName = [string] $fixture.identities[0].pdbName; symbolKey = [string] $fixture.identities[0].symbolKey; mode = 'conflict' })
        $scenario = New-SymbolScenario -Name "$prefix-a8-conflict" -Fixture $fixture -SymbolMode 'file' -StageTfms $tfms -SymbolRules $conflictRule
        $result = Invoke-Operation -Name "$prefix-a8" -Order $fixture.order -JournalPath $scenario.journal -Mock $scenario.mock -Environment @{ DOGWOOD_TRANSPORT_LOG = $scenario.transportLog }
        $transport = @(Get-TransportLines $scenario.transportLog)
        $state = Get-SymbolOperationState $scenario.journal $fixture.symbolFile
        Add-Result "$prefix-symbol-conflict-refuses" `
            ($result.exitCode -eq 1 -and $transport.Count -eq 0 -and $state.conflict) `
            "exit=$($result.exitCode) transport=$($transport.Count) state=$($state.state) conflict=$($state.conflict)" `
            ([ordered]@{ result = $result; journal = (Get-JournalSummary $scenario.journal); transport = $transport })
    }
    finally { if ($scenario) { Stop-MockRegistry $scenario.mock } }

    # A9: mixed matching and unavailable lookups: hold, no transport.
    $scenario = $null
    try {
        $unavailableRule = @([ordered]@{ pdbName = [string] $fixture.identities[0].pdbName; symbolKey = [string] $fixture.identities[0].symbolKey; mode = 'status503' })
        $scenario = New-SymbolScenario -Name "$prefix-a9-mixed-unavailable" -Fixture $fixture -SymbolMode 'file' -StageTfms $tfms -SymbolRules $unavailableRule
        $result = Invoke-Operation -Name "$prefix-a9" -Order $fixture.order -JournalPath $scenario.journal -Mock $scenario.mock -Environment @{ DOGWOOD_TRANSPORT_LOG = $scenario.transportLog }
        $transport = @(Get-TransportLines $scenario.transportLog)
        $state = Get-SymbolOperationState $scenario.journal $fixture.symbolFile
        Add-Result "$prefix-mixed-matching-and-unavailable-holds" `
            ($result.exitCode -eq 2 -and $transport.Count -eq 0 -and $state.state -eq 'symbol-state-requires-manual-reconciliation') `
            "exit=$($result.exitCode) transport=$($transport.Count) state=$($state.state)" `
            ([ordered]@{ result = $result; journal = (Get-JournalSummary $scenario.journal); transport = $transport })
    }
    finally { if ($scenario) { Stop-MockRegistry $scenario.mock } }

    # A10: every symbol lookup unavailable: hold, no transport.
    $scenario = $null
    try {
        $scenario = New-SymbolScenario -Name "$prefix-a10-all-unavailable" -Fixture $fixture -SymbolMode 'status503' -StageTfms $tfms
        $result = Invoke-Operation -Name "$prefix-a10" -Order $fixture.order -JournalPath $scenario.journal -Mock $scenario.mock -Environment @{ DOGWOOD_TRANSPORT_LOG = $scenario.transportLog }
        $transport = @(Get-TransportLines $scenario.transportLog)
        $state = Get-SymbolOperationState $scenario.journal $fixture.symbolFile
        Add-Result "$prefix-all-lookups-unavailable-holds" `
            ($result.exitCode -eq 2 -and $transport.Count -eq 0 -and $state.state -eq 'symbol-state-requires-manual-reconciliation') `
            "exit=$($result.exitCode) transport=$($transport.Count) state=$($state.state)" `
            ([ordered]@{ result = $result; journal = (Get-JournalSummary $scenario.journal); transport = $transport })
    }
    finally { if ($scenario) { Stop-MockRegistry $scenario.mock } }

    # A11: inconsistent authoritative journal: refuse transport.
    $scenario = $null
    try {
        $scenario = New-SymbolScenario -Name "$prefix-a11-inconsistent-journal" -Fixture $fixture -SymbolMode 'file' -StageTfms @() -TamperJournal
        $result = Invoke-Operation -Name "$prefix-a11" -Order $fixture.order -JournalPath $scenario.journal -Mock $scenario.mock -Environment @{ DOGWOOD_TRANSPORT_LOG = $scenario.transportLog }
        $transport = @(Get-TransportLines $scenario.transportLog)
        Add-Result "$prefix-inconsistent-journal-refuses-transport" `
            ($result.exitCode -ne 0 -and $transport.Count -eq 0) `
            "exit=$($result.exitCode) transport=$($transport.Count)" `
            ([ordered]@{ result = $result; transport = $transport })
    }
    finally { if ($scenario) { Stop-MockRegistry $scenario.mock } }

    # A12: a recorded partial-availability hold refuses a later all-absent upload.
    $scenario = $null
    try {
        $scenario = New-SymbolScenario -Name "$prefix-a12-recorded-hold" -Fixture $fixture -SymbolMode 'file' -StageTfms @($net10)
        $first = Invoke-Operation -Name "$prefix-a12-first" -Order $fixture.order -JournalPath $scenario.journal -Mock $scenario.mock -Environment @{ DOGWOOD_TRANSPORT_LOG = $scenario.transportLog }
        $firstTransport = @(Get-TransportLines $scenario.transportLog)
        $events = @(Get-JournalOperationEvents $scenario.journal $fixture.symbolFile)
        $manualRecorded = @($events | Where-Object { $_ -ceq 'manual-reconciliation-required' }).Count -gt 0
        Remove-Item -LiteralPath (Join-Path $scenario.dir 'symbols') -Recurse -Force
        New-Item -ItemType Directory -Force -Path (Join-Path $scenario.dir 'symbols') | Out-Null
        $second = Invoke-Operation -Name "$prefix-a12-second" -Order $fixture.order -JournalPath $scenario.journal -Mock $scenario.mock -Environment @{ DOGWOOD_TRANSPORT_LOG = $scenario.transportLog }
        $secondTransport = @(Get-TransportLines $scenario.transportLog)
        Add-Result "$prefix-recorded-partial-hold-blocks-later-upload" `
            ($first.exitCode -eq 2 -and $firstTransport.Count -eq 0 -and $manualRecorded -and $second.exitCode -ne 0 -and $secondTransport.Count -eq 0) `
            "firstExit=$($first.exitCode) firstTransport=$($firstTransport.Count) manualRecorded=$manualRecorded secondExit=$($second.exitCode) secondTransport=$($secondTransport.Count)" `
            ([ordered]@{ first = $first; second = $second; operationEvents = $events; journal = (Get-JournalSummary $scenario.journal); transport = $secondTransport })
    }
    finally { if ($scenario) { Stop-MockRegistry $scenario.mock } }
}

# ---------------------------------------------------------------------------
# Part B: count genericity. A synthetic three-PDB symbol package exercises
# one-of-N and N-1 availability. The synthetic package is a test double built
# in the temporary work root; the accepted publication artifacts are never
# modified, rebuilt or re-signed.
# ---------------------------------------------------------------------------
function New-SyntheticThreePdbFixture([string] $Name) {
    $fixtureDir = Join-Path $WorkRoot $Name
    New-Item -ItemType Directory -Force -Path $fixtureDir | Out-Null
    $sourcePackage = Join-Path $artifacts 'DogwoodSharp.0.1.0-preview.1.nupkg'
    $sourceSymbols = Join-Path $artifacts 'DogwoodSharp.0.1.0-preview.1.snupkg'
    $foreignPackage = Join-Path $artifacts 'DogwoodSharp.CedarSharp.0.1.0-experimental.1.nupkg'
    $foreignSymbols = Join-Path $artifacts 'DogwoodSharp.CedarSharp.0.1.0-experimental.1.snupkg'
    # The synthetic package file keeps the flat-container file name of its bound identity
    # so that the controlled registry can serve it exactly as it serves the real package.
    $packageFile = 'dogwoodsharp.0.1.0-preview.1.nupkg'
    $symbolFile = 'Synthetic.ThreePdb.0.1.0-preview.1.snupkg'
    Copy-Item -LiteralPath $sourcePackage -Destination (Join-Path $fixtureDir $packageFile) -Force
    Copy-Item -LiteralPath $sourceSymbols -Destination (Join-Path $fixtureDir $symbolFile) -Force

    $foreignDll = Get-ArchiveEntryBytes $foreignPackage 'lib/net8.0/DogwoodSharp.CedarSharp.dll'
    $foreignPdb = Get-ArchiveEntryBytes $foreignSymbols 'lib/net8.0/DogwoodSharp.CedarSharp.pdb'
    Add-ZipEntry -Path (Join-Path $fixtureDir $packageFile) -EntryName 'lib/net9.0/DogwoodSharp.CedarSharp.dll' -Bytes $foreignDll
    Add-ZipEntry -Path (Join-Path $fixtureDir $symbolFile) -EntryName 'lib/net9.0/DogwoodSharp.CedarSharp.pdb' -Bytes $foreignPdb

    $packageSha = (Get-FileHash -LiteralPath (Join-Path $fixtureDir $packageFile) -Algorithm SHA256).Hash.ToLowerInvariant()
    $packageSize = [int64] (Get-Item -LiteralPath (Join-Path $fixtureDir $packageFile)).Length
    $symbolSha = (Get-FileHash -LiteralPath (Join-Path $fixtureDir $symbolFile) -Algorithm SHA256).Hash.ToLowerInvariant()
    $symbolSize = [int64] (Get-Item -LiteralPath (Join-Path $fixtureDir $symbolFile)).Length
    $syntheticInventory = [ordered]@{
        schemaVersion = 1
        inventoryId = 'DOGWOOD-SHARP-PUB-REMED-01-R1-SYNTHETIC-THREE-PDB'
        releaseCandidate = [ordered]@{ commit = [string] $inventory.releaseCandidate.commit }
        source = [ordered]@{ runId = [int64] $inventory.source.runId; runAttempt = [string] $inventory.source.runAttempt }
        environment = [string] $inventory.environment
        destination = [string] $inventory.destination
        packages = @(
            [ordered]@{ order = 1; kind = 'package'; id = 'DogwoodSharp'; version = '0.1.0-preview.1'; file = $packageFile; sha256 = $packageSha; size = $packageSize },
            [ordered]@{ order = 2; kind = 'symbols'; id = 'DogwoodSharp'; version = '0.1.0-preview.1'; file = $symbolFile; sha256 = $symbolSha; size = $symbolSize }
        )
    }
    $syntheticInventoryPath = Join-Path $fixtureDir 'synthetic-inventory.json'
    Write-JsonFile $syntheticInventoryPath $syntheticInventory
    $syntheticInventoryHash = (Get-FileHash -LiteralPath $syntheticInventoryPath -Algorithm SHA256).Hash.ToLowerInvariant()
    $syntheticAuthorizationPath = Join-Path $fixtureDir 'synthetic-authorization.json'
    Write-JsonFile $syntheticAuthorizationPath ([ordered]@{
        authorizationId = $authorizationId
        scope = 'publication'
        dryRunAuthorized = $false
        publicationAuthorized = $true
        inventoryId = 'DOGWOOD-SHARP-PUB-REMED-01-R1-SYNTHETIC-THREE-PDB'
        inventorySha256 = $syntheticInventoryHash
        releaseCandidate = [string] $inventory.releaseCandidate.commit
        sourceRunId = [int64] $inventory.source.runId
        environment = [string] $inventory.environment
        destination = [string] $inventory.destination
        packages = @()
        authorizedBy = 'remediation-test-fixture'
        authorizedAt = '2026-11-28'
        note = 'Synthetic count-genericity fixture authorization. It is not an owner publication authorization and cannot authorize a real upload.'
    })
    $identities = @(Get-ExpectedSymbolIdentities (Join-Path $fixtureDir $packageFile) (Join-Path $fixtureDir $symbolFile))
    return [pscustomobject]@{
        dir = $fixtureDir
        inventoryPath = $syntheticInventoryPath
        inventoryHash = $syntheticInventoryHash
        inventoryId = 'DOGWOOD-SHARP-PUB-REMED-01-R1-SYNTHETIC-THREE-PDB'
        authorizationPath = $syntheticAuthorizationPath
        packageFile = $packageFile
        symbolFile = $symbolFile
        identities = $identities
    }
}

function Add-ZipEntry([string] $Path, [string] $EntryName, [byte[]] $Bytes) {
    $archive = [System.IO.Compression.ZipFile]::Open($Path, [System.IO.Compression.ZipArchiveMode]::Update)
    try {
        $entry = $archive.CreateEntry($EntryName, [System.IO.Compression.CompressionLevel]::Optimal)
        $stream = $entry.Open()
        try { $stream.Write($Bytes, 0, $Bytes.Length) } finally { $stream.Dispose() }
    }
    finally { $archive.Dispose() }
}

$synthetic = $null
try {
    $synthetic = New-SyntheticThreePdbFixture 'synthetic-three-pdb'
    $syntheticTfms = @($synthetic.identities | ForEach-Object { [string] $_.tfm })
    $syntheticStage = Join-Path $synthetic.dir 'symbol-stage'
    foreach ($identity in $synthetic.identities) {
        $bytes = Get-ArchiveEntryBytes (Join-Path $synthetic.dir $synthetic.symbolFile) "lib/$($identity.tfm)/$($identity.pdbName)"
        $target = Join-Path $syntheticStage "$($identity.pdbName)/$($identity.symbolKey)/$($identity.pdbName)"
        New-Item -ItemType Directory -Force -Path (Split-Path $target -Parent) | Out-Null
        [System.IO.File]::WriteAllBytes($target, $bytes)
    }
    $expectedCount = $synthetic.identities.Count

    # B1: one of N available (N-1 absent): partial availability holds.
    $scenarioDir = Join-Path $WorkRoot 'synthetic-b1'
    $feed = Join-Path $scenarioDir 'feed'
    $symbols = Join-Path $scenarioDir 'symbols'
    New-Item -ItemType Directory -Force -Path $feed, $symbols | Out-Null
    Copy-Item -LiteralPath (Join-Path $synthetic.dir $synthetic.packageFile) -Destination (Join-Path $feed $synthetic.packageFile) -Force
    $firstIdentity = $synthetic.identities[0]
    $source = Join-Path $syntheticStage "$($firstIdentity.pdbName)/$($firstIdentity.symbolKey)/$($firstIdentity.pdbName)"
    $target = Join-Path $symbols "$($firstIdentity.pdbName)/$($firstIdentity.symbolKey)/$($firstIdentity.pdbName)"
    New-Item -ItemType Directory -Force -Path (Split-Path $target -Parent) | Out-Null
    Copy-Item -LiteralPath $source -Destination $target -Force
    $journal = Join-Path $scenarioDir 'journal.jsonl'
    Initialize-TestJournal $journal $synthetic.inventoryId $synthetic.inventoryHash
    Seed-VerifiedOperation $journal 1 $synthetic.inventoryId $synthetic.inventoryHash
    $mock = Start-MockRegistry -Name 'synthetic-b1-mock' -PackageMode 'file' -PackageDirectory $feed -SymbolMode 'file' -SymbolDirectory $symbols -RequireChecksum $true
    try {
        $transportLog = Join-Path $scenarioDir 'transport.log'
        $result = Invoke-Operation -Name 'synthetic-b1' -Order 2 -JournalPath $journal -Mock $mock -Environment @{ DOGWOOD_TRANSPORT_LOG = $transportLog } -InventoryPathOverride $synthetic.inventoryPath -ArtifactDirectoryOverride $synthetic.dir -AuthorizationPathOverride $synthetic.authorizationPath
        $transport = @(Get-TransportLines $transportLog)
        $events = @(Get-JournalOperationEvents $journal $synthetic.symbolFile)
        $attemptAdded = @($events | Where-Object { $_ -ceq 'attempt-initiated' }).Count -gt 0
        Add-Result "synthetic-one-of-$expectedCount-partial-holds" `
            ($expectedCount -eq 3 -and $result.exitCode -eq 2 -and $transport.Count -eq 0 -and !$attemptAdded) `
            "expected=$expectedCount exit=$($result.exitCode) transport=$($transport.Count) attempt-initiated=$attemptAdded" `
            ([ordered]@{ result = $result; transport = $transport; expectedPdbCount = $expectedCount; operationEvents = $events })
    }
    finally { Stop-MockRegistry $mock }

    # B2: N-1 available (one absent): partial availability holds.
    $scenarioDir = Join-Path $WorkRoot 'synthetic-b2'
    $feed = Join-Path $scenarioDir 'feed'
    $symbols = Join-Path $scenarioDir 'symbols'
    New-Item -ItemType Directory -Force -Path $feed, $symbols | Out-Null
    Copy-Item -LiteralPath (Join-Path $synthetic.dir $synthetic.packageFile) -Destination (Join-Path $feed $synthetic.packageFile) -Force
    foreach ($identity in $synthetic.identities[0..1]) {
        $source = Join-Path $syntheticStage "$($identity.pdbName)/$($identity.symbolKey)/$($identity.pdbName)"
        $target = Join-Path $symbols "$($identity.pdbName)/$($identity.symbolKey)/$($identity.pdbName)"
        New-Item -ItemType Directory -Force -Path (Split-Path $target -Parent) | Out-Null
        Copy-Item -LiteralPath $source -Destination $target -Force
    }
    $journal = Join-Path $scenarioDir 'journal.jsonl'
    Initialize-TestJournal $journal $synthetic.inventoryId $synthetic.inventoryHash
    Seed-VerifiedOperation $journal 1 $synthetic.inventoryId $synthetic.inventoryHash
    $mock = Start-MockRegistry -Name 'synthetic-b2-mock' -PackageMode 'file' -PackageDirectory $feed -SymbolMode 'file' -SymbolDirectory $symbols -RequireChecksum $true
    try {
        $transportLog = Join-Path $scenarioDir 'transport.log'
        $result = Invoke-Operation -Name 'synthetic-b2' -Order 2 -JournalPath $journal -Mock $mock -Environment @{ DOGWOOD_TRANSPORT_LOG = $transportLog } -InventoryPathOverride $synthetic.inventoryPath -ArtifactDirectoryOverride $synthetic.dir -AuthorizationPathOverride $synthetic.authorizationPath
        $transport = @(Get-TransportLines $transportLog)
        Add-Result "synthetic-n-minus-one-partial-holds" `
            ($expectedCount -eq 3 -and $result.exitCode -eq 2 -and $transport.Count -eq 0) `
            "expected=$expectedCount exit=$($result.exitCode) transport=$($transport.Count)" `
            ([ordered]@{ result = $result; transport = $transport; expectedPdbCount = $expectedCount })
    }
    finally { Stop-MockRegistry $mock }

    # B3: mixed matching, conflicting and absent results: conflict refusal wins.
    $scenarioDir = Join-Path $WorkRoot 'synthetic-b3'
    $feed = Join-Path $scenarioDir 'feed'
    $symbols = Join-Path $scenarioDir 'symbols'
    New-Item -ItemType Directory -Force -Path $feed, $symbols | Out-Null
    Copy-Item -LiteralPath (Join-Path $synthetic.dir $synthetic.packageFile) -Destination (Join-Path $feed $synthetic.packageFile) -Force
    foreach ($identity in $synthetic.identities[0..1]) {
        $source = Join-Path $syntheticStage "$($identity.pdbName)/$($identity.symbolKey)/$($identity.pdbName)"
        $target = Join-Path $symbols "$($identity.pdbName)/$($identity.symbolKey)/$($identity.pdbName)"
        New-Item -ItemType Directory -Force -Path (Split-Path $target -Parent) | Out-Null
        Copy-Item -LiteralPath $source -Destination $target -Force
    }
    $journal = Join-Path $scenarioDir 'journal.jsonl'
    Initialize-TestJournal $journal $synthetic.inventoryId $synthetic.inventoryHash
    Seed-VerifiedOperation $journal 1 $synthetic.inventoryId $synthetic.inventoryHash
    $conflictIdentity = $synthetic.identities[1]
    $conflictRule = @([ordered]@{ pdbName = [string] $conflictIdentity.pdbName; symbolKey = [string] $conflictIdentity.symbolKey; mode = 'conflict' })
    $mock = Start-MockRegistry -Name 'synthetic-b3-mock' -PackageMode 'file' -PackageDirectory $feed -SymbolMode 'file' -SymbolDirectory $symbols -RequireChecksum $true -SymbolRules $conflictRule
    try {
        $transportLog = Join-Path $scenarioDir 'transport.log'
        $result = Invoke-Operation -Name 'synthetic-b3' -Order 2 -JournalPath $journal -Mock $mock -Environment @{ DOGWOOD_TRANSPORT_LOG = $transportLog } -InventoryPathOverride $synthetic.inventoryPath -ArtifactDirectoryOverride $synthetic.dir -AuthorizationPathOverride $synthetic.authorizationPath
        $transport = @(Get-TransportLines $transportLog)
        Add-Result "synthetic-mixed-matching-conflicting-and-absent-refuses" `
            ($expectedCount -eq 3 -and $result.exitCode -eq 1 -and $transport.Count -eq 0) `
            "expected=$expectedCount exit=$($result.exitCode) transport=$($transport.Count)" `
            ([ordered]@{ result = $result; transport = $transport; expectedPdbCount = $expectedCount })
    }
    finally { Stop-MockRegistry $mock }
}
catch {
    Add-Result 'synthetic-three-pdb-fixture' $false "fixture construction failed: $($_.Exception.Message)" $null
}

# ---------------------------------------------------------------------------
# Result.
# ---------------------------------------------------------------------------
$passed = @($script:controls | Where-Object { $_.passed }).Count
$failed = @($script:controls | Where-Object { !$_.passed }).Count
$report = [ordered]@{
    schemaVersion = 1
    suite = 'DOGWOOD-SHARP-PUB-REMED-01-R1 symbol recovery controls'
    repositoryRoot = $RepositoryRoot
    inventorySha256 = $inventoryHash
    acceptedArtifacts = @($inventory.packages | ForEach-Object { [ordered]@{ file = [string] $_.file; sha256 = [string] $_.sha256 } })
    controls = @($script:controls)
    total = @($script:controls).Count
    passed = $passed
    failed = $failed
}
Write-JsonFile $OutputPath $report
[System.IO.File]::WriteAllText($LogPath, ($script:log.ToString()), (New-Object System.Text.UTF8Encoding($false)))
Write-Host "SYMBOL_RECOVERY_CONTROLS total=$(@($script:controls).Count) passed=$passed failed=$failed"
if ($failed -gt 0) { exit 1 }
exit 0
