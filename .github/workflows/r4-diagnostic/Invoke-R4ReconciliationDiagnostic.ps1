param(
    [string] $RepositoryRoot = '',
    [ValidateSet('rejected', 'corrected')] [string] $Mode = 'rejected'
)

$ErrorActionPreference = 'Continue'
Set-StrictMode -Version Latest

$workspace = if ([string]::IsNullOrWhiteSpace($RepositoryRoot)) { (Get-Location).Path } else { (Resolve-Path $RepositoryRoot).Path }
$transportBlocker = Join-Path $workspace '.github/workflows/r4-diagnostic/transport-blocker.sh'
$reconcileLogger = Join-Path $workspace '.github/workflows/r4-diagnostic/R4ReconcileLogger.ps1'
$realReconcile = Join-Path $workspace 'scripts/publication/Reconcile-Publication.ps1'
$inventoryPath = Join-Path $workspace 'docs/reviews/dogwood-sharp-pub-prep-01/publication-inventory.json'
$artifactDirectory = Join-Path $workspace 'docs/reviews/dogwood-sharp-pub-prep-01/artifacts'
$authorizationPath = Join-Path $workspace 'docs/reviews/dogwood-sharp-pub-prep-01/OWNER-AUTHORIZATION-PUBLICATION.json'
$transportMarker = Join-Path $env:RUNNER_TEMP 'r4-transport-attempt.log'
$reconcileLog = Join-Path $env:RUNNER_TEMP 'r4-reconcile-arguments.jsonl'

Remove-Item -LiteralPath $transportMarker -Force -ErrorAction SilentlyContinue
Remove-Item -LiteralPath $reconcileLog -Force -ErrorAction SilentlyContinue
if ($env:GH_TOKEN -and -not $env:GITHUB_TOKEN) {
    $env:GITHUB_TOKEN = $env:GH_TOKEN
}

& chmod +x $transportBlocker
$env:R4_REAL_RECONCILE = $realReconcile

Write-Host "Runner OS: $($PSVersionTable.OS)"
Write-Host "PowerShell Edition: $($PSVersionTable.PSEdition)"
Write-Host "PowerShell Version: $($PSVersionTable.PSVersion)"
Write-Host "Working directory: $(Get-Location)"
Write-Host "Diagnostic mode: $Mode"

$probeScript = Join-Path $env:RUNNER_TEMP 'r4-argument-probe.ps1'
[System.IO.File]::WriteAllText($probeScript, '$args | ConvertTo-Json -Compress', (New-Object System.Text.UTF8Encoding($false)))

foreach ($probeMode in @('command-expression', 'file-script')) {
    $outPath = Join-Path $env:RUNNER_TEMP "r4-argument-probe-$probeMode.log"
    $errPath = Join-Path $env:RUNNER_TEMP "r4-argument-probe-$probeMode.err"
    Remove-Item -LiteralPath $outPath, $errPath -Force -ErrorAction SilentlyContinue
    if ($probeMode -eq 'command-expression') {
        $probeArguments = @('-NoProfile', '-Command', '$args | ConvertTo-Json -Compress', '-JournalPath', '', '-Sentinel', 'non-empty-sentinel')
    }
    else {
        $probeArguments = @('-NoProfile', '-File', $probeScript, '-JournalPath', '', '-Sentinel', 'non-empty-sentinel')
    }
    $probe = Start-Process -FilePath 'pwsh' -ArgumentList $probeArguments -NoNewWindow -Wait -PassThru -RedirectStandardOutput $outPath -RedirectStandardError $errPath
    $stdout = if (Test-Path -LiteralPath $outPath) { Get-Content -Raw -LiteralPath $outPath } else { '' }
    $stderr = if (Test-Path -LiteralPath $errPath) { Get-Content -Raw -LiteralPath $errPath } else { '' }
    Write-Host "--- $probeMode argument probe ---"
    Write-Host "exit code: $($probe.ExitCode)"
    Write-Host "stdout: $stdout"
    Write-Host "stderr: $stderr"
}

function Invoke-Operation {
    param(
        [hashtable] $OperationParameters
    )
    $argumentList = @(
        '-NoProfile'
        '-File', (Join-Path $workspace 'scripts/publication/Invoke-PublicationOperation.ps1')
        '-Order', '1'
        '-InventoryPath', $inventoryPath
        '-ArtifactDirectory', $artifactDirectory
        '-AuthorizationPath', $authorizationPath
        '-PlanPath', $env:R4_PLAN_PATH
        '-ReleaseCandidate', '58b0a3332391d85cdf19fd7b794d79516d2ecdfe'
        '-SourceRunId', '46053558029'
        '-SourceRunAttempt', '1'
        '-Environment', 'nuget-publication'
        '-Destination', 'https://api.nuget.org/v3/index.json'
        '-OwnerAuthorizationId', 'DOGWOOD-SHARP-PUB-PREP-01-PUBLICATION-1'
        '-SignatureVerification', 'DotnetVerify'
        '-PollAttempts', '1'
        '-PollDelaySeconds', '0'
        '-DotnetPath', $OperationParameters.DotnetPath
        '-ReconcileScript', $OperationParameters.ReconcileScript
        '-ReportDirectory', $OperationParameters.ReportDirectory
        '-RequireRepositorySignature'
    )
    foreach ($key in @('JournalPath', 'JournalRepository', 'JournalBranch', 'JournalGitHubPath', 'JournalRefBaseSha')) {
        if ($OperationParameters.ContainsKey($key) -and -not [string]::IsNullOrWhiteSpace($OperationParameters[$key])) {
            $argumentList += @("-$key", $OperationParameters[$key])
        }
    }
    $stdoutPath = Join-Path $OperationParameters.ReportDirectory 'operation.stdout.txt'
    $stderrPath = Join-Path $OperationParameters.ReportDirectory 'operation.stderr.txt'
    $process = Start-Process -FilePath 'pwsh' -ArgumentList $argumentList -NoNewWindow -Wait -PassThru -RedirectStandardOutput $stdoutPath -RedirectStandardError $stderrPath
    $stdout = if (Test-Path -LiteralPath $stdoutPath) { Get-Content -Raw -LiteralPath $stdoutPath } else { '' }
    $stderr = if (Test-Path -LiteralPath $stderrPath) { Get-Content -Raw -LiteralPath $stderrPath } else { '' }
    return [pscustomobject]@{ process = $process; stdout = $stdout; stderr = $stderr; reportRoot = $OperationParameters.ReportDirectory }
}

function Show-OperationResult {
    param([pscustomobject] $Result)
    Write-Host "Operation exit code: $($Result.process.ExitCode)"
    Write-Host "Operation stdout:"
    Write-Host $Result.stdout
    Write-Host "Operation stderr:"
    Write-Host $Result.stderr
    Write-Host "Report root contents:"
    Get-ChildItem -LiteralPath $Result.reportRoot -Force | Format-Table -AutoSize | Out-String -Width 200
    foreach ($file in @('reconcile.stdout.txt', 'reconcile.stderr.txt')) {
        $path = Join-Path $Result.reportRoot $file
        if (Test-Path -LiteralPath $path) {
            Write-Host "--- $file ---"
            Get-Content -Raw -LiteralPath $path
        }
    }
    foreach ($report in @(Get-ChildItem -LiteralPath $Result.reportRoot -Filter 'reconcile-*.json' -File)) {
        Write-Host "--- $($report.Name) ---"
        Get-Content -Raw -LiteralPath $report.FullName
    }
}

function Get-LastChildInvocation {
    if (-not (Test-Path -LiteralPath $reconcileLog)) { return $null }
    $lines = @(Get-Content -LiteralPath $reconcileLog | Where-Object { $_.Trim().Length -gt 0 })
    if ($lines.Count -eq 0) { return $null }
    return ($lines[-1] | ConvertFrom-Json)
}

$reportRoot = Join-Path $env:RUNNER_TEMP ("r4-operation-report-{0}" -f ([Guid]::NewGuid().ToString('N')))
New-Item -ItemType Directory -Force -Path $reportRoot | Out-Null

$productionResult = Invoke-Operation -OperationParameters @{
    ReportDirectory = $reportRoot
    DotnetPath = $transportBlocker
    ReconcileScript = $reconcileLogger
    JournalRepository = 'jenolaszlo-sketch/dogwood-sharp'
    JournalBranch = 'publication-state'
    JournalGitHubPath = 'publication-state/journal.jsonl'
    JournalRefBaseSha = '147e610cad0cf439cacd18f8a77be735cd43a2b6'
}
Show-OperationResult $productionResult

$childInvocation = Get-LastChildInvocation
if ($childInvocation) {
    Write-Host "--- exact child reconciliation invocation ---"
    Write-Host ($childInvocation | ConvertTo-Json -Depth 12)
}
else {
    Write-Host 'Reconcile argument logger was not invoked.'
}

if ($Mode -eq 'rejected') {
    if ($productionResult.process.ExitCode -ne 1) { throw "Expected the rejected production boundary to exit 1." }
    if ($productionResult.stderr -notmatch 'Reconciliation did not return a state') { throw 'Rejected mode did not observe the original reconciliation failure.' }
    if (-not $childInvocation) { throw 'Reconciliation was not invoked in rejected mode.' }
    if ($childInvocation.boundParameters.InventoryPath) { throw 'Rejected mode unexpectedly bound InventoryPath.' }
    if (Test-Path -LiteralPath $transportMarker) {
        Get-Content -Raw -LiteralPath $transportMarker
        throw 'Package or symbol transport was attempted in rejected mode.'
    }
    Write-Host 'TRANSPORT_ATTEMPT=ABSENT'
    return
}

if ($productionResult.stderr -match 'Reconciliation did not return a state') {
    throw 'Corrected mode still observed the original reconciliation report failure.'
}
if (-not $childInvocation) { throw 'Corrected production path did not invoke reconciliation.' }
if ($childInvocation.unboundArguments -contains '-JournalPath') { throw 'Corrected production path unexpectedly passed -JournalPath.' }
foreach ($required in @('InventoryPath', 'ArtifactDirectory', 'OutputPath', 'AuthorizationId', 'JournalRepository', 'JournalBranch', 'JournalGitHubPath')) {
    $requiredIndex = [array]::IndexOf([array]$childInvocation.unboundArguments, "-$required")
    if ($requiredIndex -lt 0 -or $requiredIndex + 1 -ge $childInvocation.unboundArguments.Count) {
        throw "Corrected production path did not pass $required."
    }
}
if ($productionResult.stderr -notmatch 'PUBLICATION_JOURNAL_REFUSED' -and $productionResult.stderr -notmatch 'HTTP 403') {
    throw 'Corrected production path did not reach the expected durable-journal authorization boundary.'
}
if (Test-Path -LiteralPath $transportMarker) {
    Get-Content -Raw -LiteralPath $transportMarker
    throw 'Package or symbol transport was attempted in production path.'
}

$productionReports = @(Get-ChildItem -LiteralPath $reportRoot -Filter 'reconcile-*.json' -File)
if ($productionReports.Count -eq 0) { throw 'Corrected production path did not produce a reconciliation report.' }
$productionReport = Get-Content -Raw -LiteralPath ($productionReports[0].FullName) | ConvertFrom-Json
$productionRow = @(@($productionReport.packages) + @($productionReport.symbols) | Where-Object { $_.file -ceq 'DogwoodSharp.0.1.0-preview.1.nupkg' })[0]
if (-not $productionRow) { throw 'Corrected production report has no DogwoodSharp package row.' }
if ([string] $productionRow.status -cne 'not-previously-attempted-and-absent') { throw "Corrected production report row status is $($productionRow.status)." }
Write-Host 'PRODUCTION_REPORT_ROW=CONSUMED'
Write-Host 'TRANSPORT_ATTEMPT=ABSENT'

Remove-Item -LiteralPath $transportMarker -Force -ErrorAction SilentlyContinue
Remove-Item -LiteralPath $reconcileLog -Force -ErrorAction SilentlyContinue

$localJournal = Join-Path $env:RUNNER_TEMP 'r4-local-publication-journal.jsonl'
Remove-Item -LiteralPath $localJournal -Force -ErrorAction SilentlyContinue
$localReportRoot = Join-Path $env:RUNNER_TEMP ("r4-local-operation-report-{0}" -f ([Guid]::NewGuid().ToString('N')))
New-Item -ItemType Directory -Force -Path $localReportRoot | Out-Null

$initArgs = @(
    '-NoProfile'
    '-File', (Join-Path $workspace 'scripts/publication/Initialize-PublicationJournal.ps1')
    '-InventoryPath', $inventoryPath
    '-AuthorizationPath', $authorizationPath
    '-PlanPath', $env:R4_PLAN_PATH
    '-ReleaseCandidate', '58b0a3332391d85cdf19fd7b794d79516d2ecdfe'
    '-SourceRunId', '46053558029'
    '-SourceRunAttempt', '1'
    '-Environment', 'nuget-publication'
    '-Destination', 'https://api.nuget.org/v3/index.json'
    '-OwnerAuthorizationId', 'DOGWOOD-SHARP-PUB-PREP-01-PUBLICATION-1'
    '-JournalPath', $localJournal
)
$init = Start-Process -FilePath 'pwsh' -ArgumentList $initArgs -NoNewWindow -Wait -PassThru -RedirectStandardOutput (Join-Path $localReportRoot 'init.stdout.txt') -RedirectStandardError (Join-Path $localReportRoot 'init.stderr.txt')
Write-Host "Local journal initialization exit code: $($init.ExitCode)"
if ($init.ExitCode -ne 0) {
    Get-Content -Raw -LiteralPath (Join-Path $localReportRoot 'init.stderr.txt')
    throw 'Local diagnostic journal initialization failed.'
}

$localResult = Invoke-Operation -OperationParameters @{
    ReportDirectory = $localReportRoot
    DotnetPath = $transportBlocker
    ReconcileScript = $reconcileLogger
    JournalPath = $localJournal
}
Show-OperationResult $localResult

$localChildInvocation = Get-LastChildInvocation
if ($localChildInvocation) {
    Write-Host "--- local boundary child reconciliation invocation ---"
    Write-Host ($localChildInvocation | ConvertTo-Json -Depth 12)
}

if (-not (Test-Path -LiteralPath $transportMarker)) {
    throw 'Local legitimate-publication boundary did not reach transport.'
}
$transportMarkerText = Get-Content -Raw -LiteralPath $transportMarker
if ($transportMarkerText -notmatch 'nuget push' -or $transportMarkerText -notmatch [regex]::Escape('DogwoodSharp.0.1.0-preview.1.nupkg')) {
    throw "Unexpected transport blocker invocation: $transportMarkerText"
}
Write-Host "Transport blocker invocation:"
Write-Host $transportMarkerText
Write-Host 'TRANSPORT_BOUNDARY=REACHED'