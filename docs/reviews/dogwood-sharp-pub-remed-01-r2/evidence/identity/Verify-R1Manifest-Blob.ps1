$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

$repository = 'D:\projects\dogwood-sharp'
$packagePath = 'docs/reviews/dogwood-sharp-pub-remed-01-r1'
$commit = (& git -C $repository rev-parse HEAD).Trim()
$temp = Join-Path $env:TEMP ('r2blob-' + [Guid]::NewGuid().ToString('N') + '.bin')

function Get-BlobBytes([string] $spec) {
    $startInfo = New-Object System.Diagnostics.ProcessStartInfo
    $startInfo.FileName = 'git'
    $startInfo.Arguments = "-C `"$repository`" cat-file blob `"$spec`""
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

$fail = @()
$n = 0
foreach ($line in Get-Content -LiteralPath (Join-Path $repository "$packagePath/manifest.sha256")) {
    if ($line -notmatch '^([0-9a-f]{64})  (.+)$') { continue }
    $n++
    $expected = $matches[1]
    $relative = $matches[2]
    $bytes = Get-BlobBytes "$commit`:$packagePath/$relative"
    if ($null -eq $bytes) { $fail += "missing-blob $relative"; continue }
    $sha = [System.Security.Cryptography.SHA256]::Create()
    try { $actual = ([System.BitConverter]::ToString($sha.ComputeHash($bytes))).Replace('-', '').ToLowerInvariant() }
    finally { $sha.Dispose() }
    if ($actual -cne $expected) { $fail += "blob-mismatch $relative" }
}
Write-Host ("R2_MANIFEST_BLOB entries=" + $n + " commit=" + $commit + " failures=" + $fail.Count)
foreach ($item in $fail) { Write-Host ("  FAIL " + $item) }

# The manifest must cover every committed file in the package except itself.
$listed = @(Get-Content -LiteralPath (Join-Path $repository "$packagePath/manifest.sha256") |
    Where-Object { $_ -match '^[0-9a-f]{64}  ' } |
    ForEach-Object { ($_ -split '  ', 2)[1] } | Sort-Object)
$committed = @(& git -C $repository ls-tree -r --name-only $commit -- $packagePath |
    ForEach-Object { $_.Substring($packagePath.Length + 1) } |
    Where-Object { $_ -cne 'manifest.sha256' } | Sort-Object)
$unlisted = @($committed | Where-Object { $listed -notcontains $_ })
$absent = @($listed | Where-Object { $committed -notcontains $_ })
Write-Host ("R2_MANIFEST_COVERAGE committed=" + $committed.Count + " listed=" + $listed.Count +
    " unlisted=" + $unlisted.Count + " listedButAbsent=" + $absent.Count)
foreach ($item in $unlisted) { Write-Host ("  UNLISTED " + $item) }
foreach ($item in $absent) { Write-Host ("  ABSENT " + $item) }

if ($fail.Count -ne 0 -or $unlisted.Count -ne 0 -or $absent.Count -ne 0) { exit 1 }
Write-Host 'R2_MANIFEST_OK'
