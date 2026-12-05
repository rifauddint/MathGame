# Creates Lina & Robo-Pi using the EXACT SAME 92x92 mannequin style as Bima
# (f90bb717-0363-4724-a8d1-14820c186a4b), generates 4 states (idle, walk, jump, hurt)
# facing east, and packs each into a 736x368 sprite sheet (8 cols x 4 rows of 92x92).

$ErrorActionPreference = "Stop"

$envPath = Join-Path $PSScriptRoot "..\.env"
$apiKey = ((Get-Content $envPath | Where-Object { $_ -match '^PIXELLAB_API_KEY=' } | Select-Object -First 1) -split '=', 2)[1].Trim()
$headers = @{
  Authorization  = "Bearer $apiKey"
  "Content-Type" = "application/json"
}

$outDir = Join-Path $PSScriptRoot "..\assets\sprites"
$rawBase = Join-Path $outDir "unified_raw"
$idCachePath = Join-Path $rawBase "character_ids.json"
New-Item -ItemType Directory -Force -Path $rawBase | Out-Null

$idCache = @{}
if (Test-Path $idCachePath) {
  $loaded = Get-Content $idCachePath -Raw | ConvertFrom-Json
  foreach ($prop in $loaded.PSObject.Properties) {
    $idCache[$prop.Name] = $prop.Value
  }
}

$targets = @(
  @{
    id   = "lina"
    desc = "cute chibi kid girl explorer math mage wearing pointed purple hat with gold band, bright teal tunic, fluttering lavender cape, brown boots, vibrant tropical island RPG"
  },
  @{
    id   = "robopi"
    desc = "cute chibi friendly humanoid helper robot explorer wearing sleek cyan and gold helmet with glowing blue eyes, teal metal tunic, tiny backpack, vibrant tropical island RPG"
  }
)

$apiCalls = 0
$createJobs = @()

# 1. Create missing characters with IDENTICAL 92x92 mannequin style as Bima
foreach ($t in $targets) {
  $sheetPath = Join-Path $outDir "$($t.id)_states_spritesheet.png"
  if (Test-Path $sheetPath) {
    Write-Output "[SKIP] $sheetPath already exists (0 credits)"
    continue
  }
  if ($idCache.ContainsKey($t.id)) {
    Write-Output "[REUSE] Character $($t.id) -> $($idCache[$t.id]) (0 credits)"
    continue
  }

  Write-Output "[CREATE] Creating 92x92 mannequin character: $($t.id)..."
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
  $charId = $res.character_id
  $jobId = $res.background_job_id
  if (-not $charId) {
    $res | ConvertTo-Json -Depth 5 | Write-Output
    throw "No character_id returned for $($t.id)"
  }
  $idCache[$t.id] = $charId
  $idCache | ConvertTo-Json | Set-Content $idCachePath
  $apiCalls++
  if ($jobId) {
    $createJobs += @{ name = "create:$($t.id)"; jobId = $jobId }
  }
  Write-Output "[JOB] create:$($t.id) -> char=$charId job=$jobId"
}

function Wait-Jobs($jobList) {
  if ($jobList.Count -eq 0) { return }
  Write-Output "[WAIT] Polling $($jobList.Count) PixelLab jobs..."
  $pending = @($jobList)
  $waited = 0
  while ($pending.Count -gt 0 -and $waited -lt 300) {
    Start-Sleep -Seconds 5
    $waited += 5
    $still = @()
    foreach ($j in $pending) {
      $stRes = Invoke-RestMethod -Uri "https://api.pixellab.ai/v2/background-jobs/$($j.jobId)" -Headers $headers -Method Get
      $st = $stRes.status
      Write-Output "  [$waited`s] $($j.name): $st"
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

Wait-Jobs $createJobs

# 2. Submit all 4 states (idle:4, walk:8, jump:4, hurt:4) for each character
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
  $sheetPath = Join-Path $outDir "$($t.id)_states_spritesheet.png"
  if (Test-Path $sheetPath) { continue }

  $cid = $idCache[$t.id]
  $charData = Invoke-RestMethod -Uri "https://api.pixellab.ai/v2/characters/$cid" -Headers $headers -Method Get

  foreach ($a in $animSpecs) {
    $existing = Find-AnimFrames $charData $a.state
    if ($existing) {
      Write-Output "[REUSE] $($t.id):$($a.state) already on account (0 credits)"
      continue
    }
    Write-Output "[GEN] $($t.id):$($a.state) (east, $($a.frames)f)..."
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
    $animJobs += @{ name = "$($t.id):$($a.state)"; jobId = $jid }
    $apiCalls++
  }
}

Wait-Jobs $animJobs

# 3. Download frames & pack 736x368 sprite sheets (8 cols x 4 rows of 92x92)
Add-Type -AssemblyName System.Drawing
$cell = 92

foreach ($t in $targets) {
  $sheetPath = Join-Path $outDir "$($t.id)_states_spritesheet.png"
  if (Test-Path $sheetPath) { continue }

  $cid = $idCache[$t.id]
  $charData = Invoke-RestMethod -Uri "https://api.pixellab.ai/v2/characters/$cid" -Headers $headers -Method Get
  $cDir = Join-Path $rawBase $t.id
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
    if (-not $urls) { throw "Missing frames for $($t.id):$st" }
    for ($col = 0; $col -lt $cnt; $col++) {
      $dst = Join-Path $cDir "${st}_${col}.png"
      if (-not (Test-Path $dst)) {
        for ($try = 1; $try -le 4; $try++) {
          try {
            Invoke-WebRequest -Uri $urls[$col % $urls.Count] -OutFile $dst
            break
          } catch {
            if ($try -eq 4) { throw }
            Start-Sleep -Seconds (2 * $try)
          }
        }
      }
      $img = [System.Drawing.Image]::FromFile($dst)
      $g.DrawImage($img, ($col * $cell), ($row * $cell), $cell, $cell)
      $img.Dispose()
    }
  }

  $sheet.Save($sheetPath, [System.Drawing.Imaging.ImageFormat]::Png)
  $g.Dispose()
  $sheet.Dispose()
  Write-Output "[DONE] Packed $sheetPath (736x368)"
}

Write-Output "[ALL DONE] Total new API calls: $apiCalls"
