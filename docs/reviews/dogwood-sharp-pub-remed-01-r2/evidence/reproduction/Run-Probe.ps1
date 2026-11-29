param(
    [Parameter(Mandatory = $true)][string] $ProbePath,
    [Parameter(Mandatory = $true)][string] $RepositoryRoot,
    [Parameter(Mandatory = $true)][string] $OutputPath,
    [Parameter(Mandatory = $true)][string] $WorkRoot,
    [int] $TimeoutSeconds = 300,
    [Parameter(Mandatory = $true)][string] $Label
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

# The probe may hang in its own serialization step (see the R1 harness note).
# This runner imposes a hard deadline so a hang is an observation, not a stuck
# commission. It never modifies the probe.
$stdout = "$WorkRoot.runner.stdout.txt"
$stderr = "$WorkRoot.runner.stderr.txt"
Remove-Item -LiteralPath $stdout, $stderr, $OutputPath -Force -ErrorAction SilentlyContinue

$start = [DateTime]::UtcNow
$process = Start-Process -FilePath (Join-Path $PSHOME 'powershell.exe') -ArgumentList @(
    '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', $ProbePath,
    '-RepositoryRoot', $RepositoryRoot,
    '-OutputPath', $OutputPath,
    '-WorkRoot', $WorkRoot
) -NoNewWindow -PassThru -RedirectStandardOutput $stdout -RedirectStandardError $stderr

$timedOut = $false
while (-not $process.HasExited) {
    if (([DateTime]::UtcNow - $start).TotalSeconds -gt $TimeoutSeconds) {
        $timedOut = $true
        try { Stop-Process -Id $process.Id -Force -ErrorAction SilentlyContinue } catch { }
        break
    }
    Start-Sleep -Milliseconds 250
}
$process.WaitForExit()
$elapsed = ([DateTime]::UtcNow - $start).TotalSeconds

$transportLog = Join-Path $WorkRoot 'transport.log'
$transport = @()
if (Test-Path -LiteralPath $transportLog) {
    $transport = @(Get-Content -LiteralPath $transportLog | Where-Object { $_.Trim().Length -gt 0 } | ForEach-Object { [string] $_ })
}
$journalPath = Join-Path $WorkRoot 'journal.jsonl'
$journalRecords = 0
if (Test-Path -LiteralPath $journalPath) {
    $journalRecords = @(Get-Content -LiteralPath $journalPath | Where-Object { $_.Trim().Length -gt 0 }).Count
}
$opStdout = Join-Path $WorkRoot 'operation.stdout.txt'
$opText = ''
if (Test-Path -LiteralPath $opStdout) { $opText = [string] (Get-Content -Raw -LiteralPath $opStdout) }

$record = [ordered]@{
    label = $Label
    probePath = $ProbePath
    repositoryRoot = $RepositoryRoot
    repositoryHead = (& git -C $RepositoryRoot rev-parse HEAD).Trim()
    startedAtUtc = $start.ToString('o')
    elapsedSeconds = [math]::Round($elapsed, 2)
    timedOut = $timedOut
    exitCode = $(if ($timedOut) { $null } else { $process.ExitCode })
    jsonArtifactWritten = (Test-Path -LiteralPath $OutputPath)
    transportInvocationCount = $transport.Count
    transportCommands = $transport
    journalRecordCount = $journalRecords
    operationStdout = $opText.Trim()
}
$json = ($record | ConvertTo-Json -Depth 8) + "`n"
[System.IO.File]::WriteAllText("$WorkRoot.runner.json", $json, (New-Object System.Text.UTF8Encoding($false)))
Write-Host $json
