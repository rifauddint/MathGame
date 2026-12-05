# Generates 2 PixelLab 32x32 sidescroller tilesets (mode=standard -> only 1 generation each!)
# and saves them to assets/sprites/island_ground_tileset.png and sky_platform_tileset.png.

$ErrorActionPreference = "Stop"

$envPath = Join-Path $PSScriptRoot "..\.env"
$apiKey = ((Get-Content $envPath | Where-Object { $_ -match '^PIXELLAB_API_KEY=' } | Select-Object -First 1) -split '=', 2)[1].Trim()
$headers = @{
  Authorization  = "Bearer $apiKey"
  "Content-Type" = "application/json"
}

$outDir = Join-Path $PSScriptRoot "..\assets\sprites"
$metaDir = Join-Path $outDir "tilesets_raw"
New-Item -ItemType Directory -Force -Path $metaDir | Out-Null

$specs = @(
  @{
    name = "island_ground"
    lower = "warm tropical island earthy brick and sandstone terrain with subtle carved details, vibrant adventure RPG"
    top = "lush bright emerald green grass turf with tiny flowers and overhanging moss"
    trans = 0.5
  },
  @{
    name = "sky_platform"
    lower = "magical floating sky stone brick platform with bright cyan crystal inlays and gold trim, vibrant adventure RPG"
    top = "glowing turquoise crystal trim and sparkling teal moss top"
    trans = 0.25
  }
)

$jobs = @()
$apiCalls = 0

foreach ($s in $specs) {
  $outPng = Join-Path $outDir "$($s.name)_tileset.png"
  if (Test-Path $outPng) {
    Write-Output "[SKIP] $outPng already exists (0 credits)"
    continue
  }

  Write-Output "[GEN] Creating 32x32 sidescroller tileset: $($s.name)..."
  $body = @{
    lower_description      = $s.lower
    transition_description = $s.top
    transition_size        = $s.trans
    tile_size              = @{ width = 32; height = 32 }
    mode                   = "standard"
    enhance                = $true
  } | ConvertTo-Json -Depth 5

  $res = Invoke-RestMethod -Uri "https://api.pixellab.ai/v2/create-tileset-sidescroller" -Headers $headers -Method Post -Body $body
  $tid = $res.tileset_id
  $jid = $res.background_job_id
  Write-Output "[JOB] $($s.name) -> tileset=$tid job=$jid"
  $jobs += @{ name = $s.name; tilesetId = $tid; jobId = $jid }
  $apiCalls++
}

# Poll until completed
$pending = @($jobs)
$waited = 0
while ($pending.Count -gt 0 -and $waited -lt 240) {
  Start-Sleep -Seconds 5
  $waited += 5
  $still = @()
  foreach ($j in $pending) {
    $stRes = Invoke-RestMethod -Uri "https://api.pixellab.ai/v2/background-jobs/$($j.jobId)" -Headers $headers -Method Get
    $st = $stRes.status
    Write-Output "  [$waited`s] $($j.name): $st"
    if ($st -eq "failed" -or $st -eq "error") {
      $stRes | ConvertTo-Json -Depth 5 | Write-Output
      throw "Tileset job failed for $($j.name)"
    }
    if ($st -ne "completed") {
      $still += $j
    }
  }
  $pending = $still
}

# Fetch tileset metadata & download spritesheet PNG
foreach ($j in $jobs) {
  $ts = Invoke-RestMethod -Uri "https://api.pixellab.ai/v2/tilesets-sidescroller/$($j.tilesetId)" -Headers $headers -Method Get
  $ts | ConvertTo-Json -Depth 6 | Set-Content (Join-Path $metaDir "$($j.name)_meta.json")

  $imgUrl = $null
  if ($ts.tileset_image -and $ts.tileset_image.url) { $imgUrl = $ts.tileset_image.url }
  elseif ($ts.image_url) { $imgUrl = $ts.image_url }
  elseif ($ts.spritesheet_url) { $imgUrl = $ts.spritesheet_url }
  elseif ($ts.preview_url) { $imgUrl = $ts.preview_url }

  $outPng = Join-Path $outDir "$($j.name)_tileset.png"
  if ($imgUrl) {
    for ($try = 1; $try -le 4; $try++) {
      try {
        Invoke-WebRequest -Uri $imgUrl -OutFile $outPng
        break
      } catch {
        if ($try -eq 4) { throw }
        Start-Sleep -Seconds (2 * $try)
      }
    }
    Write-Output "[OK] Downloaded $outPng from $imgUrl"
  } else {
    Write-Output "[WARN] Could not auto-detect image URL; check $($j.name)_meta.json"
    $ts | ConvertTo-Json -Depth 4 | Write-Output
  }
}

Write-Output "[DONE] Total API calls: $apiCalls"
