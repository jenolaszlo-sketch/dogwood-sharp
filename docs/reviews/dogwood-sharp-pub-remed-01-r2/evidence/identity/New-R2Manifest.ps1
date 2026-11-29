param(
    [Parameter(Mandatory = $true)][string] $RepositoryRoot,
    [Parameter(Mandatory = $true)][string] $PackagePath
)

$ErrorActionPreference = 'Continue'
Set-StrictMode -Version Latest
$PSNativeCommandUseErrorActionPreference = $false

$utf8 = New-Object System.Text.UTF8Encoding($false)
$temp = Join-Path $env:TEMP ('r2manifest-' + [Guid]::NewGuid().ToString('N') + '.bin')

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
    $errorText = $process.StandardError.ReadToEnd()
    $process.WaitForExit()
    $bytes = [System.IO.File]::ReadAllBytes($temp)
    Remove-Item -LiteralPath $temp -Force -ErrorAction SilentlyContinue
    if ($process.ExitCode -ne 0) { throw "git cat-file failed for $Spec`: $errorText" }
    return $bytes
}

& git -C $RepositoryRoot add -- $PackagePath 2>$null | Out-Null
if ($LASTEXITCODE -ne 0) { throw 'Unable to stage R2 package' }

$lines = @()
$entries = @()
$rawFiles = & git -C $RepositoryRoot ls-files -- $PackagePath 2>$null | ForEach-Object { $_.Trim() }
if ($LASTEXITCODE -ne 0) { throw 'Unable to enumerate staged R2 files' }
$relativePaths = @($rawFiles | Where-Object { $_ })
foreach ($relative in $relativePaths) {
    if (!$relative -or $relative -ceq "$PackagePath/manifest.sha256") { continue }
    $fullPath = Join-Path $RepositoryRoot ($relative -replace '/', '\')
    if ((Test-Path -LiteralPath $fullPath -PathType Leaf) -and ((Get-Item -LiteralPath $fullPath).Length -eq 0)) {
        $bytes = [byte[]]@()
    }
    else {
        $bytes = Get-BlobBytes ":0:$relative"
    }
    if ($null -eq $bytes) { throw "Unable to read staged blob: $relative" }
    $sha = [System.Security.Cryptography.SHA256]::Create()
    try { $hash = ([System.BitConverter]::ToString($sha.ComputeHash($bytes))).Replace('-', '').ToLowerInvariant() }
    finally { $sha.Dispose() }
    $lines += "$hash  $($relative.Substring($PackagePath.Length + 1))"
    $entries += $relative
}

$ordered = @($lines | Sort-Object -CaseSensitive)
$manifest = ($ordered -join "`n") + "`n"
$manifestPath = Join-Path $RepositoryRoot "$PackagePath/manifest.sha256"
[System.IO.File]::WriteAllText($manifestPath, $manifest, $utf8)
& git -C $RepositoryRoot add -- $PackagePath 2>$null | Out-Null
if ($LASTEXITCODE -ne 0) { throw 'Unable to stage R2 manifest' }

Write-Host ("R2_MANIFEST entries=" + $ordered.Count + " stagedFiles=" + $entries.Count)
foreach ($item in $ordered) { Write-Host $item }