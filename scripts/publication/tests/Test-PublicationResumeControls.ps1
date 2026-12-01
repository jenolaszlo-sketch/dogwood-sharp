[CmdletBinding()]
param(
    [string] $RepositoryRoot,
    [string] $OutputPath,
    [string] $LogPath,
    [string] $WorkRoot
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem

if (!$RepositoryRoot) { $RepositoryRoot = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot '../../..')) }
$review = Join-Path $RepositoryRoot 'docs/reviews/dogwood-sharp-pub-prep-01'
$inventoryPath = Join-Path $review 'publication-inventory.json'
$artifacts = Join-Path $review 'artifacts'
if (!$OutputPath) { $OutputPath = Join-Path $RepositoryRoot 'docs/reviews/dogwood-sharp-pub-remed-01-r2-f01/evidence/publication-resume-controls.json' }
if (!$LogPath) { $LogPath = Join-Path $RepositoryRoot 'docs/reviews/dogwood-sharp-pub-remed-01-r2-f01/evidence/publication-resume-controls.log' }
if (!$WorkRoot) { $WorkRoot = Join-Path ([System.IO.Path]::GetTempPath()) ('dogwoodsharp-resume-controls-' + [Guid]::NewGuid().ToString('N')) }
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
function Write-TextFile([string] $Path, [string] $Text) {
    $dir = Split-Path $Path -Parent
    if ($dir) { New-Item -ItemType Directory -Force -Path $dir | Out-Null }
    [System.IO.File]::WriteAllText($Path, ($Text -replace "`r`n", "`n"), (New-Object System.Text.UTF8Encoding($false)))
}

$inventory = Get-Content -Raw -LiteralPath $inventoryPath | ConvertFrom-Json
$inventoryHash = (Get-FileHash -LiteralPath $inventoryPath -Algorithm SHA256).Hash.ToLowerInvariant()
$authorizationId = 'DOGWOOD-SHARP-PUB-RESUME-01-TEST-AUTH'
$releaseCandidate = [string] $inventory.releaseCandidate.commit

function Get-Operation([int] $Order) {
    return @($inventory.packages | Where-Object { [int] $_.order -eq $Order })[0]
}

function New-TestPlan([string] $Path) {
    Write-JsonFile $Path ([ordered]@{
        schemaVersion = 1
        status = 'verified'
        dryRun = $false
        credentialsRequested = $false
        uploadPerformed = $false
        inventoryId = [string] $inventory.inventoryId
        inventorySha256 = $inventoryHash
        authorizationId = $authorizationId
        releaseCandidate = $releaseCandidate
    })
}
function New-TestAuthorization([string] $Path) {
    Write-JsonFile $Path ([ordered]@{
        authorizationId = $authorizationId
        scope = 'publication'
        dryRunAuthorized = $false
        publicationAuthorized = $true
        inventoryId = [string] $inventory.inventoryId
        inventorySha256 = $inventoryHash
        releaseCandidate = $releaseCandidate
        sourceRunId = [int64] $inventory.source.runId
        environment = [string] $inventory.environment
        destination = [string] $inventory.destination
        packages = @($inventory.packages | ForEach-Object { [ordered]@{ file = [string] $_.file; sha256 = [string] $_.sha256 } })
        authorizedBy = 'test'
        authorizedAt = '2026-12-01T00:00:00Z'
        manualGateResolution = [ordered]@{
            authorized = $true
            reason = 'test owner-authorized manual-gate resolution'
            operations = @(@{ order = 1; file = (@($inventory.packages | Where-Object { [int] $_.order -eq 1 })[0]).file })
        }
        note = 'Resume-control fixture only; not a publication authorization.'
    })
}

function New-ReconcileStub([string] $Path, [string] $StatePath) {
    $text = @'
param(
    [Parameter(Mandatory)] [string] $InventoryPath,
    [Parameter(Mandatory)] [string] $ArtifactDirectory,
    [Parameter(Mandatory)] [string] $OutputPath,
    [string] $Destination,
    [string] $AuthorizationId,
    [string] $FlatContainerBaseUrl,
    [string] $SymbolServerBaseUrl,
    [ValidateSet('None', 'Structural', 'DotnetVerify')] [string] $SignatureVerification = 'DotnetVerify',
    [int] $PollAttempts = 5,
    [int] $PollDelaySeconds = 5,
    [string] $DotnetPath = 'dotnet',
    [string] $ReconcileScript,
    [string] $OnlyOperationFile,
    [string] $OfflineFeedDirectory,
    [string] $JournalPath,
    [string] $JournalRepository,
    [string] $JournalBranch,
    [string] $JournalGitHubPath,
    [string] $JournalRefBaseSha,
    [switch] $PackagesOnly,
    [switch] $RequireRepositorySignature,
    [switch] $FirstPublication
)
$statePath = $env:R4_TEST_STATE_PATH
$currentOrder = if ($env:R4_TEST_CURRENT_ORDER) { [int] $env:R4_TEST_CURRENT_ORDER } else { 0 }
$state = @{ calls = 0; states = @() }
if (Test-Path -LiteralPath $statePath) { $state = Get-Content -Raw -LiteralPath $statePath | ConvertFrom-Json }
$inventory = Get-Content -Raw -LiteralPath $InventoryPath | ConvertFrom-Json
$operation = @($inventory.packages | Where-Object { [string] $_.file -ceq $OnlyOperationFile })[0]
$isDependency = ($currentOrder -gt 0 -and [int] $operation.order -ne $currentOrder)
if ($isDependency) {
    $row = [ordered]@{ file = $operation.file; id = $operation.id; version = $operation.version; status = 'published-matching'; action = 'skip'; httpStatus = 200; publicDownloadedSha256 = $operation.sha256; payloadMatches = $true; mismatches = @() }
}
else {
    $index = [int] $state.calls
    $entry = if ($index -lt @($state.states).Count) { @($state.states)[$index] } else { @($state.states)[-1] }
    $row = [ordered]@{
        file = $operation.file
        id = $operation.id
        version = $operation.version
        status = [string] $entry.status
        action = if ($entry.action) { [string] $entry.action } else { 'poll' }
        httpStatus = if ($entry.httpStatus) { [int] $entry.httpStatus } else { 404 }
        publicDownloadedSha256 = if ($entry.publicDownloadedSha256) { [string] $entry.publicDownloadedSha256 } else { $null }
        payloadMatches = if ($entry.payloadMatches) { [bool] $entry.payloadMatches } else { $false }
        mismatches = @($entry.mismatches)
        partialAvailability = if ($null -ne $entry.partialAvailability) { [bool] $entry.partialAvailability } else { $false }
        expectedPdbCount = if ($entry.expectedPdbCount) { [int] $entry.expectedPdbCount } else { $null }
        availablePdbCount = if ($entry.availablePdbCount) { [int] $entry.availablePdbCount } else { $null }
    }
    $state.calls = $index + 1
    [System.IO.File]::WriteAllText($statePath, (($state | ConvertTo-Json -Depth 10) + "`n"), (New-Object System.Text.UTF8Encoding($false)))
}
$rowIsDependency = $isDependency
$report = [ordered]@{
    schemaVersion = 2
    destination = $Destination
    offlineFeedDirectory = ''
    stateModelVersion = 1
    journal = [ordered]@{ configured = $true; valid = $true; error = $null }
    packages = @(if ($rowIsDependency -or $operation.kind -eq 'package') { $row } else { @() })
    symbols = @(if ($operation.kind -eq 'symbols' -and [string] $row.file -ceq [string] $operation.file) { $row } else { @() })
    conflicts = @()
    holds = @()
    result = 'no-conflict'
}
[System.IO.File]::WriteAllText($OutputPath, (($report | ConvertTo-Json -Depth 12) + "`n"), (New-Object System.Text.UTF8Encoding($false)))
'@
    Write-TextFile $Path $text
}

function New-Journal([string] $Path, [int] $Order, [string[]] $Events) {
    if (Test-Path -LiteralPath $Path) { Remove-Item -LiteralPath $Path -Force }
    $operation = Get-Operation $Order
    . (Join-Path $RepositoryRoot 'scripts/publication/PublicationState.ps1')
    $store = New-PublicationJournalStore -Path $Path
    $binding = [pscustomobject]@{
        inventoryId = [string] $inventory.inventoryId
        inventorySha256 = $inventoryHash
        authorizationId = $authorizationId
        releaseCandidate = $releaseCandidate
    }
    Add-PublicationJournalRecord -Store $store -Binding $binding -Event 'journal-initialized' -State 'binding-verified' -Detail @{ test = $true } | Out-Null
    $stateMap = @{
        'attempt-initiated' = 'publication-attempt-initiated'
        'upload-accepted' = 'accepted-by-publication-endpoint-but-not-yet-visible'
        'reconciliation-observed' = 'accepted-by-publication-endpoint-but-not-yet-visible'
        'manual-reconciliation-required' = 'manual-reconciliation-required'
        'published-verified' = 'published-and-verified-matching'
    }
    foreach ($event in $Events) {
        $state = if ($stateMap.ContainsKey($event)) { $stateMap[$event] } else { 'test-state' }
        Add-PublicationJournalRecord -Store $store -Binding $binding -Event $event -State $state `
            -OperationOrder ([string] $operation.order) -OperationKind ([string] $operation.kind) `
            -OperationId ([string] $operation.id) -OperationVersion ([string] $operation.version) `
            -OperationFile ([string] $operation.file) -OperationSha256 ([string] $operation.sha256) `
            -OperationSize ([string] $operation.size) -AttemptId 'test-seed' -Detail @{ seed = $true } | Out-Null
    }
}

function Invoke-TestOperation {
    param(
        [int] $Order,
        [string] $JournalPath,
        [string] $StubPath,
        [string] $StatePath,
        [string] $Name,
        [string] $OwnerAuthorizationId = $authorizationId,
        [string] $ArtifactDirectory = $artifacts,
        [int] $InitialPollIntervalSeconds = 1,
        [int] $MaxPollIntervalSeconds = 1,
        [int] $MaxVisibilityWaitMinutes = 1,
        [int] $AcceptanceEscalationMinutes = 60
    )
    $root = Join-Path $WorkRoot $Name
    if (Test-Path -LiteralPath $root) { Remove-Item -LiteralPath $root -Recurse -Force }
    New-Item -ItemType Directory -Force -Path $root | Out-Null
    $planPath = Join-Path $root 'plan.json'
    $authPath = Join-Path $root 'authorization.json'
    $transportLog = Join-Path $root 'transport.log'
    $stub = Join-Path $root 'dotnet-stub.cmd'
    New-TestPlan $planPath
    New-TestAuthorization $authPath
    $stubText = "@echo off`nsetlocal`necho %*>>`"$transportLog`"`nexit /b 0"
[System.IO.File]::WriteAllText($stub, $stubText, [System.Text.Encoding]::ASCII)

    $invoke = Join-Path $RepositoryRoot 'scripts/publication/Invoke-PublicationOperation.ps1'
    $args = @(
        '-NoProfile'
        '-File', $invoke
        '-Order', ([string] $Order)
        '-InventoryPath', $inventoryPath
        '-ArtifactDirectory', $ArtifactDirectory
        '-AuthorizationPath', $authPath
        '-PlanPath', $planPath
        '-ReleaseCandidate', $releaseCandidate
        '-SourceRunId', ([string] $inventory.source.runId)
        '-SourceRunAttempt', ([string] $inventory.source.runAttempt)
        '-Environment', [string] $inventory.environment
        '-Destination', [string] $inventory.destination
        '-OwnerAuthorizationId', $OwnerAuthorizationId
        '-JournalPath', $JournalPath
        '-ReconcileScript', $StubPath
        '-DotnetPath', $stub
        '-ReportDirectory', (Join-Path $root 'report')
        '-InitialPollIntervalSeconds', ([string] $InitialPollIntervalSeconds)
        '-MaxPollIntervalSeconds', ([string] $MaxPollIntervalSeconds)
        '-MaxVisibilityWaitMinutes', ([string] $MaxVisibilityWaitMinutes)
        '-AcceptanceEscalationMinutes', ([string] $AcceptanceEscalationMinutes)
    )
    $stdout = Join-Path $root 'operation.stdout.txt'
    $stderr = Join-Path $root 'operation.stderr.txt'
    $env:R4_TEST_STATE_PATH = $StatePath
    $env:R4_TEST_CURRENT_ORDER = ([string] $Order)
    $env:DOGWOOD_TRANSPORT_LOG = $transportLog
    $process = Start-Process -FilePath (Join-Path $PSHOME 'powershell.exe') -ArgumentList $args -NoNewWindow -Wait -PassThru -RedirectStandardOutput $stdout -RedirectStandardError $stderr
    $transport = @()
    if (Test-Path -LiteralPath $transportLog) { $transport = @(Get-Content -LiteralPath $transportLog | Where-Object { $_.Trim().Length -gt 0 } | ForEach-Object { [string] $_ }) }
    $out = if (Test-Path -LiteralPath $stdout) { [string] (Get-Content -Raw -LiteralPath $stdout) } else { '' }
    $err = if (Test-Path -LiteralPath $stderr) { [string] (Get-Content -Raw -LiteralPath $stderr) } else { '' }
    return [pscustomobject]@{
        exitCode = $process.ExitCode
        stdout = $out
        stderr = $err
        transportCount = $transport.Count
        transport = $transport
        journalPath = $JournalPath
        root = $root
    }
}

$stubPath = Join-Path $WorkRoot 'ReconcileStub.ps1'
New-ReconcileStub $stubPath (Join-Path $WorkRoot 'state.json')
$results = @()
function Add-Control {
    param([string] $Name, [bool] $Passed, [string] $Detail = '', [string] $EvidenceFile = '')
    $script:controlCount++
    if ($Passed) { $script:controlPassed++ }
    $results += [ordered]@{ name = $Name; passed = $Passed; detail = $Detail; evidenceFile = $EvidenceFile }
    Add-Log (('CONTROL ' + $(if ($Passed) { 'PASS' } else { 'FAIL' })) + ' ' + $Name + (' ' + $Detail))
}

$script:controlCount = 0
$script:controlPassed = 0

# 1. Already completed publication does not invoke the operation or transport.
$journal = Join-Path $WorkRoot 'completed.jsonl'
New-Journal $journal 1 @('attempt-initiated', 'upload-accepted', 'published-verified')
$state = Join-Path $WorkRoot 'state-completed.json'
Write-JsonFile $state ([ordered]@{ calls = 0; states = @(@{ status = 'published-matching'; action = 'skip'; httpStatus = 200 }) })
$r = Invoke-TestOperation -Order 1 -JournalPath $journal -StubPath $stubPath -StatePath $state -Name 'completed' -MaxVisibilityWaitMinutes 0
Add-Control 'already-verified-publication-skips-operation' ($r.exitCode -eq 0 -and $r.transportCount -eq 0 -and $r.stdout -match 'ALREADY_VERIFIED') "exit=$($r.exitCode) transport=$($r.transportCount)"

# 2. Accepted but not visible: window expiry first, later resume verifies without upload.
$journal = Join-Path $WorkRoot 'accepted.jsonl'
New-Journal $journal 1 @('attempt-initiated', 'upload-accepted')
$state = Join-Path $WorkRoot 'state-accepted-timeout.json'
Write-JsonFile $state ([ordered]@{ calls = 0; states = @(@{ status = 'accepted-by-publication-endpoint-but-not-yet-visible'; action = 'resume'; httpStatus = 404 }) })
$r = Invoke-TestOperation -Order 1 -JournalPath $journal -StubPath $stubPath -StatePath $state -Name 'accepted-timeout' -MaxVisibilityWaitMinutes 0
$timeoutOkay = ($r.exitCode -eq 2 -and $r.transportCount -eq 0 -and $r.stdout -match 'PUBLICATION_OPERATION_PENDING=accepted-by-publication-endpoint-but-not-yet-visible')
Write-JsonFile $state ([ordered]@{ calls = 0; states = @(@{ status = 'published-matching'; action = 'skip'; httpStatus = 200 }) })
$r2 = Invoke-TestOperation -Order 1 -JournalPath $journal -StubPath $stubPath -StatePath $state -Name 'accepted-later' -MaxVisibilityWaitMinutes 1
Add-Control 'accepted-not-visible-timeout-then-later-verification' ($timeoutOkay -and $r2.exitCode -eq 0 -and $r2.transportCount -eq 0 -and $r2.stdout -match 'VERIFIED') "timeoutExit=$($r.exitCode) laterExit=$($r2.exitCode) transport=$($r2.transportCount)"

# 2b. An old accepted operation that is publicly visible is verified before any
# escalation threshold can create a manual gate.
$journal = Join-Path $WorkRoot 'accepted-escalation-zero.jsonl'
New-Journal $journal 1 @('attempt-initiated', 'upload-accepted')
$state = Join-Path $WorkRoot 'state-accepted-escalation-zero.json'
Write-JsonFile $state ([ordered]@{ calls = 0; states = @(@{ status = 'published-matching'; action = 'skip'; httpStatus = 200 }) })
$r = Invoke-TestOperation -Order 1 -JournalPath $journal -StubPath $stubPath -StatePath $state -Name 'accepted-escalation-zero' -MaxVisibilityWaitMinutes 0 -AcceptanceEscalationMinutes 0
Add-Control 'accepted-visible-verifies-before-escalation' ($r.exitCode -eq 0 -and $r.transportCount -eq 0 -and $r.stdout -match 'VERIFIED' -and $r.stdout -notmatch 'MANUAL') "exit=$($r.exitCode) transport=$($r.transportCount)"

# 3. Legitimate first upload with delayed visibility uploads exactly once.
$journal = Join-Path $WorkRoot 'initial.jsonl'
New-Journal $journal 1 @()
$state = Join-Path $WorkRoot 'state-initial.json'
Write-JsonFile $state ([ordered]@{
    calls = 0
    states = @(
        @{ status = 'not-previously-attempted-and-absent'; action = 'push'; httpStatus = 404 }
        @{ status = 'accepted-by-publication-endpoint-but-not-yet-visible'; action = 'resume'; httpStatus = 404 }
        @{ status = 'published-matching'; action = 'skip'; httpStatus = 200 }
    )
})
$r = Invoke-TestOperation -Order 1 -JournalPath $journal -StubPath $stubPath -StatePath $state -Name 'initial-delayed'
Add-Control 'initial-upload-with-delayed-visibility-uploads-once' ($r.exitCode -eq 0 -and $r.transportCount -eq 1 -and $r.stdout -match 'TRANSPORT' -and $r.stdout -match 'VERIFIED') "exit=$($r.exitCode) transport=$($r.transportCount)"

# 4. Unknown attempt outcome that later became publicly visible is verified
# without re-uploading the package.
$journal = Join-Path $WorkRoot 'unknown.jsonl'
New-Journal $journal 1 @('attempt-initiated')
$state = Join-Path $WorkRoot 'state-unknown.json'
Write-JsonFile $state ([ordered]@{ calls = 0; states = @(@{ status = 'published-matching'; action = 'skip'; httpStatus = 200 }) })
$r = Invoke-TestOperation -Order 1 -JournalPath $journal -StubPath $stubPath -StatePath $state -Name 'unknown'
Add-Control 'runner-interrupted-unknown-outcome-verifies-without-retry' ($r.exitCode -eq 0 -and $r.transportCount -eq 0 -and $r.stdout -match 'VERIFIED') "exit=$($r.exitCode) transport=$($r.transportCount)"

# 4b. Unknown attempt outcome with no public evidence remains blocked and is
# never automatically retried.
$journal = Join-Path $WorkRoot 'unknown-absent.jsonl'
New-Journal $journal 1 @('attempt-initiated')
$state = Join-Path $WorkRoot 'state-unknown-absent.json'
Write-JsonFile $state ([ordered]@{ calls = 0; states = @(@{ status = 'not-previously-attempted-and-absent'; action = 'push'; httpStatus = 404 }) })
$r = Invoke-TestOperation -Order 1 -JournalPath $journal -StubPath $stubPath -StatePath $state -Name 'unknown-absent'
Add-Control 'runner-interrupted-unknown-outcome-absent-is-not-retried' ($r.exitCode -eq 2 -and $r.transportCount -eq 0 -and $r.stdout -match 'OUTCOME_UNKNOWN') "exit=$($r.exitCode) transport=$($r.transportCount)"

# 5. HTTP 409, 429 and transient server failures poll until visible.
$journal = Join-Path $WorkRoot 'transient.jsonl'
New-Journal $journal 1 @('attempt-initiated', 'upload-accepted')
$state = Join-Path $WorkRoot 'state-transient.json'
Write-JsonFile $state ([ordered]@{
    calls = 0
    states = @(
        @{ status = 'registry-unavailable'; action = 'poll'; httpStatus = 409 }
        @{ status = 'registry-unavailable'; action = 'poll'; httpStatus = 429 }
        @{ status = 'registry-unavailable'; action = 'poll'; httpStatus = 503 }
        @{ status = 'published-matching'; action = 'skip'; httpStatus = 200 }
    )
})
$r = Invoke-TestOperation -Order 1 -JournalPath $journal -StubPath $stubPath -StatePath $state -Name 'transient' -MaxVisibilityWaitMinutes 1
Add-Control 'http-409-429-and-503-poll-until-visible' ($r.exitCode -eq 0 -and $r.transportCount -eq 0 -and $r.stdout -match 'VERIFIED') "exit=$($r.exitCode) transport=$($r.transportCount)"

# 6. Conflicting published identity refuses and does not upload.
$journal = Join-Path $WorkRoot 'conflict.jsonl'
New-Journal $journal 1 @('attempt-initiated', 'upload-accepted')
$state = Join-Path $WorkRoot 'state-conflict.json'
Write-JsonFile $state ([ordered]@{ calls = 0; states = @(@{ status = 'published-conflicting'; action = 'refuse'; httpStatus = 200; mismatches = @('payload-entry-mismatch') }) })
$r = Invoke-TestOperation -Order 1 -JournalPath $journal -StubPath $stubPath -StatePath $state -Name 'conflict' -MaxVisibilityWaitMinutes 1
Add-Control 'conflicting-publication-identity-refuses' ($r.exitCode -eq 1 -and $r.transportCount -eq 0 -and $r.stdout -match 'CONFLICT') "exit=$($r.exitCode) transport=$($r.transportCount)"

# 7. Partial symbol availability remains a durable manual-reconciliation gate.
$journal = Join-Path $WorkRoot 'symbol-partial.jsonl'
New-Journal $journal 2 @('attempt-initiated', 'upload-accepted')
$state = Join-Path $WorkRoot 'state-symbol-partial.json'
Write-JsonFile $state ([ordered]@{ calls = 0; states = @(@{ status = 'symbol-state-requires-manual-reconciliation'; action = 'hold'; httpStatus = 404; partialAvailability = $true; expectedPdbCount = 2; availablePdbCount = 1 }) })
$r = Invoke-TestOperation -Order 2 -JournalPath $journal -StubPath $stubPath -StatePath $state -Name 'symbol-partial' -MaxVisibilityWaitMinutes 1
. (Join-Path $RepositoryRoot 'scripts/publication/PublicationState.ps1')
$parsedJournal = Read-PublicationJournal (New-PublicationJournalStore -Path $journal)
$manualRecorded = @($parsedJournal.records | Where-Object { [string] $_.record.event -ceq 'manual-reconciliation-required' }).Count -gt 0
Add-Control 'partial-symbol-availability-requires-manual-reconciliation' ($r.exitCode -eq 2 -and $r.transportCount -eq 0 -and $manualRecorded) "exit=$($r.exitCode) transport=$($r.transportCount) manualRecorded=$manualRecorded"

# 8. Authorization mismatch fails closed.
$journal = Join-Path $WorkRoot 'auth-mismatch.jsonl'
New-Journal $journal 1 @()
$state = Join-Path $WorkRoot 'state-auth-mismatch.json'
Write-JsonFile $state ([ordered]@{ calls = 0; states = @(@{ status = 'not-previously-attempted-and-absent'; action = 'push'; httpStatus = 404 }) })
$r = Invoke-TestOperation -Order 1 -JournalPath $journal -StubPath $stubPath -StatePath $state -Name 'auth-mismatch' -OwnerAuthorizationId 'WRONG-AUTHORIZATION-ID'
Add-Control 'authorization-mismatch-refuses-publication' ($r.exitCode -eq 1 -and $r.transportCount -eq 0 -and $r.stderr -match 'authorization ID does not match') "exit=$($r.exitCode) transport=$($r.transportCount)"

# 9. Recovered artifact identity mismatch fails closed.
$journal = Join-Path $WorkRoot 'artifact-missing.jsonl'
New-Journal $journal 1 @()
$state = Join-Path $WorkRoot 'state-artifact-missing.json'
Write-JsonFile $state ([ordered]@{ calls = 0; states = @(@{ status = 'not-previously-attempted-and-absent'; action = 'push'; httpStatus = 404 }) })
$emptyArtifacts = Join-Path $WorkRoot 'empty-artifacts'
New-Item -ItemType Directory -Force -Path $emptyArtifacts | Out-Null
$r = Invoke-TestOperation -Order 1 -JournalPath $journal -StubPath $stubPath -StatePath $state -Name 'artifact-missing' -ArtifactDirectory $emptyArtifacts
Add-Control 'recovered-artifact-identity-mismatch-refuses' ($r.exitCode -eq 1 -and $r.transportCount -eq 0 -and $r.stderr -match 'Operation artifact is missing') "exit=$($r.exitCode) transport=$($r.transportCount)"

# 10. Resume entry point returns a pending state without invoking transport.
$journal = Join-Path $WorkRoot 'resume-pending.jsonl'
New-Journal $journal 1 @('attempt-initiated', 'upload-accepted')
$state = Join-Path $WorkRoot 'state-resume-pending.json'
Write-JsonFile $state ([ordered]@{ calls = 0; states = @(@{ status = 'accepted-by-publication-endpoint-but-not-yet-visible'; action = 'resume'; httpStatus = 404 }) })
$resumeRoot = Join-Path $WorkRoot 'resume-entry'
$resumeTransport = Join-Path $resumeRoot 'transport.log'
New-TestPlan (Join-Path $resumeRoot 'plan.json')
New-TestAuthorization (Join-Path $resumeRoot 'authorization.json')
$resumeArgs = @(
    '-NoProfile'
    '-File', (Join-Path $RepositoryRoot 'scripts/publication/Resume-PublicationPlan.ps1')
    '-Orders', '1'
    '-InventoryPath', $inventoryPath
    '-ArtifactDirectory', $artifacts
    '-AuthorizationPath', (Join-Path $resumeRoot 'authorization.json')
    '-PlanPath', (Join-Path $resumeRoot 'plan.json')
    '-ReleaseCandidate', $releaseCandidate
    '-SourceRunId', ([string] $inventory.source.runId)
    '-SourceRunAttempt', ([string] $inventory.source.runAttempt)
    '-Environment', [string] $inventory.environment
    '-Destination', [string] $inventory.destination
    '-OwnerAuthorizationId', $authorizationId
    '-JournalPath', $journal
    '-ReconcileScript', $stubPath
    '-DotnetPath', (Join-Path $WorkRoot 'dotnet-noop.cmd')
    '-MaxVisibilityWaitMinutes', '0'
    '-ReportRoot', (Join-Path $resumeRoot 'report')
)
'@echo off' + "`n" + 'exit /b 0' | Set-Content -LiteralPath (Join-Path $WorkRoot 'dotnet-noop.cmd') -Encoding ascii
$resumeStdout = Join-Path $resumeRoot 'resume.stdout.txt'
$resumeStderr = Join-Path $resumeRoot 'resume.stderr.txt'
$env:R4_TEST_STATE_PATH = $state
$env:R4_TEST_CURRENT_ORDER = '1'
$resumeProcess = Start-Process -FilePath (Join-Path $PSHOME 'powershell.exe') -ArgumentList $resumeArgs -NoNewWindow -Wait -PassThru -RedirectStandardOutput $resumeStdout -RedirectStandardError $resumeStderr
$resumeOut = if (Test-Path -LiteralPath $resumeStdout) { [string] (Get-Content -Raw -LiteralPath $resumeStdout) } else { '' }
Add-Control 'resume-entry-point-returns-pending-state' ($resumeProcess.ExitCode -eq 2 -and $resumeOut -match 'RESUME_PUBLICATION_ORDER=1 PENDING=DogwoodSharp\.0\.1\.0-preview\.1\.nupkg') "exit=$($resumeProcess.ExitCode)"

# 12. Owner-authorized manual-gate resolution is append-only and verifies the
# publicly visible operation without adding a transport attempt.
$gateRoot = Join-Path $WorkRoot 'manual-gate-resolution'
if (Test-Path -LiteralPath $gateRoot) { Remove-Item -LiteralPath $gateRoot -Recurse -Force }
New-Item -ItemType Directory -Force -Path $gateRoot | Out-Null
$gateJournal = Join-Path $gateRoot 'journal.jsonl'
New-Journal $gateJournal 1 @('attempt-initiated', 'upload-accepted', 'manual-reconciliation-required')
$gateState = Join-Path $gateRoot 'state.json'
Write-JsonFile $gateState ([ordered]@{ calls = 0; states = @(@{ status = 'published-matching'; action = 'skip'; httpStatus = 200 }) })
$gatePlan = Join-Path $gateRoot 'plan.json'
$gateAuth = Join-Path $gateRoot 'authorization.json'
New-TestPlan $gatePlan
New-TestAuthorization $gateAuth
$gateStdout = Join-Path $gateRoot 'resolve.stdout.txt'
$gateStderr = Join-Path $gateRoot 'resolve.stderr.txt'
$gateResolveArgs = @(
    '-NoProfile', '-File', (Join-Path $RepositoryRoot 'scripts/publication/Resolve-PublicationManualGate.ps1'),
    '-Order', '1',
    '-InventoryPath', $inventoryPath,
    '-ArtifactDirectory', $artifacts,
    '-AuthorizationPath', $gateAuth,
    '-PlanPath', $gatePlan,
    '-ReleaseCandidate', $releaseCandidate,
    '-SourceRunId', ([string] $inventory.source.runId),
    '-SourceRunAttempt', ([string] $inventory.source.runAttempt),
    '-Environment', [string] $inventory.environment,
    '-Destination', [string] $inventory.destination,
    '-OwnerAuthorizationId', $authorizationId,
    '-JournalPath', $gateJournal,
    '-ReconcileScript', $stubPath,
    '-SignatureVerification', 'None',
    '-ReportDirectory', (Join-Path $gateRoot 'report'),
    '-SkipPlanChecks'
)
$env:R4_TEST_STATE_PATH = $gateState
$env:R4_TEST_CURRENT_ORDER = '1'
$gateProcess = Start-Process -FilePath (Join-Path $PSHOME 'powershell.exe') -ArgumentList $gateResolveArgs -NoNewWindow -Wait -PassThru -RedirectStandardOutput $gateStdout -RedirectStandardError $gateStderr
$gateOut = if (Test-Path -LiteralPath $gateStdout) { [string] (Get-Content -Raw -LiteralPath $gateStdout) } else { '' }
$gateErr = if (Test-Path -LiteralPath $gateStderr) { [string] (Get-Content -Raw -LiteralPath $gateStderr) } else { '' }
. (Join-Path $RepositoryRoot 'scripts/publication/PublicationState.ps1')
$gateStore = New-PublicationJournalStore -Path $gateJournal
$gateParsedJournal = Read-PublicationJournal $gateStore
$gateStateAfter = Get-PublicationOperationJournalState $gateParsedJournal 'DogwoodSharp.0.1.0-preview.1.nupkg'
$gateEvents = @($gateParsedJournal.records | Where-Object { [string] $_.record.operationFile -ceq 'DogwoodSharp.0.1.0-preview.1.nupkg' } | ForEach-Object { [string] $_.record.event })
$gateResolved = @($gateEvents | Where-Object { $_ -ceq 'manual-reconciliation-resolved' }).Count -gt 0
$gateVerified = [bool] $gateStateAfter.verified
$gateManualAfter = [bool] $gateStateAfter.manual
$gateAttemptCount = @($gateEvents | Where-Object { $_ -ceq 'attempt-initiated' }).Count
$gateAcceptedCount = @($gateEvents | Where-Object { $_ -ceq 'upload-accepted' }).Count
$gateResume = Invoke-TestOperation -Order 1 -JournalPath $gateJournal -StubPath $stubPath -StatePath $gateState -Name 'manual-gate-resume-after-resolution'
Add-Control 'owner-authorized-manual-gate-resolution-is-append-only-and-durasble' (
        $gateProcess.ExitCode -eq 0 -and
        ($gateOut -match 'PUBLICATION_MANUAL_GATE_RESOLVED') -and
        $gateResolved -and $gateVerified -and (-not $gateManualAfter) -and
        $gateAttemptCount -eq 1 -and $gateAcceptedCount -eq 1 -and
        ($gateResume.exitCode -eq 0 -and $gateResume.transportCount -eq 0)
    ) "resolveExit=$($gateProcess.ExitCode) events=$($gateEvents -join '/') resumeExit=$($gateResume.exitCode) transport=$($gateResume.transportCount)"

$summary = [ordered]@{
    schemaVersion = 1
    total = $script:controlCount
    passed = $script:controlPassed
    failed = ($script:controlCount - $script:controlPassed)
    controls = $results
}
Write-JsonFile $OutputPath $summary
[System.IO.File]::WriteAllText($LogPath, ($script:log.ToString() -replace "`r`n", "`n") + "`n", (New-Object System.Text.UTF8Encoding($false)))
Write-Host ("PUBLICATION_RESUME_CONTROLS total=$($summary.total) passed=$($summary.passed) failed=$($summary.failed)")
if ($summary.failed -ne 0) { exit 1 }