# 1. Fixes Bima walk row (uses clean consistent east-facing frames 0..3, 0 credits)
# 2. Generates 4-frame east-facing WALK spritesheets for Island Cat & Baby Dragon
#    (~16-20 PixelLab generations total from 1,760.95 balance)

$ErrorActionPreference = "Stop"
Add-Type -AssemblyName System.Drawing

$envPath = Join-Path $PSScriptRoot "..\.env"
$apiKey = ((Get-Content $envPath | Where-Object { $_ -match '^PIXELLAB_API_KEY=' } | Select-Object -First 1) -split '=', 2)[1].Trim()
$headers = @{
  Authorization  = "Bearer $apiKey"
  "Content-Type" = "application/json"
}

$outDir = Join-Path $PSScriptRoot "..\assets\sprites"

# --- PART A: Fix Bima walk row (0 credits!) ---
# Frames 0..3 face cleanly east; frames 4..7 turned face awkwardly -> mirror clean cycle 0,1,2,3,2,1,0,3
$bimaPath = Join-Path $outDir "explorer_states_spritesheet.png"
$bimaOrig = [System.Drawing.Bitmap]::FromFile($bimaPath)
$bimaFixed = New-Object System.Drawing.Bitmap($bimaOrig.Width, $bimaOrig.Height, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
$bg = [System.Drawing.Graphics]::FromImage($bimaFixed)
$bg.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::NearestNeighbor
$bg.DrawImage($bimaOrig, 0, 0, $bimaOrig.Width, $bimaOrig.Height)
# Clear walk row cols 4..7 and copy clean frames (0, 1, 2, 3) for smooth consistent loop
$cleanMap = @(0, 1, 2, 3, 0, 1, 2, 3)
$bg.CompositingMode = [System.Drawing.Drawing2D.CompositingMode]::SourceCopy
for ($c = 4; $c -lt 8; $c++) {
  $srcCol = $cleanMap[$c]
  $dstRect = New-Object System.Drawing.Rectangle ($c * 92), 92, 92, 92
  $srcRect = New-Object System.Drawing.Rectangle ($srcCol * 92), 92, 92, 92
  $bg.FillRectangle([System.Drawing.Brushes]::Transparent, $dstRect)
  $bg.DrawImage($bimaOrig, $dstRect, $srcRect, [System.Drawing.GraphicsUnit]::Pixel)
}
$bg.Dispose()
$bimaOrig.Dispose()
$bimaFixed.Save($bimaPath, [System.Drawing.Imaging.ImageFormat]::Png)
$bimaFixed.Dispose()
Write-Output "[FIX] Cleaned Bima walk cycle in $bimaPath (0 credits)"

# --- PART B: Generate Animated Walk Spritesheets for Cat & Baby Dragon (east, 4 frames each) ---
$rawBase = Join-Path $outDir "pets_anim_raw"
$cachePath = Join-Path $rawBase "pet_ids.json"
New-Item -ItemType Directory -Force -Path $rawBase | Out-Null

$cache = @{}
if (Test-Path $cachePath) {
  $loaded = Get-Content $cachePath -Raw | ConvertFrom-Json
  foreach ($p in $loaded.PSObject.Properties) { $cache[$p.Name] = $p.Value }
}
function Save-PetCache { $cache | ConvertTo-Json | Set-Content $cachePath }

function Wait-Jobs($jobList) {
  if ($jobList.Count -eq 0) { return }
  $pending = @($jobList)
  $waited = 0
  while ($pending.Count -gt 0 -and $waited -lt 240) {
    Start-Sleep -Seconds 5
    $waited += 5
    $still = @()
    foreach ($j in $pending) {
      $stRes = Invoke-RestMethod -Uri "https://api.pixellab.ai/v2/background-jobs/$($j.jobId)" -Headers $headers -Method Get
      $st = $stRes.status
      Write-Output "  [${waited}s] $($j.name): $st"
      if ($st -eq "failed" -or $st -eq "error") { throw "Job failed: $($j.name)" }
      if ($st -ne "completed") { $still += $j }
    }
    $pending = $still
  }
}

$petSpecs = @(
  @{
    key = "cat"
    row = 0
    desc = "cute chibi orange tabby kitten pet wearing tiny blue bandana, full body side view, vibrant 16-bit tropical island RPG companion"
    action = "cute bouncy happy walking trot cycle"
  },
  @{
    key = "dragon"
    row = 1
    desc = "cute chibi emerald green baby dragon dino pet with tiny wings and happy smile, full body side view, vibrant 16-bit tropical island RPG companion"
    action = "cute bouncy happy walking dino stomp cycle with flapping tiny wings"
  }
)

$balBefore = (Invoke-RestMethod -Uri "https://api.pixellab.ai/v2/balance" -Headers $headers).subscription.generations

$createJobs = @()
foreach ($ps in $petSpecs) {
  if ($cache.ContainsKey($ps.key)) {
    Write-Output "[REUSE] Pet $($ps.key) -> $($cache[$ps.key])"
    continue
  }
  Write-Output "[CREATE] 64x64 pet character: $($ps.key)..."
  $body = @{
    description = $ps.desc
    image_size  = @{ width = 64; height = 64 }
    view        = "side"
    detail      = "high detail"
    outline     = "single color black outline"
    shading     = "detailed shading"
    async_mode  = $true
  } | ConvertTo-Json -Depth 5
  $res = Invoke-RestMethod -Uri "https://api.pixellab.ai/v2/create-character-with-4-directions" -Headers $headers -Method Post -Body $body
  $cache[$ps.key] = $res.character_id
  Save-PetCache
  if ($res.background_job_id) { $createJobs += @{ name = "pet:$($ps.key)"; jobId = $res.background_job_id } }
}
Wait-Jobs $createJobs

$animJobs = @()
foreach ($ps in $petSpecs) {
  $cid = $cache[$ps.key]
  $cd = Invoke-RestMethod -Uri "https://api.pixellab.ai/v2/characters/$cid" -Headers $headers -Method Get
  $hasWalk = $false
  foreach ($a in $cd.animations) {
    $e = $a.directions | Where-Object { $_.direction -eq "east" } | Select-Object -First 1
    if ($e -and $e.frames.Count -gt 0) { $hasWalk = $true }
  }
  if ($hasWalk) {
    Write-Output "[REUSE] Pet walk $($ps.key)"
    continue
  }
  Write-Output "[ANIM] Generating east walk (4f) for $($ps.key)..."
  $body = @{
    character_id       = $cid
    animation_name     = "walk"
    action_description = $ps.action
    mode               = "v3"
    directions         = @("east")
    frame_count        = 4
    async_mode         = $true
  } | ConvertTo-Json -Depth 5
  $res = Invoke-RestMethod -Uri "https://api.pixellab.ai/v2/animate-character" -Headers $headers -Method Post -Body $body
  $jid = if ($res.background_job_ids -and $res.background_job_ids.Count -gt 0) { $res.background_job_ids[0] } else { $res.background_job_id }
  if ($jid) { $animJobs += @{ name = "walk:$($ps.key)"; jobId = $jid } }
}
Wait-Jobs $animJobs

# Pack pets_anim_spritesheet.png: 256x192 (4 cols x 3 rows of 64x64)
# Row 0: Cat walk (4 frames facing RIGHT/east)
# Row 1: Dragon walk (4 frames facing RIGHT/east)
# Row 2: Star Bot (from existing pets_spritesheet.png col 2, bobbing cleanly!)
$sheet = New-Object System.Drawing.Bitmap(256, 192, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
$g = [System.Drawing.Graphics]::FromImage($sheet)
$g.Clear([System.Drawing.Color]::Transparent)
$g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::NearestNeighbor
$g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::Half

foreach ($ps in $petSpecs) {
  $cid = $cache[$ps.key]
  $cd = Invoke-RestMethod -Uri "https://api.pixellab.ai/v2/characters/$cid" -Headers $headers -Method Get
  $frames = $null
  foreach ($a in $cd.animations) {
    $e = $a.directions | Where-Object { $_.direction -eq "east" } | Select-Object -First 1
    if ($e -and $e.frames.Count -gt 0) { $frames = $e.frames; break }
  }
  if (-not $frames) { throw "Missing east walk frames for $($ps.key)" }
  for ($c = 0; $c -lt 4; $c++) {
    $dst = Join-Path $rawBase "$($ps.key)_walk_$c.png"
    Invoke-WebRequest -Uri $frames[$c % $frames.Count] -OutFile $dst
    $img = [System.Drawing.Image]::FromFile($dst)
    $g.DrawImage($img, ($c * 64), ($ps.row * 64), 64, 64)
    $img.Dispose()
  }
}

# Row 2: Copy Star Bot from existing pets_spritesheet.png (col 2) across 4 frames with subtle vertical float
$oldPets = [System.Drawing.Bitmap]::FromFile((Join-Path $outDir "pets_spritesheet.png"))
$botOffsets = @(0, -2, -3, -1)
for ($c = 0; $c -lt 4; $c++) {
  $g.DrawImage(
    $oldPets,
    (New-Object System.Drawing.Rectangle ($c * 64), (128 + $botOffsets[$c]), 64, 64),
    (New-Object System.Drawing.Rectangle 128, 0, 64, 64),
    [System.Drawing.GraphicsUnit]::Pixel
  )
}
$oldPets.Dispose()

$outSheet = Join-Path $outDir "pets_anim_spritesheet.png"
$sheet.Save($outSheet, [System.Drawing.Imaging.ImageFormat]::Png)
$g.Dispose()
$sheet.Dispose()

$balAfter = (Invoke-RestMethod -Uri "https://api.pixellab.ai/v2/balance" -Headers $headers).subscription.generations
$used = [math]::Round($balBefore - $balAfter, 2)
Write-Output "[DONE] Saved $outSheet (256x192) | Token used: $used | Remaining: $balAfter / 2000"
