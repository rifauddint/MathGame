$ErrorActionPreference = "Stop"

$envPath = Join-Path $PSScriptRoot "..\.env"
$apiKey = ((Get-Content $envPath | Where-Object { $_ -match '^PIXELLAB_API_KEY=' }) -replace '^PIXELLAB_API_KEY=','').Trim()
$headers = @{
  "Authorization" = "Bearer $apiKey"
  "Content-Type"  = "application/json"
}

$outDir = Join-Path $PSScriptRoot "..\assets\sprites"
$rawDir = Join-Path $outDir "room_themes_raw"
New-Item -ItemType Directory -Force -Path $rawDir | Out-Null

$balBefore = (Invoke-RestMethod -Uri "https://api.pixellab.ai/v2/balance" -Headers $headers).subscription.generations

function Gen-Room($fileName, $prompt) {
  $rawPath = Join-Path $rawDir $fileName
  $dstPath = Join-Path $outDir $fileName
  if (-not (Test-Path $rawPath)) {
    Write-Output "[GEN] $fileName (320x180)..."
    $body = @{
      description   = $prompt
      image_size    = @{ width = 320; height = 180 }
      no_background = $false
      outline       = "single color black outline"
      shading       = "detailed shading"
      detail        = "highly detailed"
    } | ConvertTo-Json -Depth 5
    $res = Invoke-RestMethod -Uri "https://api.pixellab.ai/v2/create-image-pixflux" -Method Post -Headers $headers -Body $body -TimeoutSec 90
    $bytes = [Convert]::FromBase64String($res.image.base64)
    [IO.File]::WriteAllBytes($rawPath, $bytes)
  } else {
    Write-Output "[CACHE] $fileName already exists"
  }
  Copy-Item $rawPath $dstPath -Force
  Write-Output "[OK] $dstPath"
}

Gen-Room "room_bg_pirate.png" "cozy 16-bit pixel art pirate ship captain cabin interior, rich dark mahogany wooden walls and plank floor, big round brass porthole window showing sunny turquoise sea and treasure island, hanging warm lantern, empty open wooden floor in front ready for furniture, Stardew Valley style"
Gen-Room "room_bg_space.png" "cozy 16-bit pixel art futuristic kid astronaut space station bedroom interior, sleek indigo and teal panel walls and clean metallic floor, big round viewport window showing colorful starry galaxy and ringed planet outside, empty open floor in front ready for furniture, Stardew Valley style"

$balAfter = (Invoke-RestMethod -Uri "https://api.pixellab.ai/v2/balance" -Headers $headers).subscription.generations
$used = [math]::Round($balBefore - $balAfter, 2)
Write-Output "[DONE] Room themes ready | Token used: $used | Remaining: $balAfter / 2000"
