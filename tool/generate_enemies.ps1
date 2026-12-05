# Generates 3 crisp 64x64 pixel-art enemy/boss sprites via PixelLab Pixflux (only 3 credits!)
# packed into assets/sprites/enemies_spritesheet.png (192x64):
#   0: crab          (cute coral-red tropical beach crab facing right)
#   1: cloud_bird    (cute sky-blue fluffy winged island bird facing right)
#   2: guardian_boss (giant crowned purple crystal golem guardian boss)

$ErrorActionPreference = "Stop"

$envPath = Join-Path $PSScriptRoot "..\.env"
$apiKey = ((Get-Content $envPath | Where-Object { $_ -match '^PIXELLAB_API_KEY=' } | Select-Object -First 1) -split '=', 2)[1].Trim()
$headers = @{
  Authorization  = "Bearer $apiKey"
  "Content-Type" = "application/json"
}

$outDir = Join-Path $PSScriptRoot "..\assets\sprites"
$rawDir = Join-Path $outDir "enemies_raw"
New-Item -ItemType Directory -Force -Path $rawDir | Out-Null

$enemies = @(
  @{
    name = "crab"
    desc = "cute coral red tropical beach crab enemy with big friendly cartoon eyes and raised pincer claws, vibrant adventure RPG platformer, crisp 16-bit pixel art, single color black outline, detailed shading, side view centered"
  },
  @{
    name = "cloud_bird"
    desc = "cute sky blue and white fluffy winged cloud bird flying enemy with golden beak and friendly eyes, vibrant adventure RPG platformer, crisp 16-bit pixel art, single color black outline, detailed shading, side view facing right centered"
  },
  @{
    name = "guardian_boss"
    desc = "cute mighty purple crystal island guardian boss monster wearing a shiny golden crown with glowing cyan eyes, friendly kid-safe adventure RPG boss, crisp 16-bit pixel art, single color black outline, detailed shading, centered"
  }
)

$apiCalls = 0
foreach ($e in $enemies) {
  $file = Join-Path $rawDir "$($e.name).png"
  if (Test-Path $file) {
    Write-Output "[SKIP] $($e.name).png exists (0 credits)"
    continue
  }

  Write-Output "[GEN] Generating $($e.name).png via PixelLab Pixflux..."
  $body = @{
    description          = $e.desc
    negative_description = "scary, horror, gore, blurry, 3d render, text, watermark"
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
$sheet = New-Object System.Drawing.Bitmap(($tile * $enemies.Count), $tile, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
$g = [System.Drawing.Graphics]::FromImage($sheet)
$g.Clear([System.Drawing.Color]::Transparent)
$g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::NearestNeighbor
$g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::Half

for ($i = 0; $i -lt $enemies.Count; $i++) {
  $img = [System.Drawing.Image]::FromFile((Join-Path $rawDir "$($enemies[$i].name).png"))
  $g.DrawImage($img, ($i * $tile), 0, $tile, $tile)
  $img.Dispose()
}

$sheetPath = Join-Path $outDir "enemies_spritesheet.png"
$sheet.Save($sheetPath, [System.Drawing.Imaging.ImageFormat]::Png)
$g.Dispose()
$sheet.Dispose()

Write-Output "[DONE] Packed $sheetPath (192x64), new API calls: $apiCalls"
