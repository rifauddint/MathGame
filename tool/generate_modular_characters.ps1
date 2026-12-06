# Generates Hatless Modular Base Characters (Bima & Lina) on the exact 92x92
# mannequin skeleton + 4 Official PixelLab Equipment Layers (head & back slots)
# aligned 1:1 on the 92x92 canvas so gear snaps seamlessly with ZERO double hats!

$ErrorActionPreference = "Stop"

$envPath = Join-Path $PSScriptRoot "..\.env"
$apiKey = ((Get-Content $envPath | Where-Object { $_ -match '^PIXELLAB_API_KEY=' } | Select-Object -First 1) -split '=', 2)[1].Trim()
$headers = @{
  Authorization  = "Bearer $apiKey"
  "Content-Type" = "application/json"
}

$outDir = Join-Path $PSScriptRoot "..\assets\sprites"
$rawBase = Join-Path $outDir "modular_raw"
$idCachePath = Join-Path $rawBase "modular_ids.json"
New-Item -ItemType Directory -Force -Path $rawBase | Out-Null

$idCache = @{}
if (Test-Path $idCachePath) {
  $loaded = Get-Content $idCachePath -Raw | ConvertFrom-Json
  foreach ($prop in $loaded.PSObject.Properties) {
    $idCache[$prop.Name] = $prop.Value
  }
}

function Save-Cache {
  $idCache | ConvertTo-Json -Depth 5 | Set-Content $idCachePath
}

function Wait-Jobs($jobList) {
  if ($jobList.Count -eq 0) { return }
  Write-Output "[WAIT] Polling $($jobList.Count) PixelLab jobs..."
  $pending = @($jobList)
  $waited = 0
  while ($pending.Count -gt 0 -and $waited -lt 360) {
    Start-Sleep -Seconds 5
    $waited += 5
    $still = @()
    foreach ($j in $pending) {
      $stRes = Invoke-RestMethod -Uri "https://api.pixellab.ai/v2/background-jobs/$($j.jobId)" -Headers $headers -Method Get
      $st = $stRes.status
      Write-Output "  [${waited}s] $($j.name): $st"
      if ($st -eq "failed" -or $st -eq "error") {
        $stRes | ConvertTo-Json -Depth 5 | Write-Output
        throw "Job failed: $($j.name)"
      }
      if ($st -ne "completed") {
        $still += $j
      }
    }
    $pending = $still
  }
  if ($pending.Count -gt 0) { throw "Timed out waiting for jobs" }
}

$targets = @(
  @{
    key   = "explorer"
    desc  = "cute chibi kid boy explorer adventurer, bare head with neat messy dark brown hair, no hat, no headwear, bright orange tunic, fluttering red cape, brown boots, vibrant tropical island RPG"
    sheet = "explorer_states_spritesheet.png"
  },
  @{
    key   = "lina"
    desc  = "cute chibi kid girl explorer math mage, bare head with cute dark brown shoulder-length hair, no hat, no headwear, bright teal tunic, fluttering lavender cape, brown boots, vibrant tropical island RPG"
    sheet = "lina_states_spritesheet.png"
  }
)

# 1. Create Hatless 92x92 Mannequin Characters
$createJobs = @()
foreach ($t in $targets) {
  if ($idCache.ContainsKey($t.key)) {
    Write-Output "[REUSE] Character $($t.key) -> $($idCache[$t.key])"
    continue
  }
  Write-Output "[CREATE] Hatless 92x92 character: $($t.key)..."
  $body = @{
    description = $t.desc
    image_size  = @{ width = 92; height = 92 }
    template_id = "mannequin"
    view        = "low top-down"
    detail      = "high detail"
    outline     = "single color black outline"
    shading     = "detailed shading"
    async_mode  = $true
  } | ConvertTo-Json -Depth 5

  $res = Invoke-RestMethod -Uri "https://api.pixellab.ai/v2/create-character-with-4-directions" -Headers $headers -Method Post -Body $body
  $idCache[$t.key] = $res.character_id
  Save-Cache
  if ($res.background_job_id) {
    $createJobs += @{ name = "create:$($t.key)"; jobId = $res.background_job_id }
  }
  Write-Output "[JOB] create:$($t.key) -> char=$($res.character_id) job=$($res.background_job_id)"
}
Wait-Jobs $createJobs

# 2. Submit 4 animation states (idle:4, walk:8, jump:4, hurt:4) + 4 Official Equipment Items on Bima!
$animSpecs = @(
  @{ state = "idle"; frames = 4; action = "gentle breathing idle standing pose" },
  @{ state = "walk"; frames = 8; action = "cheerful walking cycle" },
  @{ state = "jump"; frames = 4; action = "energetic joyful jump upward into the air with knees bent and arms up" },
  @{ state = "hurt"; frames = 4; action = "hit recoil stunned knockback hurt reaction leaning backward" }
)

function Find-AnimFrames($charData, $nameMatch) {
  foreach ($anim in $charData.animations) {
    if ($anim.display_name -eq $nameMatch -or $anim.animation_type -like "*$nameMatch*") {
      $east = $anim.directions | Where-Object { $_.direction -eq "east" } | Select-Object -First 1
      if ($east -and $east.frames.Count -gt 0) { return $east.frames }
    }
  }
  return $null
}

$animJobs = @()
foreach ($t in $targets) {
  $cid = $idCache[$t.key]
  $charData = Invoke-RestMethod -Uri "https://api.pixellab.ai/v2/characters/$cid" -Headers $headers -Method Get
  foreach ($a in $animSpecs) {
    if (Find-AnimFrames $charData $a.state) {
      Write-Output "[REUSE] $($t.key):$($a.state)"
      continue
    }
    Write-Output "[GEN] $($t.key):$($a.state)..."
    $body = @{
      character_id       = $cid
      animation_name     = $a.state
      action_description = $a.action
      mode               = "v3"
      directions         = @("east")
      frame_count        = $a.frames
      async_mode         = $true
    } | ConvertTo-Json -Depth 5
    $res = Invoke-RestMethod -Uri "https://api.pixellab.ai/v2/animate-character" -Headers $headers -Method Post -Body $body
    $jid = if ($res.background_job_ids -and $res.background_job_ids.Count -gt 0) { $res.background_job_ids[0] } else { $res.background_job_id }
    if ($jid) { $animJobs += @{ name = "$($t.key):$($a.state)"; jobId = $jid } }
  }
}

# Wait for any in-flight animation jobs on both characters before submitting Equipment (Tier 1 max 8 concurrent jobs!)
Wait-Jobs $animJobs

# Ensure all 4 animations on both characters have finished on server before submitting Equipment
$animWait = 0
while ($animWait -lt 240) {
  $doneAnims = 0
  foreach ($t in $targets) {
    $cid = $idCache[$t.key]
    $cd = Invoke-RestMethod -Uri "https://api.pixellab.ai/v2/characters/$cid" -Headers $headers -Method Get
    foreach ($a in $animSpecs) {
      if (Find-AnimFrames $cd $a.state) { $doneAnims++ }
    }
  }
  Write-Output "[ANIM-CHECK] Ready $doneAnims / 8"
  if ($doneAnims -ge 8) { break }
  Start-Sleep -Seconds 6
  $animWait += 6
}

# 3. Generate 4 Official PixelLab Modular Equipment Items on Hatless Bima (92x92)
$equipJobs = @()
$bimaId = $idCache["explorer"]
$equipSpecs = @(
  @{ key = "equip_pirate_hat"; slot = "head"; name = "Pirate Hat"; desc = "a cute dark pirate captain hat with golden star emblem and red trim" },
  @{ key = "equip_wizard_hat"; slot = "head"; name = "Wizard Hat"; desc = "a cute pointed blue wizard hat with golden stars and gold band" },
  @{ key = "equip_jetpack"; slot = "back"; name = "Jetpack"; desc = "a cute red and silver mini rocket jetpack strapped to the back" },
  @{ key = "equip_crystal_wings"; slot = "back"; name = "Crystal Wings"; desc = "a pair of glowing cyan and gold fairy crystal wings attached to the back" }
)

$eqState = Invoke-RestMethod -Uri "https://api.pixellab.ai/v2/characters/$bimaId/equipment" -Headers $headers -Method Get
$existingByName = @{}
foreach ($it in $eqState.items) {
  if ($it.name) { $existingByName[$it.name] = $it }
}

foreach ($es in $equipSpecs) {
  if ($existingByName.ContainsKey($es.name)) {
    $idCache[$es.key] = $existingByName[$es.name].item_id
    Save-Cache
    Write-Output "[REUSE] Equipment $($es.name) -> $($existingByName[$es.name].item_id)"
    continue
  }
  Write-Output "[EQUIP] Creating modular $($es.slot) item: $($es.name)..."
  $body = @{
    slot        = $es.slot
    name        = $es.name
    description = $es.desc
  } | ConvertTo-Json -Depth 5
  $res = Invoke-RestMethod -Uri "https://api.pixellab.ai/v2/characters/$bimaId/equipment/items" -Headers $headers -Method Post -Body $body
  if ($res.item_id) {
    $idCache[$es.key] = $res.item_id
    Save-Cache
  }
  if ($res.background_job_id) {
    $equipJobs += @{ name = "equip:$($es.name)"; jobId = $res.background_job_id }
  } elseif ($res.job_id) {
    $equipJobs += @{ name = "equip:$($es.name)"; jobId = $res.job_id }
  }
}

Wait-Jobs $equipJobs

# Also poll equipment readiness until all 4 items are status == ready
$eqWaited = 0
while ($eqWaited -lt 180) {
  $eqState = Invoke-RestMethod -Uri "https://api.pixellab.ai/v2/characters/$bimaId/equipment" -Headers $headers -Method Get
  $readyCount = 0
  foreach ($es in $equipSpecs) {
    $found = $eqState.items | Where-Object { $_.name -eq $es.name } | Select-Object -First 1
    if ($found -and $found.status -eq "ready" -and $found.layers.east) { $readyCount++ }
  }
  Write-Output "[EQUIP-CHECK] Ready $readyCount / $($equipSpecs.Count)"
  if ($readyCount -eq $equipSpecs.Count) { break }
  Start-Sleep -Seconds 5
  $eqWaited += 5
}

# 4. Pack Hatless Bima & Lina 736x368 Sprite Sheets (8x4 of 92x92)
Add-Type -AssemblyName System.Drawing
$cell = 92

foreach ($t in $targets) {
  $cid = $idCache[$t.key]
  $charData = Invoke-RestMethod -Uri "https://api.pixellab.ai/v2/characters/$cid" -Headers $headers -Method Get
  $cDir = Join-Path $rawBase $t.key
  New-Item -ItemType Directory -Force -Path $cDir | Out-Null

  $sheet = New-Object System.Drawing.Bitmap(($cell * 8), ($cell * 4), [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
  $g = [System.Drawing.Graphics]::FromImage($sheet)
  $g.Clear([System.Drawing.Color]::Transparent)
  $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::NearestNeighbor
  $g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::Half

  for ($row = 0; $row -lt $animSpecs.Count; $row++) {
    $st = $animSpecs[$row].state
    $cnt = $animSpecs[$row].frames
    $urls = Find-AnimFrames $charData $st
    if (-not $urls) { throw "Missing frames for $($t.key):$st" }
    for ($col = 0; $col -lt $cnt; $col++) {
      $dst = Join-Path $cDir "${st}_${col}.png"
      Invoke-WebRequest -Uri $urls[$col % $urls.Count] -OutFile $dst
      $img = [System.Drawing.Image]::FromFile($dst)
      $g.DrawImage($img, ($col * $cell), ($row * $cell), $cell, $cell)
      $img.Dispose()
    }
  }

  $sheetPath = Join-Path $outDir $t.sheet
  $sheet.Save($sheetPath, [System.Drawing.Imaging.ImageFormat]::Png)
  $g.Dispose()
  $sheet.Dispose()
  Write-Output "[PACK] Saved hatless $sheetPath (736x368)"
}

# 5. Pack 4 Official PixelLab Modular Equipment Layers (east, 92x92 each -> 368x92)!
$eqDir = Join-Path $rawBase "equipment"
New-Item -ItemType Directory -Force -Path $eqDir | Out-Null
$eqSheet = New-Object System.Drawing.Bitmap(($cell * 4), $cell, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
$eg = [System.Drawing.Graphics]::FromImage($eqSheet)
$eg.Clear([System.Drawing.Color]::Transparent)
$eg.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::NearestNeighbor
$eg.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::Half

for ($i = 0; $i -lt $equipSpecs.Count; $i++) {
  $es = $equipSpecs[$i]
  $item = $eqState.items | Where-Object { $_.name -eq $es.name } | Select-Object -First 1
  if (-not $item -or -not $item.layers.east) { throw "Missing east layer for $($es.name)" }
  $dst = Join-Path $eqDir "$($es.key)_east.png"
  Invoke-WebRequest -Uri $item.layers.east -OutFile $dst
  $img = [System.Drawing.Image]::FromFile($dst)
  $eg.DrawImage($img, ($i * $cell), 0, $cell, $cell)
  $img.Dispose()
}

$eqOut = Join-Path $outDir "hero_gear_spritesheet.png"
$eqSheet.Save($eqOut, [System.Drawing.Imaging.ImageFormat]::Png)
$eg.Dispose()
$eqSheet.Dispose()
Write-Output "[PACK] Saved 1:1 modular equipment sheet $eqOut (368x92)"
Write-Output "[ALL DONE] Modular Hatless Characters + Official PixelLab Equipment ready!"
