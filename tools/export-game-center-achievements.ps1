[CmdletBinding()]
param([string]$GodotPath = "")

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

Import-Module (Join-Path $PSScriptRoot "GodotTools.psm1") -Force
$repoRoot = Split-Path $PSScriptRoot -Parent
$artifactRoot = Join-Path $repoRoot "artifacts"
[IO.Directory]::CreateDirectory($artifactRoot) | Out-Null
$manifest = Join-Path $artifactRoot "game-center-achievements.json"
$godot = Resolve-NumblopGodot -GodotPath $GodotPath

Initialize-NumblopProject -Godot $godot -RepoRoot $repoRoot
Invoke-NumblopGodot -Godot $godot -Arguments @(
    "--headless", "--path", $repoRoot, "--script",
    "res://tools/export_game_center_achievements.gd", "--", $manifest
) -ExpectedMarker "NUMBLOP_GAME_CENTER_ACHIEVEMENTS_OK" -TimeoutSeconds 180

Write-Host $manifest
