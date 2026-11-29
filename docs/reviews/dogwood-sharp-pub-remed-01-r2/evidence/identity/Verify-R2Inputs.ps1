param(
    [Parameter(Mandatory = $true)][string] $RepositoryRoot,
    [Parameter(Mandatory = $true)][string] $OutputPath
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

$packagePath = 'docs/reviews/dogwood-sharp-pub-remed-01-r2'
$packageRoot = Join-Path $RepositoryRoot $packagePath
$utf8 = New-Object System.Text.UTF8Encoding($false)
$temp = Join-Path $env:TEMP ('r2patch-' + [Guid]::NewGuid().ToString('N') + '.bin')

function Get-BlobBytes([string] $Spec) {
    $startInfo = New-Object System.Diagnostics.ProcessStartInfo
    $startInfo.FileName = 'git'
    $startInfo.Arguments = "-C `"$RepositoryRoot`" cat-file blob `"$Spec`""
    $startInfo.UseShellExecute = $false
    $startInfo.RedirectStandardOutput = $true
    $startInfo.RedirectStandardError = $true
    $process = [System.Diagnostics.Process]::Start($startInfo)
    $file = [System.IO.File]::Create($temp)
    try { $process.StandardOutput.BaseStream.CopyTo($file) } finally { $file.Dispose() }
    $process.StandardError.ReadToEnd() | Out-Null
    $process.WaitForExit()
    if ($process.ExitCode -ne 0) {
        Remove-Item -LiteralPath $temp -Force -ErrorAction SilentlyContinue
        return $null
    }
    $bytes = [System.IO.File]::ReadAllBytes($temp)
    Remove-Item -LiteralPath $temp -Force -ErrorAction SilentlyContinue
    return $bytes
}

function Get-Sha256Bytes([byte[]] $Bytes) {
    $sha = [System.Security.Cryptography.SHA256]::Create()
    try { return ([System.BitConverter]::ToString($sha.ComputeHash($Bytes))).Replace('-', '').ToLowerInvariant() }
    finally { $sha.Dispose() }
}

function Test-ManifestBytes([byte[]] $ManifestBytes, [string] $BasePath, [string] $Commit) {
    $text = [System.Text.Encoding]::UTF8.GetString($ManifestBytes)
    $matched = 0
    $failures = @()
    foreach ($line in ($text -split "`n")) {
        if ($line -notmatch '^([0-9a-f]{64})  (.+)$') { continue }
        $expected = $matches[1]
        $relative = $matches[2].Trim()
        $bytes = $null
        if ($Commit) {
            $spec = "$Commit`:$BasePath/$($relative -replace '\\', '/')"
            $bytes = Get-BlobBytes $spec
        }
        else {
            $full = Join-Path $BasePath ($relative -replace '/', '\')
            if (Test-Path -LiteralPath $full -PathType Leaf) { $bytes = [System.IO.File]::ReadAllBytes($full) }
        }
        if ($null -eq $bytes) { $failures += "missing:$relative"; continue }
        $actual = Get-Sha256Bytes $bytes
        if ($actual -cne $expected) { $failures += "mismatch:$relative" } else { $matched++ }
    }
    return [ordered]@{
        entries = ($text -split "`n" | Where-Object { $_ -match '^[0-9a-f]{64}  ' }).Count
        matched = $matched
        failures = $failures
        passed = ($failures.Count -eq 0)
    }
}

$r1Package = 'docs/reviews/dogwood-sharp-pub-remed-01-r1'
$r2Handoff = (& git -C $RepositoryRoot rev-parse HEAD).Trim()
$r1OriginalManifestBytes = Get-BlobBytes "$r2Handoff`:$r1Package/manifest.sha256"
$r1DiskManifestBytes = [System.IO.File]::ReadAllBytes((Join-Path $RepositoryRoot "$r1Package/manifest.sha256"))
$r1OriginalDiskBytes = [System.IO.File]::ReadAllBytes('C:\Users\Laszlos\source\repos\Solo\dogwood-sharp-pub-qual-01-r1\manifest.sha256')
$original42ManifestBytes = [System.IO.File]::ReadAllBytes('C:\Users\Laszlos\source\repos\Solo\dogwood-sharp-pub-qual-01\SHA256SUMS.txt')
$successor61ManifestBytes = [System.IO.File]::ReadAllBytes((Join-Path $RepositoryRoot 'docs/reviews/dogwood-sharp-pub-remed-01/manifest.sha256'))
$historical27CanonicalBytes = Get-BlobBytes "6f21032cf0ff27cd994a79459359c979482546e1:docs/reviews/dogwood-sharp-pub-prep-01/manifest.sha256"
$historical27AtBaselineBytes = Get-BlobBytes "141f85e948da6298d479fb843901b88343de1967:docs/reviews/dogwood-sharp-pub-prep-01/manifest.sha256"
$historical27AtHandoffBytes = Get-BlobBytes "$r2Handoff`:docs/reviews/dogwood-sharp-pub-prep-01/manifest.sha256"

$result = [ordered]@{
    schemaVersion = 1
    commission = 'DOGWOOD-SHARP-PUB-REMED-01-R2'
    recordedAtUtc = [DateTime]::UtcNow.ToString('o')
    repositoryHead = $r2Handoff
    remediationR1PackageAtHandoffCommittedBlobs = Test-ManifestBytes $r1OriginalManifestBytes $r1Package $r2Handoff
    remediationR1PackageOnDisk = Test-ManifestBytes $r1DiskManifestBytes (Join-Path $RepositoryRoot $r1Package) $null
    independentR1PreservedPackage = Test-ManifestBytes $r1OriginalDiskBytes 'C:\Users\Laszlos\source\repos\Solo\dogwood-sharp-pub-qual-01-r1' $null
    originalIndependent42Package = Test-ManifestBytes $original42ManifestBytes 'C:\Users\Laszlos\source\repos\Solo\dogwood-sharp-pub-qual-01' $null
    remediationRem01Successor61Package = Test-ManifestBytes $successor61ManifestBytes (Join-Path $RepositoryRoot 'docs/reviews/dogwood-sharp-pub-remed-01') $null
    historical27AtCanonicalBaseline = Test-ManifestBytes $historical27CanonicalBytes 'docs/reviews/dogwood-sharp-pub-prep-01' '6f21032cf0ff27cd994a79459359c979482546e1'
    historical27AtRejectedBaseline = Test-ManifestBytes $historical27AtBaselineBytes 'docs/reviews/dogwood-sharp-pub-prep-01' '141f85e948da6298d479fb843901b88343de1967'
    historical27AtHandoff = Test-ManifestBytes $historical27AtHandoffBytes 'docs/reviews/dogwood-sharp-pub-prep-01' $r2Handoff
}

# Historical-27 supersessions are explicit, previously recorded, and bounded.
$historicalAtHandoffFailures = @($result.historical27AtHandoff.failures | ForEach-Object { $_ -replace '^mismatch:', '' })
$result.authorizedHistoricalSupersessions = @('README.md', 'publication-workflow.lock.json')
$supersessionDifference = @(Compare-Object @($historicalAtHandoffFailures | Sort-Object) @($result.authorizedHistoricalSupersessions | Sort-Object))
$result.historical27AtHandoffExplicitSupersessionOnly = ($supersessionDifference.Count -eq 0)
$result.historical27Passed = ($result.historical27AtCanonicalBaseline.passed -and
    $result.historical27AtHandoffExplicitSupersessionOnly -and
    $result.historical27AtHandoff.matched -eq 25)

# Coverage of the R1 remediation package at the handoff commit, over committed blobs.
$listed = @(([System.Text.Encoding]::UTF8.GetString($r1OriginalManifestBytes)) -split "`n" |
    Where-Object { $_ -match '^[0-9a-f]{64}  ' } |
    ForEach-Object { ($_ -split '  ', 2)[1].Trim() } | Sort-Object)
$committed = @(& git -C $RepositoryRoot ls-tree -r --name-only $r2Handoff -- $r1Package |
    ForEach-Object { $_.Substring($r1Package.Length + 1) } |
    Where-Object { $_ -cne 'manifest.sha256' } | Sort-Object)
$result.remediationPackageCoverage = [ordered]@{
    entries = $listed.Count
    committed = $committed.Count
    unlisted = @($committed | Where-Object { $listed -notcontains $_ })
    listedButAbsent = @($listed | Where-Object { $committed -notcontains $_ })
    passed = (@($committed | Where-Object { $listed -notcontains $_ }).Count -eq 0 -and @($listed | Where-Object { $committed -notcontains $_ }).Count -eq 0)
}

# Hosted evidence reconciliation, independently downloaded and hashed.
$hostedDirectory = Join-Path $packageRoot 'evidence/hosted'
$hostedPlanBytes = [System.IO.File]::ReadAllBytes((Join-Path $hostedDirectory 'publication-plan.json'))
$hostedMetadataBytes = [System.IO.File]::ReadAllBytes((Join-Path $hostedDirectory 'source-metadata.json'))
$r1HostedPlanBytes = [System.IO.File]::ReadAllBytes((Join-Path $RepositoryRoot "$r1Package/evidence/hosted/publication-plan.json"))
$r1IndependentHostedPlanBytes = [System.IO.File]::ReadAllBytes('C:\Users\Laszlos\source\repos\Solo\dogwood-sharp-pub-qual-01-r1\evidence\hosted-plan.json')
$hostedRunLogPath = Join-Path $hostedDirectory 'hosted-run.log'
$hostedRunBytes = [System.IO.File]::ReadAllBytes($hostedRunLogPath)
$r1HostedRunBytes = [System.IO.File]::ReadAllBytes((Join-Path $RepositoryRoot "$r1Package/evidence/hosted/hosted-run.log"))
$hostedLogText = Get-Content -Raw -LiteralPath $hostedRunLogPath
if ($null -eq $hostedLogText) { $hostedLogText = '' }
$logLines = @($hostedLogText -split "`r?`n")
$uploadLines = @($logLines | Where-Object { $_ -match '(?i)upload' })
$nonArtifactUploadLines = @($uploadLines | Where-Object {
    $_ -notmatch '(?i)upload-artifact|Upload publication plan|artifact upload|uploaded artifact|Artifact download URL|Uploading artifact|uploaded:|Artifact name is valid'
})
$run = Get-Content -Raw -LiteralPath (Join-Path $hostedDirectory 'run.json') | ConvertFrom-Json
$verifyJob = @($run.jobs | Where-Object { $_.name -eq 'Verify exact publication plan' })[0]
$publishJob = @($run.jobs | Where-Object { $_.name -eq 'Publish exact authorized artifacts' })[0]
$forbidden = @('nuget push', 'dotnet nuget push', 'NuGet/login', 'getIDToken', 'core.getIDToken', 'OIDC', 'NUGET_USER', 'api-key', 'apikey', 'dotnet nuget delete', 'dotnet nuget remove', '--api-key')
$forbiddenCounts = [ordered]@{}
foreach ($pattern in $forbidden) {
    $forbiddenCounts[$pattern] = ([regex]::Matches($hostedLogText, [regex]::Escape($pattern), 'IgnoreCase')).Count
}
$planSha = Get-Sha256Bytes $hostedPlanBytes
$result.hostedRun = [ordered]@{
    runId = 46182737860
    status = $run.status
    conclusion = $run.conclusion
    headSha = $run.headSha
    verifyJobId = $verifyJob.databaseId
    verifyJobConclusion = $verifyJob.conclusion
    verifyJobSteps = @($verifyJob.steps).Count
    publishJobId = $publishJob.databaseId
    publishJobConclusion = $publishJob.conclusion
    publishJobSteps = @($publishJob.steps).Count
    nugetUserLiveStepSkipped = (@($verifyJob.steps | Where-Object { $_.name -eq 'Require NUGET_USER for live publication' -and $_.conclusion -eq 'skipped' }).Count -eq 1)
    hostedPlanSha256 = $planSha
    hostedSourceMetadataSha256 = (Get-Sha256Bytes $hostedMetadataBytes)
    hostedPlanMatchesProducerR1HostedPlan = (Get-Sha256Bytes $hostedPlanBytes) -ceq (Get-Sha256Bytes $r1HostedPlanBytes)
    hostedPlanMatchesOriginalIndependentR1Plan = (Get-Sha256Bytes $hostedPlanBytes) -ceq (Get-Sha256Bytes $r1IndependentHostedPlanBytes)
    hostedLogMatchesProducerR1HostedLog = (Get-Sha256Bytes $hostedRunBytes) -ceq (Get-Sha256Bytes $r1HostedRunBytes)
    uploadMentions = $uploadLines.Count
    nonArtifactUploadMentionCount = $nonArtifactUploadLines.Count
    forbiddenPatternCounts = $forbiddenCounts
}
$result.allEvidenceChecksPassed =
    $result.remediationR1PackageAtHandoffCommittedBlobs.passed -and
    $result.remediationR1PackageOnDisk.passed -and
    $result.independentR1PreservedPackage.passed -and
    $result.originalIndependent42Package.passed -and
    $result.remediationRem01Successor61Package.passed -and
    $result.historical27Passed -and
    $result.remediationPackageCoverage.passed -and
    $result.hostedRun.verifyJobConclusion -eq 'success' -and
    $result.hostedRun.publishJobConclusion -eq 'skipped' -and
    $result.hostedRun.publishJobSteps -eq 0 -and
    $result.hostedRun.nonArtifactUploadMentionCount -eq 0 -and
    (@($forbiddenCounts.Values | Where-Object { $_ -ne 0 }).Count -eq 0) -and
    $result.hostedRun.hostedPlanMatchesProducerR1HostedPlan -and
    $result.hostedRun.hostedPlanMatchesOriginalIndependentR1Plan

$json = ($result | ConvertTo-Json -Depth 10) + "`n"
[System.IO.File]::WriteAllText($OutputPath, $json, $utf8)
Copy-Item -LiteralPath $OutputPath -Destination ((Split-Path $OutputPath -Parent) + '/manifest-verification.log') -Force
Write-Host $json
if (-not $result.allEvidenceChecksPassed) { exit 1 }
Write-Host 'R2_EVIDENCE_CHECKS_OK'