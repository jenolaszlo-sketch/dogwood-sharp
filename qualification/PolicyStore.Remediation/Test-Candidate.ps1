param(
    [Parameter(Mandatory)] [string] $Feed,
    [Parameter(Mandatory)] [ValidateSet('win-x64','linux-x64')] [string] $Rid,
    [Parameter(Mandatory)] [string] $Evidence,
    [switch] $DifferentialProbe
)

$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $true
$feedRoot = (Resolve-Path -LiteralPath $Feed).Path
$out = [IO.Path]::GetFullPath($Evidence)
[void][IO.Directory]::CreateDirectory($out)
$report = Get-Content -Raw -LiteralPath (Join-Path $feedRoot 'pack-report.json') | ConvertFrom-Json
$packages = [ordered]@{
    'candidates/DogwoodSharp.0.2.0-rc.2.nupkg' = $report.stable.sha256
    'candidates/DogwoodSharp.CedarSharp.0.1.0-experimental.2-rc.2.nupkg' = $report.experimental.sha256
    'dependencies/cedarsharp.1.1.0-rc.1.nupkg' = 'ec69502cb6ecb815ce67f4928d27f920ac783d2c19870748ca0147fb021432db'
}
$work = Join-Path $env:RUNNER_TEMP 'policy-remediation-consumer'
$offline = Join-Path $work 'feed'
[void][IO.Directory]::CreateDirectory($offline)
foreach ($relative in $packages.Keys) {
    $package = Join-Path $feedRoot $relative
    if ((Get-FileHash -LiteralPath $package -Algorithm SHA256).Hash -ne $packages[$relative]) {
        throw "Archive identity mismatch for $relative"
    }
    Copy-Item -LiteralPath $package -Destination $offline
}

$project = Join-Path $PSScriptRoot 'Candidate.csproj'
$properties = @()
if ($DifferentialProbe) {
    $project = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '../../docs/reviews/d3-impl-01-r5-r3/evidence/differential/probe/R5R1Probe.csproj'))
    $properties = @('-p:UseCandidatePolicyPackages=true', '-p:DisableImplicitLibraryPacksFolder=true')
}
$projectRoot = Split-Path $project -Parent
$env:Platform = $null
$config = Join-Path $work 'NuGet.Config'
$escaped = [Security.SecurityElement]::Escape($offline)
Set-Content -LiteralPath $config -Encoding utf8 -Value "<configuration><packageSources><clear/><add key='qualified-offline-feed' value='$escaped'/></packageSources></configuration>"
$env:NUGET_PACKAGES = Join-Path $work 'packages'
$lock = Join-Path $work 'candidate.packages.lock.json'
dotnet restore $project --configfile $config "-p:NuGetLockFilePath=$lock" @properties
dotnet restore $project --configfile $config --locked-mode "-p:NuGetLockFilePath=$lock" @properties
Copy-Item -LiteralPath $lock -Destination $out
$assets = Get-Content -Raw -LiteralPath (Join-Path $PSScriptRoot 'obj/project.assets.json') | ConvertFrom-Json
$expected = @('CedarSharp/1.1.0-rc.1','DogwoodSharp/0.2.0-rc.2','DogwoodSharp.CedarSharp/0.1.0-experimental.2-rc.2')
$resolved = @($assets.libraries.PSObject.Properties.Name)
if ($resolved.Count -ne 3 -or @(Compare-Object $expected $resolved).Count -ne 0) {
    throw 'The offline restore did not resolve exactly the approved candidate graph.'
}
foreach ($library in $assets.libraries.PSObject.Properties) {
    if ($library.Value.type -ne 'package') { throw "Non-package resolution $($library.Name)" }
    $leaf = $library.Name.ToLowerInvariant().Replace('/','.') + '.nupkg'
    $downloaded = Join-Path $env:NUGET_PACKAGES "$($library.Value.path)/$leaf"
    $original = Get-ChildItem -LiteralPath $offline -Filter $leaf
    if ((Get-FileHash -LiteralPath $downloaded).Hash -ne (Get-FileHash -LiteralPath $original.FullName).Hash) {
        throw "Restored archive drift: $($library.Name)"
    }
}

dotnet build $project -c Release --no-restore @properties
$native = $report.stable.nativeAssets.$Rid
$cedar = if ($Rid -eq 'win-x64') {
    @{'cedarsharp_native.dll'='9168e378402f57609e468f92e430c3c82477c18c32cea2a9ba39c28ebd048cba';'cedarsharp-native.json'='c128aa474e6dbad1d83ca53b4219e6074341936897c72d798a2850baf0f40add'}
} else {
    @{'libcedarsharp_native.so'='55016cebdc1d9c0060fb3fafcfd969844791495adf59dc3dc1caa595644e9c30';'cedarsharp-native.json'='63d6e116e4ecadeb17eac7584a3edfe452e8730de9ad77a28c726499f20e3849'}
}
$cedar[$native.file] = $native.imageSha256
$cedar['dogwoodsharp-native.json'] = $native.manifestSha256
foreach ($tfm in 'net8.0','net10.0') {
    $bin = Join-Path $projectRoot "bin/Release/$tfm"
    foreach ($file in $cedar.Keys) {
        $path = Join-Path $bin "runtimes/$Rid/native/$file"
        if ((Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash -ne $cedar[$file]) {
            throw "Deployed native bytes differ for $file"
        }
    }
    if (!$DifferentialProbe) {
        dotnet (Join-Path $bin 'Candidate.dll') | Tee-Object -FilePath (Join-Path $out "$tfm.json")
    }
}
[ordered]@{rid=$Rid;source=$report.sourceCommit;run=$env:GITHUB_RUN_ID;archiveSha256=$packages;declaredGraph=$expected;nativeSha256=$cedar} |
    ConvertTo-Json -Depth 6 | Set-Content -LiteralPath (Join-Path $out 'receipt.json') -Encoding utf8
