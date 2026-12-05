# Generates 4 crisp 64x64 pixel-art game props via PixelLab Pixflux (only 4 credits!)
# and packs them into assets/sprites/props_spritesheet.png (256x64):
#   0: bounce_pad (bouncy spotted red mushroom with golden spring base)
#   1: crystal_gate (magical glowing cyan crystal barrier pillar)
#   2: island_tree (vibrant tropical island palm/berry tree scenery)
#   3: booster_ring (glowing golden-cyan star boost ring)

$ErrorActionPreference = "Stop"

$envPath = Join-Path $PSScriptRoot "..\.env"
$apiKey = ((Get-Content $envPath | Where-Object { $_ -match '^PIXELLAB_API_KEY=' } | Select-Object -First 1) -split '=', 2)[1].Trim()
$headers = @{
  Authorization  = "Bearer $apiKey"
  "Content-Type" = "application/json"
}

$outDir = Join-Path $PSScriptRoot "..\assets\sprites"
$rawDir = Join-Path $outDir "props_raw"
New-Item -ItemType Directory -Force -Path $rawDir | Out-Null

$props = @(
  @{
    name = "bounce_pad"
    desc = "cute bouncy red spotted mushroom trampoline pad with golden coil spring stem base, vibrant tropical adventure RPG platformer prop, crisp 16-bit pixel art, single color black outline, detailed shading, side view centered"
  },
  @{
    name = "crystal_gate"
    desc = "magical glowing tall cyan crystal obelisk pillar gate with ornate golden base and sparkling magic runes, vibrant tropical adventure RPG prop, crisp 16-bit pixel art, single color black outline, detailed shading, side view centered"
  },
  @{
    name = "island_tree"
    desc = "vibrant lush tropical island palm tree with emerald leaves and small golden coconuts, adventure RPG background prop, crisp 16-bit pixel art, single color black outline, detailed shading, side view centered"
  },
  @{
    name = "booster_ring"
    desc = "magical glowing golden and cyan floating star boost ring portal with bright energy sparkles, adventure platformer powerup prop, crisp 16-bit pixel art, single color black outline, detailed shading, centered"
  }
)

$apiCalls = 0
foreach ($p in $props) {
  $file = Join-Path $rawDir "$($p.name).png"
  if (Test-Path $file) {
    Write-Output "[SKIP] $($p.name).png already exists (0 credits)"
    continue
  }

  Write-Output "[GEN] Generating $($p.name).png via PixelLab Pixflux..."
  $body = @{
    description          = $p.desc
    negative_description = "blurry, photo, 3d render, text, watermark, messy background"
    image_size           = @{ width = 64; height = 64 }
    no_background        = $true
    outline              = "single color black outline"
    shading              = "detailed shading"
    detail               = "highly detailed"
  } | ConvertTo-Json -Depth 5

  $res = Invoke-RestMethod -Uri "https://api.pixellab.ai/v2/create-image-pixflux" -Headers $headers -Method Post -Body $body
  $b64 = if ($res.image.base64) { $res.image.base64 } elseif ($res.data.image.base64) { $res.data.image.base64 } else { $res.base64 }
  if ($b64 -match '^data:image\/png;base64,(.+)$') { $b64 = $Matches[1] }
  [System.IO.File]::WriteAllBytes($file, [System.Convert]::FromBase64String($b64))
  $apiCalls++
  Write-Output "[OK] Saved $file"
}

Add-Type -AssemblyName System.Drawing
$tile = 64
$sheet = New-Object System.Drawing.Bitmap(($tile * $props.Count), $tile, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
$g = [System.Drawing.Graphics]::FromImage($sheet)
$g.Clear([System.Drawing.Color]::Transparent)
$g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::NearestNeighbor
$g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::Half

for ($i = 0; $i -lt $props.Count; $i++) {
  $img = [System.Drawing.Image]::FromFile((Join-Path $rawDir "$($props[$i].name).png"))
  $g.DrawImage($img, ($i * $tile), 0, $tile, $tile)
  $img.Dispose()
}

$sheetPath = Join-Path $outDir "props_spritesheet.png"
$sheet.Save($sheetPath, [System.Drawing.Imaging.ImageFormat]::Png)
$g.Dispose()
$sheet.Dispose()

Write-Output "[DONE] Packed $sheetPath (256x64), new API calls: $apiCalls"
