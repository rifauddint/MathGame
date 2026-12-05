# Uses the existing PixelLab humanoid character (f90bb717-0363-4724-a8d1-14820c186a4b)
# to build a 4-state sprite sheet:
#   Row 0: idle (4 frames)
#   Row 1: walk (8 frames - already exists on account, 0 credits!)
#   Row 2: jump (4 frames)
#   Row 3: hurt (4 frames)
# Packed into assets/sprites/explorer_states_spritesheet.png (736x368, 8x4 cells of 92x92).

$ErrorActionPreference = "Stop"

$charId = "f90bb717-0363-4724-a8d1-14820c186a4b"
$envPath = Join-Path $PSScriptRoot "..\.env"
$apiKey = ((Get-Content $envPath | Where-Object { $_ -match '^PIXELLAB_API_KEY=' } | Select-Object -First 1) -split '=', 2)[1].Trim()
$headers = @{
  Authorization  = "Bearer $apiKey"
  "Content-Type" = "application/json"
}

$rawDir = Join-Path $PSScriptRoot "..\assets\sprites\explorer_states_raw"
$outDir = Join-Path $PSScriptRoot "..\assets\sprites"
New-Item -ItemType Directory -Force -Path $rawDir | Out-Null
New-Item -ItemType Directory -Force -Path $outDir | Out-Null

function Get-CharData {
  Invoke-RestMethod -Uri "https://api.pixellab.ai/v2/characters/$charId" -Headers $headers -Method Get
}

function Find-AnimFrames($charData, $nameMatch) {
  foreach ($anim in $charData.animations) {
    if ($anim.display_name -eq $nameMatch -or $anim.animation_type -like "*$nameMatch*") {
      $east = $anim.directions | Where-Object { $_.direction -eq "east" } | Select-Object -First 1
      if ($east -and $east.frames.Count -gt 0) {
        return $east.frames
      }
    }
  }
  return $null
}

$neededAnims = @(
  @{ state = "idle"; frames = 4; action = "gentle breathing idle standing pose, subtle cape flutter" },
  @{ state = "jump"; frames = 4; action = "energetic joyful jump upward into the air with knees bent and arms up" },
  @{ state = "hurt"; frames = 4; action = "hit recoil stunned knockback hurt reaction leaning backward" }
)

$charData = Get-CharData
$jobs = @()
$apiCalls = 0

foreach ($item in $neededAnims) {
  $st = $item.state
  $lastFile = Join-Path $rawDir "${st}_$($item.frames - 1).png"
  if (Test-Path $lastFile) {
    Write-Output "[SKIP] Local cache exists for $st (0 credits)"
    continue
  }

  $existing = Find-AnimFrames $charData $st
  if ($existing) {
    Write-Output "[REUSE] Found existing '$st' animation on PixelLab account (0 credits)"
    continue
  }

  Write-Output "[GEN] Submitting v3 animation '$st' (east, $($item.frames) frames)..."
  $body = @{
    character_id       = $charId
    animation_name     = $st
    action_description = $item.action
    mode               = "v3"
    directions         = @("east")
    frame_count        = $item.frames
    async_mode         = $true
  } | ConvertTo-Json -Depth 5

  $res = Invoke-RestMethod -Uri "https://api.pixellab.ai/v2/animate-character" -Headers $headers -Method Post -Body $body
  $jobId = if ($res.background_job_ids -and $res.background_job_ids.Count -gt 0) { $res.background_job_ids[0] } elseif ($res.background_job_id) { $res.background_job_id } elseif ($res.job_id) { $res.job_id } else { $null }
  if (-not $jobId) {
    $res | ConvertTo-Json -Depth 5 | Write-Output
    throw "No job_id returned for $st"
  }
  $jobs += @{ state = $st; jobId = $jobId }
  $apiCalls++
  Write-Output "[JOB] $st -> $jobId"
}

# Poll background jobs until all complete
if ($jobs.Count -gt 0) {
  Write-Output "[WAIT] Polling $($jobs.Count) PixelLab animation jobs..."
  $pending = @($jobs)
  $maxWait = 240
  $waited = 0
  while ($pending.Count -gt 0 -and $waited -lt $maxWait) {
    Start-Sleep -Seconds 5
    $waited += 5
    $still = @()
    foreach ($j in $pending) {
      $statusRes = Invoke-RestMethod -Uri "https://api.pixellab.ai/v2/background-jobs/$($j.jobId)" -Headers $headers -Method Get
      $st = $statusRes.status
      Write-Output "  [$waited`s] $($j.state): $st"
      if ($st -eq "failed" -or $st -eq "error") {
        $statusRes | ConvertTo-Json -Depth 5 | Write-Output
        throw "Animation job failed for $($j.state)"
      }
      if ($st -ne "completed") {
        $still += $j
      }
    }
    $pending = $still
  }
  if ($pending.Count -gt 0) {
    throw "Timed out waiting for animation jobs"
  }
  $charData = Get-CharData
}

# Download all 4 states (idle: 4, walk: 8, jump: 4, hurt: 4)
$states = @(
  @{ name = "idle"; count = 4 },
  @{ name = "walk"; count = 8 },
  @{ name = "jump"; count = 4 },
  @{ name = "hurt"; count = 4 }
)

foreach ($s in $states) {
  $st = $s.name
  $cnt = $s.count
  $lastFile = Join-Path $rawDir "${st}_$($cnt - 1).png"
  if (Test-Path $lastFile) { continue }

  $urls = Find-AnimFrames $charData $st
  if (-not $urls) {
    throw "Could not find animation frames for '$st' on character $charId"
  }
  for ($i = 0; $i -lt $cnt; $i++) {
    $u = $urls[$i % $urls.Count]
    $dst = Join-Path $rawDir "${st}_${i}.png"
    if (Test-Path $dst) { continue }
    for ($try = 1; $try -le 4; $try++) {
      try {
        Invoke-WebRequest -Uri $u -OutFile $dst
        break
      } catch {
        if ($try -eq 4) { throw }
        Start-Sleep -Seconds (2 * $try)
      }
    }
  }
  Write-Output "[DL] Downloaded $cnt frames for $st"
}

# Pack into 8 cols x 4 rows of 92x92 (736x368)
Add-Type -AssemblyName System.Drawing
$cell = 92
$sheet = New-Object System.Drawing.Bitmap(($cell * 8), ($cell * 4), [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
$g = [System.Drawing.Graphics]::FromImage($sheet)
$g.Clear([System.Drawing.Color]::Transparent)
$g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::NearestNeighbor
$g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::Half

for ($row = 0; $row -lt $states.Count; $row++) {
  $st = $states[$row].name
  $cnt = $states[$row].count
  for ($col = 0; $col -lt $cnt; $col++) {
    $p = Join-Path $rawDir "${st}_${col}.png"
    $img = [System.Drawing.Image]::FromFile($p)
    $g.DrawImage($img, ($col * $cell), ($row * $cell), $cell, $cell)
    $img.Dispose()
  }
}

$outPath = Join-Path $outDir "explorer_states_spritesheet.png"
$sheet.Save($outPath, [System.Drawing.Imaging.ImageFormat]::Png)
$g.Dispose()
$sheet.Dispose()

Write-Output "[DONE] Packed $outPath (736x368), new API calls: $apiCalls"
