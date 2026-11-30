param()

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

$logPath = $env:R4_RECONCILE_LOG
if ($logPath) {
    $payload = [ordered]@{
        invokedAtUtc = [DateTime]::UtcNow.ToString('o')
        currentPath = (Get-Location).Path
        realReconcileScript = $env:R4_REAL_RECONCILE
        boundParameters = $PSBoundParameters
        unboundArguments = $args
    }
    [System.IO.File]::AppendAllText($logPath, (($payload | ConvertTo-Json -Compress -Depth 12) + "`n"), (New-Object System.Text.UTF8Encoding($false)))
}

& $env:R4_REAL_RECONCILE @PSBoundParameters
exit $LASTEXITCODE