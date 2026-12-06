$ErrorActionPreference = "Stop"

# Load PIXELLAB_API_KEY from .env
$envPath = Join-Path $PSScriptRoot "..\.env"
$apiKey = $null
Get-Content $envPath | ForEach-Object {
    if ($_ -match "^PIXELLAB_API_KEY=(.+)$") { $apiKey = $Matches[1].Trim() }
}
if (-not $apiKey) { throw "PIXELLAB_API_KEY not found in .env" }

$headers = @{
    "Authorization" = "Bearer $apiKey"
    "Content-Type"  = "application/json"
}

$rawDir = Join-Path $PSScriptRoot "..\assets\sprites\v3_raw"
if (-not (Test-Path $rawDir)) { New-Item -ItemType Directory -Path $rawDir | Out-Null }

$apiCalls = 0

function Invoke-Pixflux {
    param(
        [string]$FileName,
        [string]$Prompt,
        [int]$Width = 64,
        [int]$Height = 64,
        [bool]$NoBg = $true
    )
    $outPath = Join-Path $rawDir $FileName
    if (Test-Path $outPath) {
        Write-Host "[CACHE] Skipping $FileName (already exists)"
        return $outPath
    }
    Write-Host "[GEN] Generating $FileName (${Width}x${Height}) via PixelLab Pixflux..."
    $bodyObj = @{
        description   = $Prompt
        image_size    = @{ width = $Width; height = $Height }
        no_background = $NoBg
        outline       = "single color black outline"
        shading       = "detailed shading"
        detail        = "highly detailed"
    }
    $bodyJson = $bodyObj | ConvertTo-Json -Depth 5
    $resp = Invoke-RestMethod -Uri "https://api.pixellab.ai/v2/create-image-pixflux" -Method Post -Headers $headers -Body $bodyJson -TimeoutSec 90
    $b64 = $resp.image.base64
    if (-not $b64) { throw "No base64 returned for $FileName" }
    $bytes = [Convert]::FromBase64String($b64)
    [IO.File]::WriteAllBytes($outPath, $bytes)
    $script:apiCalls++
    Write-Host "[OK] Saved $outPath"
    return $outPath
}

function Pack-Strip {
    param(
        [string[]]$Files,
        [string]$OutPath,
        [int]$TileSize = 64
    )
    Add-Type -AssemblyName System.Drawing
    $totalW = $Files.Count * $TileSize
    $bmp = New-Object System.Drawing.Bitmap($totalW, $TileSize, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::NearestNeighbor
    $g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::Half
    $g.Clear([System.Drawing.Color]::Transparent)
    for ($i = 0; $i -lt $Files.Count; $i++) {
        $img = [System.Drawing.Image]::FromFile($Files[$i])
        $g.DrawImage($img, $i * $TileSize, 0, $TileSize, $TileSize)
        $img.Dispose()
    }
    $g.Dispose()
    $bmp.Save($OutPath, [System.Drawing.Imaging.ImageFormat]::Png)
    $bmp.Dispose()
    Write-Host "[PACK] $OutPath (${totalW}x${TileSize})"
}

# 1. Hero Gear (4x64)
$gearFiles = @(
    (Invoke-Pixflux "pirate_hat.png" "cute 16-bit pixel art pirate captain hat with golden star emblem, facing right, vibrant colors, game accessory icon"),
    (Invoke-Pixflux "wizard_hat.png" "cute 16-bit pixel art blue wizard hat with golden stars and moon, facing right, vibrant game accessory"),
    (Invoke-Pixflux "jetpack.png" "cute 16-bit pixel art red and silver mini rocket jetpack backpack, side view facing right, bright cartoon game gear"),
    (Invoke-Pixflux "crystal_wings.png" "cute 16-bit pixel art glowing cyan and gold fairy crystal wings, side view, bright colorful game accessory")
)
Pack-Strip $gearFiles (Join-Path $PSScriptRoot "..\assets\sprites\hero_gear_spritesheet.png") 64

# 2. Pets (3x64)
$petFiles = @(
    (Invoke-Pixflux "island_cat.png" "cute 16-bit pixel art orange tabby kitten wearing tiny blue bandana, full body side view facing right, Mario Wonder style pet"),
    (Invoke-Pixflux "baby_dragon.png" "cute 16-bit pixel art chubby emerald green baby dragon with tiny wings, full body side view facing right, friendly cartoon pet"),
    (Invoke-Pixflux "star_bot.png" "cute 16-bit pixel art floating round sky-blue and gold star robot drone with happy glowing eyes, facing right, cartoon game pet")
)
Pack-Strip $petFiles (Join-Path $PSScriptRoot "..\assets\sprites\pets_spritesheet.png") 64

# 3. Room Furniture (6x64)
$furnFiles = @(
    (Invoke-Pixflux "hammock.png" "cute 16-bit pixel art cozy colorful striped hammock bed on wooden stands, front view, cozy treehouse furniture"),
    (Invoke-Pixflux "aquarium.png" "cute 16-bit pixel art glowing blue tropical fish tank aquarium on wooden stand with orange fish, front view, cozy room furniture"),
    (Invoke-Pixflux "telescope.png" "cute 16-bit pixel art brass and blue astronomy star telescope on wooden tripod, side view, cozy explorer room item"),
    (Invoke-Pixflux "trophy_shelf.png" "cute 16-bit pixel art wooden bookshelf with colorful math books and golden star trophy on top, front view"),
    (Invoke-Pixflux "crystal_plant.png" "cute 16-bit pixel art potted tropical fern plant with glowing golden star flowers, front view, cozy room decor"),
    (Invoke-Pixflux "rainbow_rug.png" "cute 16-bit pixel art oval woven rainbow striped floor rug carpet, slight top-front perspective, bright colors")
)
Pack-Strip $furnFiles (Join-Path $PSScriptRoot "..\assets\sprites\room_furniture_spritesheet.png") 64

# 4. Cozy Treehouse Room Background (320x180)
$roomBgRaw = Invoke-Pixflux "room_bg.png" "cozy 16-bit pixel art tropical wooden treehouse bedroom interior, warm wood plank wall and floor, big round window showing sunny blue sky and ocean island outside, empty center floor ready for furniture, Stardew Valley style" 320 180 $false
Copy-Item $roomBgRaw (Join-Path $PSScriptRoot "..\assets\sprites\room_bg.png") -Force

Write-Host "[DONE] All v3 assets generated! New PixelLab API calls: $apiCalls"
