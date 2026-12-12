param(
    [Parameter(Mandatory)] [string] $Root
)

$ErrorActionPreference = 'Stop'
$rootPath = [IO.Path]::GetFullPath($Root)
[void][IO.Directory]::CreateDirectory($rootPath)
$archive = Join-Path $rootPath 'dogwoodsharp.0.2.0-rc.1.nupkg'
$url = 'https://api.nuget.org/v3-flatcontainer/dogwoodsharp/0.2.0-rc.1/dogwoodsharp.0.2.0-rc.1.nupkg'
Invoke-WebRequest -Uri $url -OutFile $archive -TimeoutSec 60
$sha = (Get-FileHash -LiteralPath $archive -Algorithm SHA256).Hash
if ($sha -ne 'b2c4dec329587be2b66f628f13b37d232de2456a13e5fcb128baa3b5fef755b1') {
    throw 'Public Dogwood source archive mismatch.'
}
$files = [ordered]@{
    'runtimes/linux-x64/native/libdogwoodsharp_bridge.so' = '59c65b7dcc3df84f386e095bd09486360745495fcbfd201504c887e114fa7dd4'
    'runtimes/linux-x64/native/dogwoodsharp-native.json' = 'cea19a4ae68c7f77b21619347042505f0572d54e979629bdec4cf1b607869fc6'
    'runtimes/win-x64/native/dogwoodsharp_bridge.dll' = '12274e994736f8697b1d122d9c9c93178a6023e92cb7c28d4bcb9d0e66fd6e22'
    'runtimes/win-x64/native/dogwoodsharp-native.json' = 'bedb4138c7d3ef480c10e0e6f1923c21f2f2f548d71a698275c9b87162fc4125'
}
$zip = [IO.Compression.ZipFile]::OpenRead($archive)
try {
    foreach ($name in $files.Keys) {
        $entry = @($zip.Entries | Where-Object FullName -CEQ $name)
        if ($entry.Count -ne 1) { throw "Expected one asset $name." }
        $target = Join-Path $rootPath $name
        [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($target))
        [IO.Compression.ZipFileExtensions]::ExtractToFile($entry[0], $target, $true)
        if ((Get-FileHash -LiteralPath $target -Algorithm SHA256).Hash -ne $files[$name]) {
            throw "Verified archive asset hash mismatch for $name."
        }
        Write-Output "$($files[$name])  $name"
    }
}
finally {
    $zip.Dispose()
}
