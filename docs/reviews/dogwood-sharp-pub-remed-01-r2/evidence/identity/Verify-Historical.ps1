param(
    [Parameter(Mandatory = $true)][string] $RepositoryRoot,
    [Parameter(Mandatory = $true)][string] $Commit,
    [Parameter(Mandatory = $true)][string] $ManifestPath
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

$temp = Join-Path $env:TEMP ('r2hist-' + [Guid]::NewGuid().ToString('N') + '.bin')
function Get-BlobBytes([string] $spec) {
    $startInfo = New-Object System.Diagnostics.ProcessStartInfo
    $startInfo.FileName = 'git'
    $startInfo.Arguments = "-C `"$RepositoryRoot`" cat-file blob `"$spec`""
    $startInfo.UseShellExecute = $false
    $startInfo.RedirectStandardOutput = $true
    $startInfo.RedirectStandardError = $true
    $process = [System.Diagnostics.Process]::Start($startInfo)
    $file = [System.IO.File]::Create($temp)
    try { $process.StandardOutput.BaseStream.CopyTo($file) } finally { $file.Dispose() }
    $process.StandardError.ReadToEnd() | Out-Null
    $process.WaitForExit()
    if ($process.ExitCode -ne 0) { return $null }
    $bytes = [System.IO.File]::ReadAllBytes($temp)
    Remove-Item -LiteralPath $temp -Force -ErrorAction SilentlyContinue
    return $bytes
}

$manifestBytes = Get-BlobBytes "$Commit`:$ManifestPath"
if ($null -eq $manifestBytes) { throw "manifest not present at $Commit" }
$manifestText = [System.Text.Encoding]::UTF8.GetString($manifestBytes)
$base = (Split-Path $ManifestPath -Parent) -replace '\\', '/'
$mismatches = @(); $matched = @(); $n = 0
foreach ($line in ($manifestText -split "`n")) {
    if ($line.Trim().Length -eq 0) { continue }
    if ($line -notmatch '^([0-9a-f]{64})  (.+)$') { continue }
    $n++
    $expected = $matches[1]; $relative = $matches[2]
    $spec = if ($base) { "$Commit`:$base/$relative" } else { "$Commit`:$relative" }
    $bytes = Get-BlobBytes $spec
    if ($null -eq $bytes) { $mismatches += "missing:$relative"; continue }
    $sha = [System.Security.Cryptography.SHA256]::Create()
    try { $actual = ([System.BitConverter]::ToString($sha.ComputeHash($bytes))).Replace('-', '').ToLowerInvariant() }
    finally { $sha.Dispose() }
    if ($actual -cne $expected) { $mismatches += $relative } else { $matched += $relative }
}
Write-Host ("HIST commit=" + $Commit + " entries=" + $n + " matched=" + $matched.Count + " mismatched=" + $mismatches.Count)
foreach ($m in $mismatches) { Write-Host ("  MISMATCH " + $m) }
