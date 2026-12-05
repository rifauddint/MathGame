# Generates 3 original Math Characters (Bima, Lina, Robo-Pi) with 4-frame walk cycles
# facing RIGHT (east) via PixelLab API v2, skipping any cached files to save tokens.
# Packs into assets/sprites/characters_spritesheet.png (256x192: 4 frames x 3 characters of 64x64).

$ErrorActionPreference = "Stop"

$envPath = Join-Path $PSScriptRoot "..\.env"
$keyLine = Get-Content $envPath | Where-Object { $_ -match '^PIXELLAB_API_KEY=' } | Select-Object -First 1
$apiKey = ($keyLine -split '=', 2)[1].Trim()

$rawDir = Join-Path $PSScriptRoot "..\assets\sprites\characters_raw"
$outDir = Join-Path $PSScriptRoot "..\assets\sprites"
New-Item -ItemType Directory -Force -Path $rawDir | Out-Null
New-Item -ItemType Directory -Force -Path $outDir | Out-Null

$headers = @{
  Authorization  = "Bearer $apiKey"
  "Content-Type" = "application/json"
}

$characters = @(
  @{
    id   = "bima"
    desc = "cute chibi young schoolboy math explorer wearing bright teal adventure vest, yellow goggles on dark spiky hair, orange backpack, cheerful smile, vibrant 16-bit pixel art, full body side view facing right"
  },
  @{
    id   = "lina"
    desc = "cute chibi young girl math wizard wearing purple starry hat with golden star badge, bright cyan cloak, cheerful smile, vibrant 16-bit pixel art, full body side view facing right"
  },
  @{
    id   = "robopi"
    desc = "cute chibi friendly round cyan and gold math helper robot with glowing smiling digital eyes, golden antenna, little walking legs, vibrant 16-bit pixel art, full body side view facing right"
  }
)

$neg = "mario, luigi, mustache, red cap, letter M, plumber, overalls, blurry, text, watermark"
$apiCalls = 0

function Save-Base64Png($b64, $path) {
  if ($b64 -match '^data:image\/png;base64,(.+)$') {
    $b64 = $Matches[1]
  }
  [System.IO.File]::WriteAllBytes($path, [System.Convert]::FromBase64String($b64))
}

foreach ($char in $characters) {
  $baseFile = Join-Path $rawDir "$($char.id)_base.png"
  if (-not (Test-Path $baseFile)) {
    Write-Output "[GEN] Base sprite: $($char.id)..."
    $body = @{
      description          = $char.desc
      negative_description = $neg
      image_size           = @{ width = 64; height = 64 }
      view                 = "side"
      direction            = "east"
      no_background        = $true
    } | ConvertTo-Json -Depth 5

    $res = Invoke-RestMethod -Uri "https://api.pixellab.ai/v2/create-image-pixflux" -Headers $headers -Method Post -Body $body
    $b64 = if ($res.image.base64) { $res.image.base64 } elseif ($res.data.image.base64) { $res.data.image.base64 } else { $res.base64 }
    Save-Base64Png $b64 $baseFile
    $apiCalls++
    Write-Output "[OK] Saved $baseFile"
  } else {
    Write-Output "[SKIP] $baseFile exists (0 credits)"
  }

  $frame0 = Join-Path $rawDir "$($char.id)_walk_0.png"
  $frame3 = Join-Path $rawDir "$($char.id)_walk_3.png"
  if (-not ((Test-Path $frame0) -and (Test-Path $frame3))) {
    Write-Output "[GEN] 4-frame walk cycle: $($char.id)..."
    $refB64 = [System.Convert]::ToBase64String([System.IO.File]::ReadAllBytes($baseFile))
    $animBody = @{
      image_size           = @{ width = 64; height = 64 }
      description          = $char.desc
      negative_description = $neg
      action               = "cheerful walking cycle"
      n_frames             = 4
      view                 = "side"
      direction            = "east"
      reference_image      = @{
        type   = "base64"
        base64 = $refB64
        format = "png"
      }
    } | ConvertTo-Json -Depth 6

    $animRes = Invoke-RestMethod -Uri "https://api.pixellab.ai/v2/animate-with-text" -Headers $headers -Method Post -Body $animBody
    $images = if ($animRes.images) { $animRes.images } elseif ($animRes.data.images) { $animRes.data.images } else { $null }
    if (-not $images -or $images.Count -lt 4) {
      $animRes | ConvertTo-Json -Depth 5 | Write-Output
      throw "Unexpected animate-with-text response for $($char.id)"
    }
    for ($f = 0; $f -lt 4; $f++) {
      $fb64 = if ($images[$f].base64) { $images[$f].base64 } else { $images[$f] }
      $fPath = Join-Path $rawDir "$($char.id)_walk_$f.png"
      Save-Base64Png $fb64 $fPath
    }
    $apiCalls++
    Write-Output "[OK] Saved 4 walk frames for $($char.id)"
  } else {
    Write-Output "[SKIP] Walk frames for $($char.id) exist (0 credits)"
  }
}

# Pack into 256x192 sprite sheet (4 cols x 3 rows of 64x64)
Add-Type -AssemblyName System.Drawing
$tile = 64
$sheet = New-Object System.Drawing.Bitmap(($tile * 4), ($tile * $characters.Count), [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
$g = [System.Drawing.Graphics]::FromImage($sheet)
$g.Clear([System.Drawing.Color]::Transparent)
$g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::NearestNeighbor
$g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::Half

for ($row = 0; $row -lt $characters.Count; $row++) {
  $cid = $characters[$row].id
  for ($col = 0; $col -lt 4; $col++) {
    $fPath = Join-Path $rawDir "${cid}_walk_${col}.png"
    $img = [System.Drawing.Image]::FromFile($fPath)
    $g.DrawImage($img, ($col * $tile), ($row * $tile), $tile, $tile)
    $img.Dispose()
  }
}

$sheetPath = Join-Path $outDir "characters_spritesheet.png"
$sheet.Save($sheetPath, [System.Drawing.Imaging.ImageFormat]::Png)
$g.Dispose()
$sheet.Dispose()

Write-Output "[DONE] Packed $sheetPath (256x192), new API calls: $apiCalls"
