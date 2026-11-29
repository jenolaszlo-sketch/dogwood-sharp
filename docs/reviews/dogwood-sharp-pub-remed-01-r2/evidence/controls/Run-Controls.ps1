param(
    [Parameter(Mandatory = $true)][string] $RepositoryRoot,
    [Parameter(Mandatory = $true)][string] $OutputDirectory
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

New-Item -ItemType Directory -Force -Path $OutputDirectory | Out-Null

$suites = @(
    @{ name = 'symbol-recovery-27';  path = 'scripts/publication/tests/Test-PublicationSymbolRecovery.ps1'; extra = @{ WorkRoot = (Join-Path $OutputDirectory 'symbol-recovery-work') } },
    @{ name = 'producer-19';         path = 'scripts/publication/Test-PublicationControls.ps1';           extra = @{} },
    @{ name = 'archive-11';          path = 'scripts/publication/tests/Test-PublicationArchiveControls.ps1'; extra = @{} },
    @{ name = 'recovery-21';         path = 'scripts/publication/tests/Test-PublicationRecovery.ps1';      extra = @{} },
    @{ name = 'journal-5';           path = 'scripts/publication/tests/Test-PublicationJournalControls.ps1'; extra = @{} },
    @{ name = 'github-journal-2';    path = 'scripts/publication/tests/Test-PublicationGitHubJournal.ps1'; extra = @{} },
    @{ name = 'input-safety-21';     path = 'scripts/publication/Test-WorkflowInputSafety.ps1';            extra = @{ WorkflowPath = '.github/workflows/publish.yml' } }
)

$summary = @()
foreach ($suite in $suites) {
    $json = Join-Path $OutputDirectory ($suite.name + '.json')
    $log = Join-Path $OutputDirectory ($suite.name + '.log')
    $arguments = @{
        RepositoryRoot = $RepositoryRoot
        OutputPath = $json
        LogPath = $log
    }
    foreach ($key in $suite.extra.Keys) { $arguments[$key] = $suite.extra[$key] }
    if ($suite.name -eq 'input-safety-21') { $arguments.Remove('LogPath') }

    $started = [DateTime]::UtcNow
    $script = Join-Path $RepositoryRoot $suite.path
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $script @arguments 2>&1 | Out-Null
    $exit = $LASTEXITCODE
    $elapsed = ([DateTime]::UtcNow - $started).TotalSeconds

    $total = $null; $passed = $null; $failed = $null
    if (Test-Path -LiteralPath $json) {
        $parsed = Get-Content -Raw -LiteralPath $json | ConvertFrom-Json
        $total = [int] $parsed.total
        $passed = [int] $parsed.passed
        $failed = [int] $parsed.failed
    }
    $summary += [ordered]@{
        suite = $suite.name
        script = $suite.path
        exitCode = $exit
        elapsedSeconds = [math]::Round($elapsed, 1)
        total = $total
        passed = $passed
        failed = $failed
        json = $json
    }
    Write-Host ("SUITE " + $suite.name + " exit=" + $exit + " total=" + $total + " passed=" + $passed + " failed=" + $failed)
}

$aggregate = [ordered]@{
    repositoryRoot = $RepositoryRoot
    repositoryHead = (& git -C $RepositoryRoot rev-parse HEAD).Trim()
    executedAtUtc = [DateTime]::UtcNow.ToString('o')
    suites = $summary
    totalControls = (@($summary | ForEach-Object { $_.total }) | Measure-Object -Sum).Sum
    totalPassed = (@($summary | ForEach-Object { $_.passed }) | Measure-Object -Sum).Sum
    totalFailed = (@($summary | ForEach-Object { $_.failed }) | Measure-Object -Sum).Sum
}
$jsonText = ($aggregate | ConvertTo-Json -Depth 8) + "`n"
[System.IO.File]::WriteAllText((Join-Path $OutputDirectory 'control-summary.json'), $jsonText, (New-Object System.Text.UTF8Encoding($false)))
Write-Host ("CONTROL_SUMMARY total=" + $aggregate.totalControls + " passed=" + $aggregate.totalPassed + " failed=" + $aggregate.totalFailed)
