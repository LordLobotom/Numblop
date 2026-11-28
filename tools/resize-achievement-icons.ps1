[CmdletBinding()]
param()

# Generates the app and Play Console icon sets from the supplied transparent PNGs in input/.

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

Add-Type -AssemblyName System.Drawing

$repoRoot = Split-Path $PSScriptRoot -Parent
$sourceRoot = Join-Path $repoRoot "input\achievements"
$storeRoot = Join-Path $repoRoot "store\achievements"
$uiRoot = Join-Path $repoRoot "ui\achievements"

$storeSize = 512
$uiSize = 192

function Write-Icon {
    param([System.Drawing.Image]$Source, [int]$Size, [string]$Destination)

    # Play Console requires a 32-bit PNG. SourceCopy keeps the alpha of the original silhouette.
    $icon = [System.Drawing.Bitmap]::new($Size, $Size, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    try {
        $canvas = [System.Drawing.Graphics]::FromImage($icon)
        try {
            $canvas.CompositingMode = [System.Drawing.Drawing2D.CompositingMode]::SourceCopy
            $canvas.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
            $canvas.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::Half
            $canvas.DrawImage($Source, 0, 0, $Size, $Size)
        }
        finally {
            $canvas.Dispose()
        }
        $icon.Save($Destination, [System.Drawing.Imaging.ImageFormat]::Png)
    }
    finally {
        $icon.Dispose()
    }
}

if (-not (Test-Path -LiteralPath $sourceRoot -PathType Container)) { throw "No originals in $sourceRoot" }
$sources = @(Get-ChildItem -LiteralPath $sourceRoot -Filter "*.png" -File | Sort-Object Name)
if ($sources.Count -eq 0) { throw "No PNG originals in $sourceRoot" }

New-Item -ItemType Directory -Force -Path $storeRoot | Out-Null
New-Item -ItemType Directory -Force -Path $uiRoot | Out-Null

foreach ($source in $sources) {
    $original = [System.Drawing.Image]::FromFile($source.FullName)
    try {
        if ($original.Width -ne $original.Height) {
            throw "Achievement icon must be square: $($source.Name)"
        }
        Write-Icon -Source $original -Size $storeSize -Destination (Join-Path $storeRoot $source.Name)
        Write-Icon -Source $original -Size $uiSize -Destination (Join-Path $uiRoot $source.Name)
    }
    finally {
        $original.Dispose()
    }
    Write-Host "  $($source.BaseName)"
}

Write-Host "$($sources.Count) icons written to store\achievements ($storeSize px) and ui\achievements ($uiSize px)."
