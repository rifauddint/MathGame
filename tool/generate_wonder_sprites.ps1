# Generates 5 minimal PixelLab sprites (only if missing) and packs them into
# assets/sprites/wonder_spritesheet.png (320x64, 5 frames of 64x64).
# Reads PIXELLAB_API_KEY from .env so the token is never hardcoded.

$ErrorActionPreference = "Stop"

$envPath = Join-Path $PSScriptRoot "..\.env"
if (-not (Test-Path $envPath)) {
  throw ".env not found at $envPath"
}

$keyLine = Get-Content $envPath | Where-Object { $_ -match '^PIXELLAB_API_KEY=' } | Select-Object -First 1
$apiKey = ($keyLine -split '=', 2)[1].Trim()
if ([string]::IsNullOrWhiteSpace($apiKey)) {
  throw "PIXELLAB_API_KEY is empty in .env"
}

$rawDir = Join-Path $PSScriptRoot "..\assets\sprites\raw"
$outDir = Join-Path $PSScriptRoot "..\assets\sprites"
New-Item -ItemType Directory -Force -Path $rawDir | Out-Null
New-Item -ItemType Directory -Force -Path $outDir | Out-Null

$headers = @{
  Authorization  = "Bearer $apiKey"
  "Content-Type" = "application/json"
}

$sprites = @(
  @{
    name = "hero"
    desc = "cute chibi kid adventurer explorer wearing bright red cap and blue overalls, running pose facing right, cheerful Mario Wonder inspired style, vibrant colors, crisp 16-bit pixel art, full body centered"
  },
  @{
    name = "slime"
    desc = "cute bouncy emerald green tropical island slime monster with big friendly eyes and tiny crown, Mario style enemy, vibrant colors, crisp 16-bit pixel art, centered"
  },
  @{
    name = "wonder_flower"
    desc = "magical glowing wonder flower with rainbow crystal petals and cute smiling eyes, vibrant fantasy game power-up, crisp 16-bit pixel art, centered"
  },
  @{
    name = "treasure_chest"
    desc = "golden wooden pirate treasure chest overflowing with glowing blue and pink gems, vibrant adventure game goal, crisp 16-bit pixel art, centered"
  },
  @{
    name = "coin"
    desc = "shiny golden star coin collectible with bright sparkle highlight, vibrant platformer game item, crisp 16-bit pixel art, centered"
  }
)

$generatedCount = 0
foreach ($item in $sprites) {
  $outFile = Join-Path $rawDir "$($item.name).png"
  if (Test-Path $outFile) {
    Write-Output "[SKIP] $($item.name).png already exists (0 credits used)"
    continue
  }

  Write-Output "[GEN] Generating $($item.name).png via PixelLab Pixflux..."
  $body = @{
    description   = $item.desc
    image_size    = @{ width = 64; height = 64 }
    no_background = $true
  } | ConvertTo-Json -Depth 4

  $res = Invoke-RestMethod -Uri "https://api.pixellab.ai/v2/create-image-pixflux" -Headers $headers -Method Post -Body $body
  $b64 = $null
  if ($res.image -and $res.image.base64) {
    $b64 = $res.image.base64
  } elseif ($res.data -and $res.data.image -and $res.data.image.base64) {
    $b64 = $res.data.image.base64
  } elseif ($res.base64) {
    $b64 = $res.base64
  }

  if (-not $b64) {
    $res | ConvertTo-Json -Depth 5 | Write-Output
    throw "Unexpected response format for $($item.name)"
  }

  # Strip optional data URI prefix
  if ($b64 -match '^data:image\/png;base64,(.+)$') {
    $b64 = $Matches[1]
  }

  [System.IO.File]::WriteAllBytes($outFile, [System.Convert]::FromBase64String($b64))
  $generatedCount++
  Write-Output "[OK] Saved $outFile"
}

# Pack into a single 320x64 horizontal sprite sheet (5 tiles of 64x64)
Add-Type -AssemblyName System.Drawing
$tileSize = 64
$sheetWidth = $tileSize * $sprites.Count
$sheetHeight = $tileSize
$sheet = New-Object System.Drawing.Bitmap($sheetWidth, $sheetHeight, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
$g = [System.Drawing.Graphics]::FromImage($sheet)
$g.Clear([System.Drawing.Color]::Transparent)
$g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::NearestNeighbor
$g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::Half

for ($i = 0; $i -lt $sprites.Count; $i++) {
  $file = Join-Path $rawDir "$($sprites[$i].name).png"
  $img = [System.Drawing.Image]::FromFile($file)
  $g.DrawImage($img, ($i * $tileSize), 0, $tileSize, $tileSize)
  $img.Dispose()
}

$sheetPath = Join-Path $outDir "wonder_spritesheet.png"
$sheet.Save($sheetPath, [System.Drawing.Imaging.ImageFormat]::Png)
$g.Dispose()
$sheet.Dispose()

Write-Output "[DONE] Packed sprite sheet: $sheetPath ($($sheetWidth)x$($sheetHeight)), new API calls: $generatedCount"
