[CmdletBinding()]
param(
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
    [Parameter(Mandatory)] [int] $Order,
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
    [string] $ReportDirectory,
    [switch] $SkipPlanChecks
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem

if (!$ReconcileScript) { $ReconcileScript = Join-Path $PSScriptRoot 'Reconcile-Publication.ps1' }
if (!$ReportDirectory) { $ReportDirectory = Join-Path ([System.IO.Path]::GetTempPath()) ('dogwoodsharp-manual-gate-' + [Guid]::NewGuid().ToString('N')) }
New-Item -ItemType Directory -Force -Path $ReportDirectory | Out-Null

function Refuse([string] $Message) {
    [Console]::Error.WriteLine("PUBLICATION_MANUAL_GATE_REFUSED: $Message")
    exit 1
}
function Write-JsonAtomic([string] $Path, $Object) {
    $dir = Split-Path $Path -Parent
    if ($dir) { New-Item -ItemType Directory -Force -Path $dir | Out-Null }
    [System.IO.File]::WriteAllText($Path, (($Object | ConvertTo-Json -Depth 15) + "`n"), (New-Object System.Text.UTF8Encoding($false)))
}
function Get-RowProperty($Row, [string] $Name) {
    if ($null -eq $Row) { return $null }
    if ($null -eq $Row.PSObject.Properties[$Name]) { return $null }
    return $Row.$Name
}

. (Join-Path $PSScriptRoot 'PublicationState.ps1')

foreach ($item in @(
    @{ Path = $InventoryPath; Label = 'Publication inventory' },
    @{ Path = $AuthorizationPath; Label = 'Owner publication authorization' },
    @{ Path = $PlanPath; Label = 'Publication plan' }
)) {
    if (!(Test-Path -LiteralPath $item.Path -PathType Leaf)) { Refuse("$($item.Label) is missing.") }
}

$inventory = Get-Content -Raw -LiteralPath $InventoryPath | ConvertFrom-Json
$authorization = Get-Content -Raw -LiteralPath $AuthorizationPath | ConvertFrom-Json
$plan = Get-Content -Raw -LiteralPath $PlanPath | ConvertFrom-Json
$inventoryHash = (Get-FileHash -LiteralPath $InventoryPath -Algorithm SHA256).Hash.ToLowerInvariant()

if ([string] $authorization.inventorySha256 -cne $inventoryHash) { Refuse('Owner authorization is not bound to this inventory.') }
if ([string] $authorization.authorizationId -cne $OwnerAuthorizationId) { Refuse('Owner authorization ID does not match the invocation.') }
if ([string] $authorization.scope -cne 'publication' -or $authorization.publicationAuthorized -ne $true) { Refuse('Owner authorization does not authorize publication.') }
if ([string] $ReleaseCandidate -cne [string] $inventory.releaseCandidate.commit) { Refuse('Release-candidate identity mismatch.') }
if ([string] $SourceRunId -cne [string] $inventory.source.runId) { Refuse('Source run identity mismatch.') }
if ([string] $SourceRunAttempt -cne [string] $inventory.source.runAttempt) { Refuse('Source run attempt mismatch.') }
if ([string] $Environment -cne [string] $inventory.environment) { Refuse('Publication environment mismatch.') }
if ([string] $Destination -cne [string] $inventory.destination) { Refuse('Publication destination mismatch.') }

$resolution = $null
try { $resolution = $authorization.manualGateResolution } catch { $resolution = $null }
if ($null -eq $resolution -or $resolution.authorized -ne $true) { Refuse('Authorization does not permit manual-gate resolution.') }
$authorizedOperations = @($resolution.operations | ForEach-Object { [int] $_.order })
if ($authorizedOperations -notcontains $Order) { Refuse("Order $Order is not authorized for manual-gate resolution.") }
$operationResolution = @($resolution.operations | Where-Object { [int] $_.order -eq $Order })
if ($operationResolution.Count -ne 1) { Refuse("Order $Order is not uniquely authorized for manual-gate resolution.") }
$operationResolution = $operationResolution[0]
function Get-OptionalPropertyValue([object] $Object, [string] $Name) {
    if ($null -eq $Object) { return $null }
    $value = $Object | Select-Object -ExpandProperty $Name -ErrorAction SilentlyContinue
    return $value
}
$operationReason = [string] (Get-OptionalPropertyValue $resolution 'reason')
$resolutionReason = Get-OptionalPropertyValue $operationResolution 'reason'
if (![string]::IsNullOrWhiteSpace([string] $resolutionReason)) { $operationReason = [string] $resolutionReason }
$operationAuthorizedAt = [string] (Get-OptionalPropertyValue $resolution 'authorizedAt')
$resolutionAuthorizedAt = Get-OptionalPropertyValue $operationResolution 'authorizedAt'
if (![string]::IsNullOrWhiteSpace([string] $resolutionAuthorizedAt)) { $operationAuthorizedAt = [string] $resolutionAuthorizedAt }

if (!$SkipPlanChecks) {
    if ($plan.status -cne 'verified' -or [bool] $plan.dryRun -ne $false) { Refuse('Publication plan is not a verified live plan.') }
    if ([string] $plan.inventorySha256 -cne $inventoryHash) { Refuse('Publication plan is not bound to this inventory.') }
    if ([string] $plan.authorizationId -cne $OwnerAuthorizationId) { Refuse('Publication plan is not bound to this authorization.') }
    if ([string] $plan.releaseCandidate -cne $ReleaseCandidate) { Refuse('Publication plan release candidate mismatch.') }
    if ([bool] $plan.uploadPerformed -ne $false -or [bool] $plan.credentialsRequested -ne $false) { Refuse('Publication plan is not in the pre-publication state.') }
}

$operation = @($inventory.packages | Where-Object { [int] $_.order -eq $Order })
if ($operation.Count -ne 1) { Refuse("No unique publication operation for order $Order.") }
$operation = $operation[0]
$operationPath = Join-Path $ArtifactDirectory $operation.file
if (!(Test-Path -LiteralPath $operationPath -PathType Leaf)) { Refuse("Operation artifact is missing: $($operation.file)") }
if ((Get-FileHash -LiteralPath $operationPath -Algorithm SHA256).Hash.ToLowerInvariant() -cne [string] $operation.sha256 -or
    [int64] (Get-Item -LiteralPath $operationPath).Length -ne [int64] $operation.size) {
    Refuse("Operation artifact does not match the accepted inventory: $($operation.file)")
}

$store = New-PublicationJournalStore -Path $JournalPath -Repository $JournalRepository -Branch $JournalBranch -GitHubPath $JournalGitHubPath -RefBaseSha $JournalRefBaseSha
$journal = Read-PublicationJournal $store
$binding = [pscustomobject]@{
    inventoryId = [string] $inventory.inventoryId
    inventorySha256 = $inventoryHash
    authorizationId = $OwnerAuthorizationId
    releaseCandidate = [string] $inventory.releaseCandidate.commit
}
$bindingCheck = Test-PublicationJournalBinding $journal $binding
if (!$bindingCheck.valid) { Refuse("Durable publication journal is not usable: $($bindingCheck.error)") }
$priorState = Get-PublicationOperationJournalState $journal $operation.file

$reportPath = Join-Path $ReportDirectory ("reconcile-" + [Guid]::NewGuid().ToString('N') + '.json')
$reconcileArguments = @(
    '-NoProfile'
    '-File', $ReconcileScript
)
if (![string]::IsNullOrWhiteSpace($JournalPath)) { $reconcileArguments += @('-JournalPath', $JournalPath) }
if (![string]::IsNullOrWhiteSpace($OfflineFeedDirectory)) { $reconcileArguments += @('-OfflineFeedDirectory', $OfflineFeedDirectory) }
$reconcileArguments += @(
    '-InventoryPath', $InventoryPath
    '-ArtifactDirectory', $ArtifactDirectory
    '-OutputPath', $reportPath
    '-Destination', $Destination
    '-AuthorizationId', $OwnerAuthorizationId
    '-FlatContainerBaseUrl', $FlatContainerBaseUrl
    '-SymbolServerBaseUrl', $SymbolServerBaseUrl
    '-SignatureVerification', $SignatureVerification
    '-PollAttempts', '1'
    '-PollDelaySeconds', '0'
    '-DotnetPath', $DotnetPath
    '-OnlyOperationFile', $operation.file
)
if ($operation.kind -eq 'package') { $reconcileArguments += '-PackagesOnly' }
if ($JournalRepository) {
    $reconcileArguments += @('-JournalRepository', $JournalRepository, '-JournalBranch', $JournalBranch, '-JournalGitHubPath', $JournalGitHubPath, '-JournalRefBaseSha', $JournalRefBaseSha)
}
if ($RequireRepositorySignature) { $reconcileArguments += '-RequireRepositorySignature' }
$reconcileParameters = @{
    FilePath = (Get-Process -Id $PID).Path
    ArgumentList = $reconcileArguments
    NoNewWindow = $true
    Wait = $true
    PassThru = $true
    RedirectStandardOutput = (Join-Path $ReportDirectory 'reconcile.stdout.txt')
    RedirectStandardError = (Join-Path $ReportDirectory 'reconcile.stderr.txt')
}
if ($env:OS -eq 'Windows_NT') {
    $reconcileParameters['ArgumentList'] = @('-NoProfile', '-ExecutionPolicy', 'Bypass') + $reconcileArguments[1..($reconcileArguments.Count - 1)]
}
$reconcileProcess = Start-Process @reconcileParameters
$report = $null
if (Test-Path -LiteralPath $reportPath -PathType Leaf) { $report = Get-Content -Raw -LiteralPath $reportPath | ConvertFrom-Json }
$row = $null
if ($null -ne $report) { $row = @(@($report.packages) + @($report.symbols) | Where-Object { $_.file -ceq $operation.file })[0] }

$verifiedStatus = if ($operation.kind -eq 'package') { 'published-matching' } else { 'symbols-available-and-verified' }
if ($null -eq $row -or [string] $row.status -cne $verifiedStatus) {
    Refuse("Operation $Order is not publicly verified as $verifiedStatus; manual-gate resolution is not permitted.")
}

if (!$priorState.manual -and !$priorState.verified) {
    Refuse("Operation $Order does not carry a manual-reconciliation gate.")
}

$attemptId = "$($env:GITHUB_RUN_ID)-$($env:GITHUB_RUN_ATTEMPT)-$Order-$(Get-Date -Format 'yyyyMMddHHmmss')"
if ($priorState.manual) {
    Add-PublicationJournalRecord -Store $store -Binding $binding `
        -Event 'manual-reconciliation-resolved' -State 'manual-reconciliation-resolved' `
        -OperationOrder ([string] $operation.order) -OperationKind ([string] $operation.kind) `
        -OperationId ([string] $operation.id) -OperationVersion ([string] $operation.version) `
        -OperationFile ([string] $operation.file) -OperationSha256 ([string] $operation.sha256) `
        -OperationSize ([string] $operation.size) -AttemptId $attemptId `
        -Detail ([ordered]@{
            reason = $operationReason
            resolutionAuthorizedAt = $operationAuthorizedAt
            ownerAuthorizationId = [string] $OwnerAuthorizationId
            observedStatus = [string] $row.status
            publicSha256 = [string] (Get-RowProperty $row 'publicDownloadedSha256')
            payloadMatches = [bool] (Get-RowProperty $row 'payloadMatches')
            source = 'owner-authorized-append-only-manual-gate-resolution'
        }) | Out-Null
}

if (!$priorState.verified) {
    Add-PublicationJournalRecord -Store $store -Binding $binding `
        -Event $(if ($operation.kind -eq 'package') { 'published-verified' } else { 'symbols-verified' }) `
        -State $(if ($operation.kind -eq 'package') { 'published-and-verified-matching' } else { 'symbols-available-and-verified' }) `
        -OperationOrder ([string] $operation.order) -OperationKind ([string] $operation.kind) `
        -OperationId ([string] $operation.id) -OperationVersion ([string] $operation.version) `
        -OperationFile ([string] $operation.file) -OperationSha256 ([string] $operation.sha256) `
        -OperationSize ([string] $operation.size) -AttemptId $attemptId `
        -Detail ([ordered]@{
            publicSha256 = [string] (Get-RowProperty $row 'publicDownloadedSha256')
            payloadMatches = [bool] (Get-RowProperty $row 'payloadMatches')
            source = 'owner-authorized-append-only-manual-gate-resolution'
        }) | Out-Null
}

$summary = [ordered]@{
    schemaVersion = 1
    order = [int] $operation.order
    file = [string] $operation.file
    ownerAuthorizationId = [string] $OwnerAuthorizationId
    priorManual = [bool] $priorState.manual
    priorVerified = [bool] $priorState.verified
    observedStatus = [string] $row.status
    publicSha256 = [string] (Get-RowProperty $row 'publicDownloadedSha256')
    payloadMatches = [bool] (Get-RowProperty $row 'payloadMatches')
    reportPath = $reportPath
    reconciliationExitCode = $reconcileProcess.ExitCode
}
Write-JsonAtomic (Join-Path $ReportDirectory 'manual-gate-resolution.json') $summary
Write-Host ("PUBLICATION_MANUAL_GATE_RESOLVED=$($operation.file) OBSERVED=$($row.status)")
if ($reconcileProcess.ExitCode -ne 0) {
    # Reconciliation scripts may exit 1 on conflicts after writing a conclusive
    # report; the row status above is the authoritative check.
    Write-Host "RECONCILIATION_EXIT_CODE=$($reconcileProcess.ExitCode)"
}