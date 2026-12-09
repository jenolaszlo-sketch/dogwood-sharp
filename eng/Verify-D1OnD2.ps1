#!/usr/bin/env pwsh
# Apply version-aware controls to a disposable copy of the historical D1 harness.
param(
    [Parameter(Mandatory)][ValidateSet('win-x64', 'linux-x64', 'osx-arm64')]
    [string] $RuntimeIdentifier,
    [switch] $Valgrind
)

$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $true
Set-StrictMode -Version Latest

function Replace-Control([string] $Text, [string] $Original, [string] $Adapted) {
    if ([regex]::Matches($Text, [regex]::Escape($Original)).Count -ne 1) {
        throw "Expected exactly one historical control matching $Original"
    }
    return $Text.Replace($Original, $Adapted)
}

$root = Split-Path $PSScriptRoot -Parent
$historical = 'docs/reviews/d1-qualification/harness'
$output = 'artifacts/d2-r1-d1-regression'
# The original runner and project references depend on the directory depth.
$copy = Join-Path $root "$output/source/harness"
Push-Location $root
try {
    $tracked = @(git ls-files -- "$historical/")
    if ($tracked.Count -eq 0) { throw 'The preserved D1 harness is missing.' }
    foreach ($file in $tracked) {
        $destination = Join-Path $copy $file.Substring($historical.Length + 1)
        New-Item -ItemType Directory -Force -Path (Split-Path -Parent $destination) | Out-Null
        Copy-Item -LiteralPath $file -Destination $destination -Force
    }

    $probe = Join-Path $copy 'native/abi_probe.c'
    $source = [IO.File]::ReadAllText($probe)
    $source = Replace-Control $source '    reject("reject_operation_two", ABI_VERSION, 2, "{}", 2, 3);' @'
    reject("reject_unsupported_operation_nine", ABI_VERSION, 9, "{}", 2, 3);
    reject("operation_two_requires_d2_request", ABI_VERSION, 2, "{}", 2, 5);
    reject("operation_two_rejects_empty_input", ABI_VERSION, 2, "", 0, 1);
    {
        const char request[] = "{\"source\":\"\",\"policySchema\":\"\",\"distincter\":\"compat\"}";
        dw_buffer buffer = {NULL, 0};
        uint32_t status = call(ABI_VERSION, 2, request, sizeof request - 1u, &buffer);
        check(status == 0 && body_contains(&buffer, "\"validationPassed\":true") &&
              body_contains(&buffer, "\"artifactsExported\":false") &&
              !body_contains(&buffer, "\"cedarPolicyText\""), "operation_two_validates_without_export");
        release(&buffer);
        check(slot_empty(&buffer), "operation_two_free_resets");
    }
'@
    $source = Replace-Control $source '    reject("reject_operation_precedes_input", ABI_VERSION, 2, "", 0, 3);' @'
    reject("reject_operation_precedes_input", ABI_VERSION, 9, "", 0, 3);
    reject("reject_unknown_operation_precedes_request_ceiling", ABI_VERSION, 9, NULL, REQUEST_LIMIT + 1u, 3);
'@
    [IO.File]::WriteAllText($probe, $source)

    $differential = Join-Path $copy 'differential.py'
    $source = [IO.File]::ReadAllText($differential)
    $source = Replace-Control $source '        ("wire-operation-2", 2, b''{}'', 3, None),' @'
        ("wire-operation-9", 9, b'{}', 3, None),
        ("wire-operation-2-envelope", 2, b'{}', 5, None),
'@
    [IO.File]::WriteAllText($differential, $source)

    $managed = Join-Path $copy 'managed/Program.cs'
    $source = [IO.File]::ReadAllText($managed)
    $source = Replace-Control $source '        Ensure(exported.SequenceEqual(expectedTypes),' @'
        var d2Types = new[]
        {
            "DogwoodSharp.DogwoodContextFieldCollision",
            "DogwoodSharp.DogwoodFailureCategory",
            "DogwoodSharp.DogwoodLoweredPolicySet",
            "DogwoodSharp.DogwoodSchema",
            "DogwoodSharp.DogwoodStage",
            "DogwoodSharp.DogwoodStageError",
            "DogwoodSharp.DogwoodValidationResult",
            "DogwoodSharp.PolicyRuleMapping",
            "DogwoodSharp.PolicyValidationCategory",
            "DogwoodSharp.PolicyValidationFinding",
        };
        Ensure(exported.SequenceEqual(expectedTypes.Concat(d2Types).OrderBy(name => name, StringComparer.Ordinal)),
'@
    $d1Members = 'new[] { "GetNativeVersion", "MaximumSourceBytes", "Parse" }'
    $d2Members = 'new[] { "GetNativeVersion", "Lower", "MaximumSourceBytes", "Parse", "Validate" }'
    $source = Replace-Control $source $d1Members $d2Members
    [IO.File]::WriteAllText($managed, $source)

    # G3-ALIGN-02/ECR-04: the producer pin moved to dogwood-language 1.2.1 @
    # 0fd0c6c7 (Cedar exactly 4.14.0). The preserved D1 harness hardcodes the
    # original 929f49e7 / 1.1.2 / 4.11.0 identity in every copy site; repoint
    # them at the aligned identity recorded in the built native manifest, and
    # regenerate the oracle lockfile so the differential compares the same
    # upstream revision as the production bridge.
    $manifest = Get-Content -Raw -LiteralPath (
        Join-Path $root "artifacts/native/runtimes/$RuntimeIdentifier/native/dogwoodsharp-native.json") |
        ConvertFrom-Json
    $oldRevision = '929f49e7305534ac61ef06cf8e47269c596dc851'
    $revision = $manifest.dogwoodRevision
    $dogwoodVersion = $manifest.dogwoodVersion
    $cedarVersion = $manifest.cedarVersion
    if ($revision -eq $oldRevision) { throw 'The aligned pin is not recorded in the built manifest.' }

    function Replace-InCopy([string] $RelativePath, [string[]] $Originals, [string[]] $Adapteds) {
        $file = Join-Path $copy $RelativePath
        $text = [IO.File]::ReadAllText($file)
        for ($i = 0; $i -lt $Originals.Count; $i++) {
            $text = Replace-Control $text $Originals[$i] $Adapteds[$i]
        }
        [IO.File]::WriteAllText($file, $text)
    }

    Replace-InCopy 'run-all.ps1' @(
        "dogwoodRevision = '$oldRevision'"
        "dogwoodVersion = '1.1.2'"
        "cedarVersion = '4.11.0'"
    ) @(
        "dogwoodRevision = '$revision'"
        "dogwoodVersion = '$dogwoodVersion'"
        "cedarVersion = '$cedarVersion'"
    )
    Replace-InCopy 'managed/Program.cs' @(
        'private const string DogwoodRevision = "' + $oldRevision + '";'
        '["dogwoodVersion"] = "1.1.2",'
        '["cedarVersion"] = "4.11.0",'
        '"1.1.2", "4.11.0", "1.99.1", target);'
    ) @(
        'private const string DogwoodRevision = "' + $revision + '";'
        '["dogwoodVersion"] = "' + $dogwoodVersion + '",'
        '["cedarVersion"] = "' + $cedarVersion + '",'
        '"' + $dogwoodVersion + '", "' + $cedarVersion + '", "1.99.1", target);'
    )
    Replace-InCopy 'native/abi_probe.c' @(
        '"\"dogwoodRevision\":\"' + $oldRevision + '\""'
        '"\"dogwoodVersion\":\"1.1.2\""'
        '"\"cedarVersion\":\"4.11.0\""'
    ) @(
        '"\"dogwoodRevision\":\"' + $revision + '\""'
        '"\"dogwoodVersion\":\"' + $dogwoodVersion + '\""'
        '"\"cedarVersion\":\"' + $cedarVersion + '\""'
    )
    Replace-InCopy 'native/fake_bridge.c' @(
        'const char *revision = "' + $oldRevision + '";'
        'const char *dogwood = "1.1.2";'
        'const char *cedar = "4.11.0";'
        '"\"dogwoodRevision\":\"' + $oldRevision + '\","'
        '"\"dogwoodVersion\":\"1.1.2\","'
        '"\"cedarVersion\":\"4.11.0\","'
    ) @(
        'const char *revision = "' + $revision + '";'
        'const char *dogwood = "' + $dogwoodVersion + '";'
        'const char *cedar = "' + $cedarVersion + '";'
        '"\"dogwoodRevision\":\"' + $revision + '\","'
        '"\"dogwoodVersion\":\"' + $dogwoodVersion + '\","'
        '"\"cedarVersion\":\"' + $cedarVersion + '\","'
    )
    Replace-InCopy 'differential.py' @(
        '"dogwoodRevision": "' + $oldRevision + '",'
        '"dogwoodVersion": "1.1.2",'
        '"cedarVersion": "4.11.0",'
    ) @(
        '"dogwoodRevision": "' + $revision + '",'
        '"dogwoodVersion": "' + $dogwoodVersion + '",'
        '"cedarVersion": "' + $cedarVersion + '",'
    )
    Replace-InCopy 'oracle/src/main.rs' @(
        'dogwood_revision: "' + $oldRevision + '",'
    ) @(
        'dogwood_revision: "' + $revision + '",'
    )
    Replace-InCopy 'oracle/Cargo.toml' @(
        'rev = "' + $oldRevision + '"'
    ) @(
        'rev = "' + $revision + '"'
    )
    Replace-InCopy 'aot/Program.cs' @(
        'private const string Revision = "' + $oldRevision + '";'
        '"1.1.2", "4.11.0", "1.99.1", target),'
    ) @(
        'private const string Revision = "' + $revision + '";'
        '"' + $dogwoodVersion + '", "' + $cedarVersion + '", "1.99.1", target),'
    )
    Remove-Item -LiteralPath (Join-Path $copy 'oracle/Cargo.lock') -Force
    & (Get-Command cargo).Source generate-lockfile --manifest-path (Join-Path $copy 'oracle/Cargo.toml')

    $options = @{
        RuntimeIdentifier = $RuntimeIdentifier
        AssetsRoot = Join-Path $root 'artifacts/native'
        OutputRoot = $output
        SkipNativeBuild = $true
        Valgrind = $Valgrind
    }
    & (Join-Path $copy 'run-all.ps1') @options
}
finally {
    Pop-Location
}
