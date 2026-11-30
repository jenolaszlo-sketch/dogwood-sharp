param(
    [string] $RepositoryRoot = ''
)

$ErrorActionPreference = 'Continue'
Set-StrictMode -Version Latest

$workspace = if ([string]::IsNullOrWhiteSpace($RepositoryRoot)) { (Get-Location).Path } else { (Resolve-Path $RepositoryRoot).Path }
$transportBlocker = Join-Path $workspace '.github/workflows/r4-diagnostic/transport-blocker.sh'
$reconcileLogger = Join-Path $workspace '.github/workflows/r4-diagnostic/R4ReconcileLogger.ps1'
$realReconcile = Join-Path $workspace 'scripts/publication/Reconcile-Publication.ps1'
$transportMarker = Join-Path $env:RUNNER_TEMP 'r4-transport-attempt.log'
$reconcileLog = Join-Path $env:RUNNER_TEMP 'r4-reconcile-arguments.jsonl'

Remove-Item -LiteralPath $transportMarker -Force -ErrorAction SilentlyContinue
Remove-Item -LiteralPath $reconcileLog -Force -ErrorAction SilentlyContinue

if ($env:GH_TOKEN -and -not $env:GITHUB_TOKEN) {
    $env:GITHUB_TOKEN = $env:GH_TOKEN
}

& chmod +x $transportBlocker

Write-Host "Runner OS: $($PSVersionTable.OS)"
Write-Host "PowerShell Edition: $($PSVersionTable.PSEdition)"
Write-Host "PowerShell Version: $($PSVersionTable.PSVersion)"
Write-Host "Working directory: $(Get-Location)"
Write-Host "Transport blocker: $transportBlocker"
Write-Host "Reconcile argument logger: $reconcileLogger"

$probeScript = Join-Path $env:RUNNER_TEMP 'r4-argument-probe.ps1'
[System.IO.File]::WriteAllText($probeScript, '$args | ConvertTo-Json -Compress', (New-Object System.Text.UTF8Encoding($false)))

$results = [ordered]@{}
foreach ($mode in @('command-expression', 'file-script')) {
    $outPath = Join-Path $env:RUNNER_TEMP "r4-argument-probe-$mode.log"
    $errPath = Join-Path $env:RUNNER_TEMP "r4-argument-probe-$mode.err"
    Remove-Item -LiteralPath $outPath, $errPath -Force -ErrorAction SilentlyContinue

    if ($mode -eq 'command-expression') {
        $probeArguments = @(
            '-NoProfile'
            '-Command', '$args | ConvertTo-Json -Compress'
            '-JournalPath', ''
            '-Sentinel', 'non-empty-sentinel'
        )
    }
    else {
        $probeArguments = @(
            '-NoProfile'
            '-File', $probeScript
            '-JournalPath', ''
            '-Sentinel', 'non-empty-sentinel'
        )
    }

    $probe = Start-Process -FilePath 'pwsh' -ArgumentList $probeArguments `
        -NoNewWindow -Wait -PassThru `
        -RedirectStandardOutput $outPath `
        -RedirectStandardError $errPath
    $stdout = if (Test-Path -LiteralPath $outPath) { Get-Content -Raw -LiteralPath $outPath } else { '' }
    $stderr = if (Test-Path -LiteralPath $errPath) { Get-Content -Raw -LiteralPath $errPath } else { '' }
    $results[$mode] = [ordered]@{ exitCode = $probe.ExitCode; stdout = $stdout; stderr = $stderr }

    Write-Host "--- $mode argument probe ---"
    Write-Host "exit code: $($probe.ExitCode)"
    Write-Host "stdout: $stdout"
    Write-Host "stderr: $stderr"
}

$emptyArgumentPreserved = $false
foreach ($mode in $results.Keys) {
    if ($results[$mode].stdout -notmatch '"non-empty-sentinel"') {
        throw "$mode probe did not preserve the sentinel argument."
    }
    if ($results[$mode].stdout -match '\[\s*"-JournalPath",\s*""') {
        $emptyArgumentPreserved = $true
    }
}
Write-Host ('ARGUMENT_PROBE=' + $(if ($emptyArgumentPreserved) { 'EMPTY_ARGUMENT_PRESERVED' } else { 'EMPTY_ARGUMENT_LOST' }))

$reportRoot = Join-Path $env:RUNNER_TEMP ("r4-operation-report-{0}" -f ([Guid]::NewGuid().ToString('N')))
New-Item -ItemType Directory -Force -Path $reportRoot | Out-Null
$operationLog = Join-Path $reportRoot 'operation.stdout.txt'
$operationErr = Join-Path $reportRoot 'operation.stderr.txt'

$operationArguments = @(
    '-NoProfile'
    '-File', (Join-Path $workspace 'scripts/publication/Invoke-PublicationOperation.ps1')
    '-Order', '1'
    '-InventoryPath', (Join-Path $workspace 'docs/reviews/dogwood-sharp-pub-prep-01/publication-inventory.json')
    '-ArtifactDirectory', (Join-Path $workspace 'docs/reviews/dogwood-sharp-pub-prep-01/artifacts')
    '-AuthorizationPath', (Join-Path $workspace 'docs/reviews/dogwood-sharp-pub-prep-01/OWNER-AUTHORIZATION-PUBLICATION.json')
    '-PlanPath', $env:R4_PLAN_PATH
    '-ReleaseCandidate', '58b0a3332391d85cdf19fd7b794d79516d2ecdfe'
    '-SourceRunId', '46053558029'
    '-SourceRunAttempt', '1'
    '-Environment', 'nuget-publication'
    '-Destination', 'https://api.nuget.org/v3/index.json'
    '-OwnerAuthorizationId', 'DOGWOOD-SHARP-PUB-PREP-01-PUBLICATION-1'
    '-JournalRepository', 'jenolaszlo-sketch/dogwood-sharp'
    '-JournalBranch', 'publication-state'
    '-JournalGitHubPath', 'publication-state/journal.jsonl'
    '-JournalRefBaseSha', '147e610cad0cf439cacd18f8a77be735cd43a2b6'
    '-SignatureVerification', 'DotnetVerify'
    '-PollAttempts', '1'
    '-PollDelaySeconds', '0'
    '-DotnetPath', $transportBlocker
    '-ReconcileScript', $reconcileLogger
    '-ReportDirectory', $reportRoot
    '-RequireRepositorySignature'
)

$env:R4_REAL_RECONCILE = $realReconcile
$operation = Start-Process -FilePath 'pwsh' -ArgumentList $operationArguments `
    -NoNewWindow -Wait -PassThru `
    -RedirectStandardOutput $operationLog `
    -RedirectStandardError $operationErr

Write-Host "Operation exit code: $($operation.ExitCode)"
Write-Host "Operation stdout:"
Get-Content -Raw -LiteralPath $operationLog
Write-Host "Operation stderr:"
Get-Content -Raw -LiteralPath $operationErr

Write-Host "Report root contents:"
Get-ChildItem -LiteralPath $reportRoot -Force | Format-Table -AutoSize | Out-String -Width 200

foreach ($file in @('reconcile.stdout.txt', 'reconcile.stderr.txt')) {
    $path = Join-Path $reportRoot $file
    if (Test-Path -LiteralPath $path) {
        Write-Host "--- $file ---"
        Get-Content -Raw -LiteralPath $path
    }
}

foreach ($report in @(Get-ChildItem -LiteralPath $reportRoot -Filter 'reconcile-*.json' -File)) {
    Write-Host "--- $($report.Name) ---"
    Get-Content -Raw -LiteralPath $report.FullName
}

if (Test-Path -LiteralPath $reconcileLog) {
    Write-Host "--- exact child reconciliation invocation ---"
    Get-Content -Raw -LiteralPath $reconcileLog
}
else {
    Write-Host "Reconcile argument logger was not invoked."
}

if (Test-Path -LiteralPath $transportMarker) {
    Write-Host "Transport marker contents:"
    Get-Content -Raw -LiteralPath $transportMarker
    throw 'Package or symbol transport was attempted.'
}
Write-Host 'TRANSPORT_ATTEMPT=ABSENT'

if ($operation.ExitCode -ne 1) {
    throw "Expected the rejected production boundary to exit 1."
}
if (-not (Test-Path -LiteralPath $reconcileLog)) {
    throw 'Reconciliation was not invoked.'
}