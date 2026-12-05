# Generates 1 seamless PixelLab 320x180 pixel-art sidescroller sky backdrop +
# 3 palette-matched PixelLab Map Objects (gate_arch, grass_tree, cloud_platform)
# using island_ground_tileset.png as color_image for 100% style consistency!
# Total: only 4 API calls (cached on disk, 0 runtime calls).

$ErrorActionPreference = "Stop"

$envPath = Join-Path $PSScriptRoot "..\.env"
$apiKey = ((Get-Content $envPath | Where-Object { $_ -match '^PIXELLAB_API_KEY=' } | Select-Object -First 1) -split '=', 2)[1].Trim()
$headers = @{
  Authorization  = "Bearer $apiKey"
  "Content-Type" = "application/json"
}

$outDir = Join-Path $PSScriptRoot "..\assets\sprites"
$rawDir = Join-Path $outDir "world_art_raw"
New-Item -ItemType Directory -Force -Path $rawDir | Out-Null

$tilesetB64 = [System.Convert]::ToBase64String([System.IO.File]::ReadAllBytes((Join-Path $outDir "island_ground_tileset.png")))
$apiCalls = 0

function Save-B64Png($b64, $path) {
  if ($b64 -match '^data:image\/png;base64,(.+)$') { $b64 = $Matches[1] }
  [System.IO.File]::WriteAllBytes($path, [System.Convert]::FromBase64String($b64))
}

# 1. Pixel-art Sidescroller Sky & Distant Tropical Islands Backdrop (320x180)
$skyPath = Join-Path $outDir "wonder_sky_bg.png"
if (-not (Test-Path $skyPath)) {
  Write-Output "[GEN] Generating 320x180 pixel-art sky backdrop..."
  $skyBody = @{
    description          = "vibrant 16-bit pixel art side-scrolling adventure platformer sky background, bright azure blue sky gradient, fluffy pixel art white clouds, distant lush green tropical islands and soft mountains on the lower horizon, cheerful Mario Wonder and Yoshi Island inspired retro RPG atmosphere, clean flat pixel shading, no foreground ground, no characters"
    negative_description = "blurry, 3d render, characters, UI, text, watermark, dark, gloomy, foreground floor"
    image_size           = @{ width = 320; height = 180 }
    view                 = "side"
    no_background        = $false
  } | ConvertTo-Json -Depth 5

  $skyRes = Invoke-RestMethod -Uri "https://api.pixellab.ai/v2/create-image-pixflux-background" -Headers $headers -Method Post -Body $skyBody
  $b64 = if ($skyRes.image.base64) { $skyRes.image.base64 } elseif ($skyRes.data.image.base64) { $skyRes.data.image.base64 } else { $skyRes.base64 }
  Save-B64Png $b64 $skyPath
  $apiCalls++
  Write-Output "[OK] Saved $skyPath"
} else {
  Write-Output "[SKIP] $skyPath exists (0 credits)"
}

# 2. 3 Palette-matched PixelLab Map Objects (/v2/map-objects)
$objects = @(
  @{
    name = "gate_arch"
    w = 64; h = 96
    desc = "tall magical glowing cyan crystal barrier gate pillar set in carved sandstone and gold base, single tall obelisk gate for 2D sidescroller platformer, flat solid pixel art shading matching lush green grass and sandstone tileset, side view, transparent background"
  },
  @{
    name = "grass_tree"
    w = 64; h = 64
    desc = "cute lush rounded tropical leafy tree with bright emerald green foliage and small colorful blossoms, clean brown trunk ending flat at bottom with NO sand mound, 16-bit sidescroller pixel art matching sandstone and green grass tileset, side view, transparent background"
  },
  @{
    name = "cloud_platform"
    w = 96; h = 32
    desc = "fluffy white and soft sky-blue pixel art floating cloud platform with flat walkable top surface and crisp dark pixel outline, 16-bit sidescroller game platform, side view, transparent background"
  }
)

$objJobs = @()
foreach ($o in $objects) {
  $dst = Join-Path $outDir "$($o.name).png"
  if (Test-Path $dst) {
    Write-Output "[SKIP] $dst exists (0 credits)"
    continue
  }

  Write-Output "[GEN] Submitting Map Object: $($o.name) ($($o.w)x$($o.h))..."
  $body = @{
    description = $o.desc
    image_size  = @{ width = $o.w; height = $o.h }
    view        = "side"
    outline     = "single color outline"
    shading     = "basic shading"
    detail      = "medium detail"
    color_image = @{
      type   = "base64"
      base64 = $tilesetB64
      format = "png"
    }
  } | ConvertTo-Json -Depth 5

  $res = Invoke-RestMethod -Uri "https://api.pixellab.ai/v2/map-objects" -Headers $headers -Method Post -Body $body
  $objId = $res.object_id
  $jobId = $res.background_job_id
  $apiCalls++
  Write-Output "[JOB] $($o.name) -> obj=$objId job=$jobId"
  $objJobs += @{ name = $o.name; objectId = $objId; jobId = $jobId; dst = $dst }
}

# Poll async map-object jobs
$pending = @($objJobs)
$waited = 0
while ($pending.Count -gt 0 -and $waited -lt 180) {
  Start-Sleep -Seconds 4
  $waited += 4
  $still = @()
  foreach ($j in $pending) {
    $stRes = Invoke-RestMethod -Uri "https://api.pixellab.ai/v2/background-jobs/$($j.jobId)" -Headers $headers -Method Get
    $st = $stRes.status
    Write-Output "  [$waited`s] $($j.name): $st"
    if ($st -eq "failed" -or $st -eq "error") {
      $stRes | ConvertTo-Json -Depth 5 | Write-Output
      throw "Map object job failed for $($j.name)"
    }
    if ($st -ne "completed") {
      $still += $j
    }
  }
  $pending = $still
}

foreach ($j in $objJobs) {
  $objRes = Invoke-RestMethod -Uri "https://api.pixellab.ai/v2/map-objects/$($j.objectId)" -Headers $headers -Method Get
  $b64 = $null
  $url = $null
  if ($objRes.image -and $objRes.image.base64) { $b64 = $objRes.image.base64 }
  elseif ($objRes.image -and $objRes.image.url) { $url = $objRes.image.url }
  elseif ($objRes.image_url) { $url = $objRes.image_url }
  elseif ($objRes.url) { $url = $objRes.url }

  if ($b64) {
    Save-B64Png $b64 $j.dst
    Write-Output "[OK] Saved $($j.dst)"
  } elseif ($url) {
    for ($try = 1; $try -le 4; $try++) {
      try {
        Invoke-WebRequest -Uri $url -OutFile $j.dst
        break
      } catch {
        if ($try -eq 4) { throw }
        Start-Sleep -Seconds (2 * $try)
      }
    }
    Write-Output "[OK] Downloaded $($j.dst)"
  } else {
    $objRes | ConvertTo-Json -Depth 5 | Write-Output
    throw "Could not extract image for $($j.name)"
  }
}

Write-Output "[DONE] Total new API calls: $apiCalls"
