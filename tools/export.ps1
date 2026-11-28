[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [ValidateSet("windows", "android-debug", "android-release", "android-release-unsigned", "web")]
    [string]$Target,
    [string]$GodotPath = "",
    # android-release only: fills the keystore environment variables Godot reads, so a
    # signed bundle needs no secret in the shell. See tools/save-keystore-password.ps1.
    [string]$PasswordFile = "",
    [string]$KeystorePath = "",
    [string]$Alias = ""
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

Import-Module (Join-Path $PSScriptRoot "GodotTools.psm1") -Force

if (($PasswordFile -ne "" -or $KeystorePath -ne "" -or $Alias -ne "") -and $Target -ne "android-release") {
    throw "-PasswordFile, -KeystorePath and -Alias only apply to -Target android-release."
}

$repoRoot = Split-Path $PSScriptRoot -Parent
$buildRoot = Join-Path $repoRoot "build"
$godot = Resolve-NumblopGodot -GodotPath $GodotPath
New-Item -ItemType Directory -Path $buildRoot -Force | Out-Null
$buildIgnorePath = Join-Path $buildRoot ".gdignore"
if (-not (Test-Path -LiteralPath $buildIgnorePath -PathType Leaf)) {
    [System.IO.File]::WriteAllText($buildIgnorePath, "")
}
Initialize-NumblopProject -Godot $godot -RepoRoot $repoRoot

$presetsPath = Join-Path $repoRoot "export_presets.cfg"

function Initialize-NumblopAndroidGradle {
    $androidRoot = Join-Path $repoRoot "android"
    $gradleRoot = Join-Path $androidRoot "build"
    $versionPath = Join-Path $androidRoot ".build_version"
    if (-not (Test-Path -LiteralPath $versionPath -PathType Leaf) -or
        -not (Test-Path -LiteralPath (Join-Path $gradleRoot "build.gradle") -PathType Leaf)) {
        # Godot only installs via its CLI as part of a full export. Unpack the stock template
        # first so the SDK patch is in place before Gradle runs.
        $version = & $godot --version
        if ($LASTEXITCODE -ne 0 -or $version -notmatch '^(\d+\.\d+(?:\.\d+)?\.[^.\s]+)\.') {
            throw "Could not determine the Godot export template version."
        }
        $templateVersion = $Matches[1]
        $sourceZip = Join-Path $env:APPDATA "Godot\export_templates\$templateVersion\android_source.zip"
        if (-not (Test-Path -LiteralPath $sourceZip -PathType Leaf)) {
            throw "Install the Godot $templateVersion export templates, then retry. Missing $sourceZip."
        }
        New-Item -ItemType Directory -Path $gradleRoot -Force | Out-Null
        [System.IO.File]::WriteAllText((Join-Path $gradleRoot ".gdignore"), "")
        Expand-Archive -LiteralPath $sourceZip -DestinationPath $gradleRoot -Force
        [System.IO.File]::WriteAllText($versionPath, "$templateVersion`n")
    }

    # Re-applied on every export: the template is git-ignored and Godot may
    # overwrite it with its stock compile SDK, which is lower than our target.
    & (Join-Path $PSScriptRoot "patch-android-template.ps1")

    # The Play Games plugin needs nothing here. It is vendored in `addons/`, which is versioned,
    # and its own EditorExportPlugin injects the .aar, the Gradle dependencies, the manifest
    # meta-data and `android/build/res/values/strings.xml` at export time. The game id it writes
    # comes from `godot_play_game_services/game_id` in export_presets.cfg.
}

# Godot has no per-option command line override, so an unsigned export needs
# package/signed=false written into the preset for the duration of the build. The
# edit is scoped to the Android Release options block and the original file is
# restored verbatim afterwards, so the committed preset never drifts.
function Disable-NumblopReleaseSigning {
    param([Parameter(Mandatory)] [string]$Text)

    # Header line, then any number of non-section lines, then this preset's name.
    if ($Text -notmatch '(?m)^\[preset\.(\d+)\]\r?\n(?:[^\[\r\n]*\r?\n)*?name="Android Release"\r?$') {
        throw "Could not locate the Android Release preset in $presetsPath."
    }
    $optionsHeader = "[preset.$($Matches[1]).options]"
    $start = $Text.IndexOf($optionsHeader)
    if ($start -lt 0) {
        throw "Could not locate $optionsHeader in $presetsPath."
    }
    $next = $Text.IndexOf("`n[", $start + $optionsHeader.Length)
    $end = if ($next -lt 0) { $Text.Length } else { $next }

    $section = $Text.Substring($start, $end - $start)
    if ($section -notmatch '(?m)^package/signed=true\s*$') {
        throw "Android Release preset does not have package/signed=true; refusing to guess."
    }
    $patchedSection = [regex]::Replace(
        $section, '(?m)^package/signed=true\s*$', 'package/signed=false'
    )
    return $Text.Substring(0, $start) + $patchedSection + $Text.Substring($end)
}

$unsignReleasePreset = $false
$clearKeystoreEnvironment = $false
# Import normally above. For desktop and Web export, recovery mode keeps the Android editor
# plugin from running its export hook, which writes into a Gradle-only directory.
$nonAndroidArguments = @("--headless", "--recovery-mode", "--path", $repoRoot)

switch ($Target) {
    "windows" {
        $arguments = $nonAndroidArguments + @(
            "--export-release", "Windows Desktop", (Join-Path $buildRoot "Numblop.exe")
        )
    }
    "android-debug" {
        # The debug preset builds through Gradle too now, because a plugin cannot be linked
        # without it -- and a debug APK that cannot sign in is useless for testing Play Games.
        Initialize-NumblopAndroidGradle

        $arguments = @(
            "--headless", "--path", $repoRoot,
            "--export-debug", "Android Debug", (Join-Path $buildRoot "Numblop-debug.apk")
        )
    }
    "android-release" {
        # The parameters only ever populate process-scoped variables, which are cleared
        # in the finally block below; nothing leaks into the caller's shell.
        if ($KeystorePath -ne "") {
            [Environment]::SetEnvironmentVariable(
                "GODOT_ANDROID_KEYSTORE_RELEASE_PATH", $KeystorePath, "Process"
            )
        }

        # With the keystore known, the rest can be discovered rather than typed: the encrypted
        # password normally sits beside it under the same base name, and a keystore knows its own
        # alias. That is what lets a release export run with no arguments at all.
        $resolvedKeystore = [Environment]::GetEnvironmentVariable(
            "GODOT_ANDROID_KEYSTORE_RELEASE_PATH"
        )
        if ($PasswordFile -eq "") {
            $PasswordFile = $env:GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD_FILE
        }
        if ([string]::IsNullOrWhiteSpace($PasswordFile) `
                -and -not [string]::IsNullOrWhiteSpace($resolvedKeystore)) {
            $adjacentPassword = [System.IO.Path]::ChangeExtension($resolvedKeystore, ".pwd")
            if (Test-Path -LiteralPath $adjacentPassword -PathType Leaf) {
                $PasswordFile = $adjacentPassword
            }
        }
        if ([string]::IsNullOrWhiteSpace($PasswordFile)) {
            $PasswordFile = ""
        }
        if ($Alias -eq "" `
                -and [string]::IsNullOrWhiteSpace($env:GODOT_ANDROID_KEYSTORE_RELEASE_USER) `
                -and $PasswordFile -ne "" `
                -and -not [string]::IsNullOrWhiteSpace($resolvedKeystore)) {
            $Alias = Get-NumblopKeystoreAlias `
                -KeystorePath $resolvedKeystore -PasswordFile $PasswordFile
        }

        if ($Alias -ne "") {
            [Environment]::SetEnvironmentVariable(
                "GODOT_ANDROID_KEYSTORE_RELEASE_USER", $Alias, "Process"
            )
        }
        if ($PasswordFile -ne "") {
            [Environment]::SetEnvironmentVariable(
                "GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD",
                (Unprotect-NumblopPassword -PasswordFile $PasswordFile),
                "Process"
            )
            $clearKeystoreEnvironment = $true
        }

        foreach ($name in @(
            "GODOT_ANDROID_KEYSTORE_RELEASE_PATH",
            "GODOT_ANDROID_KEYSTORE_RELEASE_USER",
            "GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD"
        )) {
            if ([string]::IsNullOrWhiteSpace([Environment]::GetEnvironmentVariable($name))) {
                throw "$name must be set for a release AAB, or pass -KeystorePath/-Alias/-PasswordFile. See docs/RELEASES.md."
            }
        }

        Initialize-NumblopAndroidGradle

        $arguments = @(
            "--headless", "--path", $repoRoot,
            "--export-release", "Android Release", (Join-Path $buildRoot "Numblop.aab")
        )
    }
    "android-release-unsigned" {
        # Deliberately no keystore environment variables: this target exists so the
        # bundle can be built without any credential, then signed interactively with
        # tools/sign-aab.ps1.
        Initialize-NumblopAndroidGradle
        $unsignReleasePreset = $true

        $arguments = @(
            "--headless", "--path", $repoRoot,
            "--export-release", "Android Release", (Join-Path $buildRoot "Numblop.aab")
        )
    }
    "web" {
        $webRoot = Join-Path $buildRoot "web"
        $resolvedBuildRoot = [System.IO.Path]::GetFullPath($buildRoot).TrimEnd(
            [System.IO.Path]::DirectorySeparatorChar
        )
        $resolvedWebRoot = [System.IO.Path]::GetFullPath($webRoot)
        if (-not $resolvedWebRoot.StartsWith(
            "$resolvedBuildRoot$([System.IO.Path]::DirectorySeparatorChar)",
            [System.StringComparison]::OrdinalIgnoreCase
        )) {
            throw "Refusing to clean Web output outside the build directory: $resolvedWebRoot"
        }
        if (Test-Path -LiteralPath $resolvedWebRoot) {
            Remove-Item -LiteralPath $resolvedWebRoot -Recurse -Force
        }
        New-Item -ItemType Directory -Path $webRoot -Force | Out-Null
        $arguments = $nonAndroidArguments + @(
            "--export-release", "Web", (Join-Path $webRoot "index.html")
        )
    }
}

$previousGradleOptions = [Environment]::GetEnvironmentVariable("GRADLE_OPTS", "Process")
$originalPresets = $null
$previousReleaseEnvironment = @{}
try {
    # Applies to every Android target, not just release: the debug preset builds through Gradle too
    # now that the Play Games plugin has to be linked, and it hits the same Windows
    # redirected-output handle deadlock the daemon causes. A debug export that hangs for the full
    # timeout with no output is exactly what that looks like.
    if ($Target -like "android-*" -and $previousGradleOptions -notmatch 'org\.gradle\.daemon=false') {
        $scriptedGradleOptions = (($previousGradleOptions, "-Dorg.gradle.daemon=false") |
            Where-Object { -not [string]::IsNullOrWhiteSpace($_) }) -join " "
        [Environment]::SetEnvironmentVariable("GRADLE_OPTS", $scriptedGradleOptions, "Process")
    }
    if ($unsignReleasePreset) {
        # Godot validates the release keystore settings even when package/signed is false.
        # Hide inherited credentials so a partial signing setup cannot block an unsigned export.
        foreach ($name in @(
            "GODOT_ANDROID_KEYSTORE_RELEASE_PATH",
            "GODOT_ANDROID_KEYSTORE_RELEASE_USER",
            "GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD"
        )) {
            $previousReleaseEnvironment[$name] = [Environment]::GetEnvironmentVariable($name, "Process")
            [Environment]::SetEnvironmentVariable($name, $null, "Process")
        }
        $originalPresets = [System.IO.File]::ReadAllText($presetsPath)
        [System.IO.File]::WriteAllText($presetsPath, (Disable-NumblopReleaseSigning -Text $originalPresets))
        Write-Host "Android Release preset temporarily set to package/signed=false."
    }
    # A first Gradle run downloads the plugin and dependencies and outlasts the
    # timeout that is generous for every other target.
    # Every Android target builds through Gradle now that the Play Games plugin is linked, and a
    # first build downloads play-services and its transitive dependencies.
    $exportTimeoutSeconds = if ($Target -like "android-*") { 1800 } else { 600 }
    Invoke-NumblopGodot -Godot $godot -Arguments $arguments -TimeoutSeconds $exportTimeoutSeconds
}
finally {
    [Environment]::SetEnvironmentVariable("GRADLE_OPTS", $previousGradleOptions, "Process")
    foreach ($name in $previousReleaseEnvironment.Keys) {
        [Environment]::SetEnvironmentVariable($name, $previousReleaseEnvironment[$name], "Process")
    }
    if ($clearKeystoreEnvironment) {
        [Environment]::SetEnvironmentVariable(
            "GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD", $null, "Process"
        )
    }
    if ($null -ne $originalPresets) {
        [System.IO.File]::WriteAllText($presetsPath, $originalPresets)
        Write-Host "Restored $presetsPath."
    }
}

if ($Target -eq "android-release-unsigned") {
    Write-Host ""
    Write-Host "Unsigned bundle ready. Sign it with:" -ForegroundColor Cyan
    Write-Host "  tools/sign-aab.ps1"
    Write-Host ("  (add -KeystorePath/-Alias/-PasswordFile only when they cannot be " +
        "discovered; see docs/RELEASES.md)")
}
