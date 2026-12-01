[CmdletBinding()]
param(
    [int[]] $Orders = @(1, 2, 3, 4),
    [Parameter(Mandatory)] [string] $InventoryPath,
    [Parameter(Mandatory)] [string] $ArtifactDirectory,
    [Parameter(Mandatory)] [string] $AuthorizationPath,
    [Parameter(Mandatory)] [string] $PlanPath,
    [Parameter(Mandatory)] [string] $ReleaseCandidate,
    [Parameter(Mandatory)] [string] $SourceRunId,
    [Parameter(Mandatory)] [string] $SourceRunAttempt,
    [Parameter(Mandatory)] [string] $Environment,
    [Parameter(Mandatory)] [string] $Destination,
    [Parameter(Mandatory)] [string] $OwnerAuthorizationId,
    [string] $JournalPath,
    [string] $JournalRepository,
    [string] $JournalBranch,
    [string] $JournalGitHubPath,
    [string] $JournalRefBaseSha,
    [string] $FlatContainerBaseUrl = 'https://api.nuget.org/v3-flatcontainer',
    [string] $SymbolServerBaseUrl = 'https://symbols.nuget.org/download/symbols',
    [ValidateSet('None', 'Structural', 'DotnetVerify')] [string] $SignatureVerification = 'DotnetVerify',
    [switch] $RequireRepositorySignature,
    [string] $DotnetPath = 'dotnet',
    [string] $ReconcileScript,
    [string] $OfflineFeedDirectory,
    [int] $InitialPollIntervalSeconds = 30,
    [int] $MaxPollIntervalSeconds = 120,
    [int] $MaxVisibilityWaitMinutes = 20,
    [int] $AcceptanceEscalationMinutes = 60,
    [string] $ReportRoot
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem

$invokeScript = Join-Path $PSScriptRoot 'Invoke-PublicationOperation.ps1'
$powershellPath = if ($env:OS -eq 'Windows_NT') { Join-Path $PSHOME 'powershell.exe' } else { 'pwsh' }
if (!$ReportRoot) {
    $base = if ($env:RUNNER_TEMP) { $env:RUNNER_TEMP } elseif ($env:TEMP) { $env:TEMP } else { [System.IO.Path]::GetTempPath() }
    $ReportRoot = Join-Path $base ('dogwoodsharp-resume-' + [Guid]::NewGuid().ToString('N'))
}
New-Item -ItemType Directory -Force -Path $ReportRoot | Out-Null

$inventory = Get-Content -Raw -LiteralPath $InventoryPath | ConvertFrom-Json
$hasFailure = $false
$hasPending = $false

foreach ($order in $Orders) {
    $operation = @($inventory.packages | Where-Object { [int] $_.order -eq [int] $order })
    if ($operation.Count -ne 1) { throw "No unique publication operation for order $order." }
    $operation = $operation[0]
    $artifactPath = Join-Path $ArtifactDirectory $operation.file
    if (!(Test-Path -LiteralPath $artifactPath -PathType Leaf)) { throw "Recovered artifact is missing: $($operation.file)" }
    $artifactHash = (Get-FileHash -LiteralPath $artifactPath -Algorithm SHA256).Hash.ToLowerInvariant()
    if ($artifactHash -cne [string] $operation.sha256) { throw "Recovered artifact hash mismatch: $($operation.file)" }

    $operationReport = Join-Path $ReportRoot ("order-$order")
    New-Item -ItemType Directory -Force -Path $operationReport | Out-Null
    $stdoutPath = Join-Path $operationReport 'operation.stdout.txt'
    $stderrPath = Join-Path $operationReport 'operation.stderr.txt'

    $arguments = @(
        '-NoProfile'
        '-File', $invokeScript
        '-Order', ([string] $order)
        '-InventoryPath', $InventoryPath
        '-ArtifactDirectory', $ArtifactDirectory
        '-AuthorizationPath', $AuthorizationPath
        '-PlanPath', $PlanPath
        '-ReleaseCandidate', $ReleaseCandidate
        '-SourceRunId', $SourceRunId
        '-SourceRunAttempt', $SourceRunAttempt
        '-Environment', $Environment
        '-Destination', $Destination
        '-OwnerAuthorizationId', $OwnerAuthorizationId
        '-SignatureVerification', $SignatureVerification
        '-DotnetPath', $DotnetPath
        '-ReportDirectory', $operationReport
        '-InitialPollIntervalSeconds', ([string] $InitialPollIntervalSeconds)
        '-MaxPollIntervalSeconds', ([string] $MaxPollIntervalSeconds)
        '-MaxVisibilityWaitMinutes', ([string] $MaxVisibilityWaitMinutes)
        '-AcceptanceEscalationMinutes', ([string] $AcceptanceEscalationMinutes)
    )
    if (![string]::IsNullOrWhiteSpace($JournalPath)) { $arguments += @('-JournalPath', $JournalPath) }
    if (![string]::IsNullOrWhiteSpace($OfflineFeedDirectory)) { $arguments += @('-OfflineFeedDirectory', $OfflineFeedDirectory) }
    if (![string]::IsNullOrWhiteSpace($ReconcileScript)) { $arguments += @('-ReconcileScript', $ReconcileScript) }
    if (![string]::IsNullOrWhiteSpace($JournalRepository)) {
        $arguments += @('-JournalRepository', $JournalRepository, '-JournalBranch', $JournalBranch, '-JournalGitHubPath', $JournalGitHubPath, '-JournalRefBaseSha', $JournalRefBaseSha)
    }
    if ($RequireRepositorySignature) { $arguments += '-RequireRepositorySignature' }

    Write-Host "RESUME_PUBLICATION_ORDER=$order FILE=$($operation.file)"
    $process = Start-Process -FilePath $powershellPath -ArgumentList $arguments -NoNewWindow -Wait -PassThru -RedirectStandardOutput $stdoutPath -RedirectStandardError $stderrPath
    $exitCode = if ($null -ne $process) { $process.ExitCode } elseif ($LASTEXITCODE -ne $null) { $LASTEXITCODE } else { 1 }
    $stdout = if (Test-Path -LiteralPath $stdoutPath) { [string] (Get-Content -Raw -LiteralPath $stdoutPath) } else { '' }
    $stderr = if (Test-Path -LiteralPath $stderrPath) { [string] (Get-Content -Raw -LiteralPath $stderrPath) } else { '' }
    if ($null -eq $stdout) { $stdout = '' }
    if ($null -eq $stderr) { $stderr = '' }
    Write-Host $stdout
    if ($stderr.Trim().Length -gt 0) { Write-Host $stderr }

    if ($exitCode -eq 0) {
        Write-Host "RESUME_PUBLICATION_ORDER=$order VERIFIED=$($operation.file)"
        continue
    }
    if ($exitCode -eq 2) {
        $hasPending = $true
        Write-Host "RESUME_PUBLICATION_ORDER=$order PENDING=$($operation.file)"
        # A pending package blocks dependent operations. A pending symbol operation
        # does not block later independent authoritative operations.
        if ($operation.kind -ceq 'package') { break }
        continue
    }
    $hasFailure = $true
    Write-Host "RESUME_PUBLICATION_ORDER=$order FAILED=$($operation.file)"
    break
}

$summaries = @()
foreach ($dir in Get-ChildItem -LiteralPath $ReportRoot -Directory | Sort-Object Name) {
    $operationExit = $null
    $stderrText = if (Test-Path -LiteralPath (Join-Path $dir.FullName 'operation.stderr.txt')) { [string] (Get-Content -Raw -LiteralPath (Join-Path $dir.FullName 'operation.stderr.txt')) } else { '' }
    $summaries += [ordered]@{
        order = $dir.Name
        exitCode = $operationExit
        stderrFile = Join-Path $dir.FullName 'operation.stderr.txt'
        stdoutFile = Join-Path $dir.FullName 'operation.stdout.txt'
        stderrPresent = ($null -ne $stderrText -and $stderrText.Trim().Length -gt 0)
    }
}
$summary = [ordered]@{
    schemaVersion = 1
    recordedAtUtc = [DateTime]::UtcNow.ToString('o')
    orders = @($Orders)
    reportRoot = $ReportRoot
    outcome = if ($hasFailure) { 'failure' } elseif ($hasPending) { 'pending' } else { 'verified' }
    operations = $summaries
}
$json = ($summary | ConvertTo-Json -Depth 6) + "`n"
[System.IO.File]::WriteAllText((Join-Path $ReportRoot 'resume-summary.json'), $json, (New-Object System.Text.UTF8Encoding($false)))

if ($hasFailure) { exit 1 }
if ($hasPending) { exit 2 }
exit 0