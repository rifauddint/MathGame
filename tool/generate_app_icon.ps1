# Generates 1 crisp 128x128 PixelLab pixel-art App Icon (1 credit, cached locally)
# and exports all Android mipmap-* ic_launcher.png + Web icons.

$ErrorActionPreference = "Stop"

$envPath = Join-Path $PSScriptRoot "..\.env"
$apiKey = ((Get-Content $envPath | Where-Object { $_ -match '^PIXELLAB_API_KEY=' } | Select-Object -First 1) -split '=', 2)[1].Trim()
$headers = @{
  Authorization  = "Bearer $apiKey"
  "Content-Type" = "application/json"
}

$iconDir = Join-Path $PSScriptRoot "..\assets\icon"
New-Item -ItemType Directory -Force -Path $iconDir | Out-Null
$masterIcon = Join-Path $iconDir "app_icon.png"

if (-not (Test-Path $masterIcon)) {
  Write-Output "[GEN] Generating 128x128 PixelLab App Icon..."
  $body = @{
    description          = "vibrant mobile game app icon of a cute floating green tropical island with a shiny golden star and glowing crystal math cube, bright sky blue background, cheerful adventure RPG style, crisp 16-bit pixel art, centered composition, no text"
    negative_description = "text, letters, watermark, blurry, 3d render, gloomy, dark"
    image_size           = @{ width = 128; height = 128 }
    no_background        = $false
  } | ConvertTo-Json -Depth 5

  $res = Invoke-RestMethod -Uri "https://api.pixellab.ai/v2/create-image-pixflux" -Headers $headers -Method Post -Body $body
  $b64 = if ($res.image.base64) { $res.image.base64 } elseif ($res.data.image.base64) { $res.data.image.base64 } else { $res.base64 }
  if ($b64 -match '^data:image\/png;base64,(.+)$') { $b64 = $Matches[1] }
  [System.IO.File]::WriteAllBytes($masterIcon, [System.Convert]::FromBase64String($b64))
  Write-Output "[OK] Saved $masterIcon"
} else {
  Write-Output "[SKIP] $masterIcon exists (0 credits)"
}

Add-Type -AssemblyName System.Drawing
$src = [System.Drawing.Image]::FromFile($masterIcon)

function Save-Resized($img, $size, $dest) {
  $parent = Split-Path -Parent $dest
  if (-not (Test-Path $parent)) { New-Item -ItemType Directory -Force -Path $parent | Out-Null }
  $bmp = New-Object System.Drawing.Bitmap($size, $size, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
  $g = [System.Drawing.Graphics]::FromImage($bmp)
  $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::NearestNeighbor
  $g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::Half
  $g.DrawImage($img, 0, 0, $size, $size)
  $bmp.Save($dest, [System.Drawing.Imaging.ImageFormat]::Png)
  $g.Dispose()
  $bmp.Dispose()
  Write-Output "[ICON] $dest (${size}x${size})"
}

$root = Join-Path $PSScriptRoot ".."
# Android launcher icons
Save-Resized $src 48  (Join-Path $root "android\app\src\main\res\mipmap-mdpi\ic_launcher.png")
Save-Resized $src 72  (Join-Path $root "android\app\src\main\res\mipmap-hdpi\ic_launcher.png")
Save-Resized $src 96  (Join-Path $root "android\app\src\main\res\mipmap-xhdpi\ic_launcher.png")
Save-Resized $src 144 (Join-Path $root "android\app\src\main\res\mipmap-xxhdpi\ic_launcher.png")
Save-Resized $src 192 (Join-Path $root "android\app\src\main\res\mipmap-xxxhdpi\ic_launcher.png")

# Web icons & favicon
Save-Resized $src 32  (Join-Path $root "web\favicon.png")
Save-Resized $src 192 (Join-Path $root "web\icons\Icon-192.png")
Save-Resized $src 512 (Join-Path $root "web\icons\Icon-512.png")
Save-Resized $src 192 (Join-Path $root "web\icons\Icon-maskable-192.png")
Save-Resized $src 512 (Join-Path $root "web\icons\Icon-maskable-512.png")

$src.Dispose()
Write-Output "[DONE] All Android & Web icons generated!"
