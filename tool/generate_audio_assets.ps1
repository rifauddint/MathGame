# Synthesizes lightweight offline chiptune WAV audio assets (0 API calls!):
# - bgm_island.wav (cheerful seamless looping tropical chiptune melody)
# - coin.wav       (bright B5->E6 coin chime)
# - boing.wav      (playful rising spring sweep for mushroom pad & slime stomp)
# - boost.wav      (sparkling sky boost ring arpeggio)
# - wonder.wav     (magical Wonder Mode fanfare)
# - hurt.wav       (gentle comical low boop)

$ErrorActionPreference = "Stop"
$sfxDir = Join-Path $PSScriptRoot "..\assets\sfx"
New-Item -ItemType Directory -Force -Path $sfxDir | Out-Null

$sampleRate = 22050

function Write-Wav([string]$path, [double[]]$samples) {
  $numSamples = $samples.Length
  $dataSize = $numSamples * 2
  $ms = New-Object System.IO.MemoryStream
  $bw = New-Object System.IO.BinaryWriter($ms)

  # RIFF header
  $bw.Write([System.Text.Encoding]::ASCII.GetBytes("RIFF"))
  $bw.Write([int](36 + $dataSize))
  $bw.Write([System.Text.Encoding]::ASCII.GetBytes("WAVE"))
  # fmt chunk
  $bw.Write([System.Text.Encoding]::ASCII.GetBytes("fmt "))
  $bw.Write([int]16)
  $bw.Write([int16]1) # PCM
  $bw.Write([int16]1) # Mono
  $bw.Write([int]$sampleRate)
  $bw.Write([int]($sampleRate * 2))
  $bw.Write([int16]2)
  $bw.Write([int16]16)
  # data chunk
  $bw.Write([System.Text.Encoding]::ASCII.GetBytes("data"))
  $bw.Write([int]$dataSize)

  for ($i = 0; $i -lt $numSamples; $i++) {
    $v = [Math]::Max(-1.0, [Math]::Min(1.0, $samples[$i]))
    $bw.Write([int16]([Math]::Round($v * 32767)))
  }
  [System.IO.File]::WriteAllBytes($path, $ms.ToArray())
  $bw.Dispose()
  $ms.Dispose()
  Write-Output "[WAV] $path ($numSamples samples)"
}

# 1. coin.wav (0.24s: B5 987.77Hz -> E6 1318.51Hz)
$n = [int]($sampleRate * 0.24)
$buf = New-Object double[] $n
for ($i = 0; $i -lt $n; $i++) {
  $t = $i / $sampleRate
  $freq = if ($t -lt 0.075) { 987.77 } else { 1318.51 }
  $env = [Math]::Exp(-$t * 10.5)
  $wave = 0.65 * [Math]::Sin(2 * [Math]::PI * $freq * $t) + 0.35 * [Math]::Sin(4 * [Math]::PI * $freq * $t)
  $buf[$i] = $wave * $env * 0.65
}
Write-Wav (Join-Path $sfxDir "coin.wav") $buf

# 2. boing.wav (0.30s: rising pitch sweep 220Hz -> 780Hz with spring wobble)
$n = [int]($sampleRate * 0.30)
$buf = New-Object double[] $n
$phase = 0.0
for ($i = 0; $i -lt $n; $i++) {
  $t = $i / $sampleRate
  $p = $t / 0.30
  $freq = 220.0 + 560.0 * [Math]::Pow($p, 0.7) + 45.0 * [Math]::Sin($t * 55)
  $phase += 2 * [Math]::PI * $freq / $sampleRate
  $env = [Math]::Sin([Math]::PI * [Math]::Min(1.0, $p)) * [Math]::Exp(-$t * 4.0)
  $buf[$i] = [Math]::Sin($phase) * $env * 0.8
}
Write-Wav (Join-Path $sfxDir "boing.wav") $buf

# 3. boost.wav (0.36s: sparkling C5-E5-G5-C6-E6 fast arpeggio)
$notes = @(523.25, 659.25, 783.99, 1046.50, 1318.51)
$n = [int]($sampleRate * 0.36)
$buf = New-Object double[] $n
for ($i = 0; $i -lt $n; $i++) {
  $t = $i / $sampleRate
  $idx = [Math]::Min($notes.Length - 1, [int]($t / 0.065))
  $freq = $notes[$idx]
  $env = [Math]::Exp(-$t * 5.0)
  $sq = if ([Math]::Sin(2 * [Math]::PI * $freq * $t) -ge 0) { 0.45 } else { -0.45 }
  $sinv = 0.55 * [Math]::Sin(2 * [Math]::PI * $freq * $t)
  $buf[$i] = ($sq + $sinv) * $env * 0.6
}
Write-Wav (Join-Path $sfxDir "boost.wav") $buf

# 4. wonder.wav (0.65s: magical ascending chord fanfare)
$wNotes = @(523.25, 659.25, 783.99, 987.77, 1046.50, 1318.51, 1567.98)
$n = [int]($sampleRate * 0.65)
$buf = New-Object double[] $n
for ($i = 0; $i -lt $n; $i++) {
  $t = $i / $sampleRate
  $idx = [Math]::Min($wNotes.Length - 1, [int]($t / 0.08))
  $freq = $wNotes[$idx]
  $env = [Math]::Exp(-$t * 2.8)
  $v = 0.55 * [Math]::Sin(2 * [Math]::PI * $freq * $t) + 0.3 * [Math]::Sin(2 * [Math]::PI * ($freq * 1.5) * $t)
  $buf[$i] = $v * $env * 0.65
}
Write-Wav (Join-Path $sfxDir "wonder.wav") $buf

# 5. hurt.wav (0.22s: playful descending boop 340Hz -> 130Hz)
$n = [int]($sampleRate * 0.22)
$buf = New-Object double[] $n
$phase = 0.0
for ($i = 0; $i -lt $n; $i++) {
  $t = $i / $sampleRate
  $freq = 340.0 - 210.0 * ($t / 0.22)
  $phase += 2 * [Math]::PI * $freq / $sampleRate
  $env = [Math]::Exp(-$t * 9.0)
  $buf[$i] = ([Math]::Sin($phase) * 0.7 + [Math]::Sign([Math]::Sin($phase)) * 0.2) * $env * 0.65
}
Write-Wav (Join-Path $sfxDir "hurt.wav") $buf

# 6. bgm_island.wav (8.0s seamless loop with zero-crossing fade & smooth C-G-Am-F-G resolution)
$stepSec = 0.25 # 120 BPM eighth-note groove (32 steps = 8.0s)
$melody = @(
  523.25, 659.25, 783.99, 659.25, 880.00, 783.99, 659.25, 523.25, # Bar 1 (C)
  587.33, 783.99, 987.77, 783.99, 880.00, 783.99, 659.25, 587.33, # Bar 2 (G)
  440.00, 523.25, 659.25, 523.25, 783.99, 659.25, 523.25, 440.00, # Bar 3 (Am)
  349.23, 440.00, 523.25, 659.25, 587.33, 493.88, 392.00, 493.88  # Bar 4 (F -> G7 -> resolves to C!)
)
$bass = @(
  130.81, 196.00, 130.81, 196.00, # C
  196.00, 146.83, 196.00, 146.83, # G
  220.00, 164.81, 220.00, 164.81, # Am
  174.61, 130.81, 196.00, 146.83  # F -> G
)
$totalSamples = [int]($sampleRate * ($melody.Length * $stepSec))
$bgm = New-Object double[] $totalSamples
$mPhase = 0.0
$bPhase = 0.0
$fadeSamples = [int]($sampleRate * 0.015)
for ($i = 0; $i -lt $totalSamples; $i++) {
  $t = $i / $sampleRate
  $stepIdx = [Math]::Min($melody.Length - 1, [int]($t / $stepSec))
  $localT = $t - ($stepIdx * $stepSec)
  $mFreq = $melody[$stepIdx]
  $bFreq = $bass[[int]($stepIdx / 2)]

  $mPhase += 2 * [Math]::PI * $mFreq / $sampleRate
  $bPhase += 2 * [Math]::PI * $bFreq / $sampleRate

  $mEnv = [Math]::Exp(-$localT * 6.0) * [Math]::Min(1.0, $localT / 0.012)
  $mWave = 0.72 * [Math]::Sin($mPhase) + 0.18 * [Math]::Sin(2 * $mPhase)

  $bLocal = $t % ($stepSec * 2)
  $bEnv = [Math]::Exp(-$bLocal * 4.2) * [Math]::Min(1.0, $bLocal / 0.015)
  $bWave = [Math]::Sin($bPhase)

  # Seamless loop edge fade (eliminates clicks/pops on loop wrap!)
  $edge = 1.0
  if ($i -lt $fadeSamples) { $edge = $i / $fadeSamples }
  elseif ($i -gt ($totalSamples - $fadeSamples)) { $edge = ($totalSamples - $i) / $fadeSamples }

  $bgm[$i] = (($mWave * $mEnv * 0.34) + ($bWave * $bEnv * 0.24)) * $edge
}
Write-Wav (Join-Path $sfxDir "bgm_island.wav") $bgm

# 7. bgm_wonder.wav (6.4s energetic upbeat 150 BPM sparkly Wonder Mode chiptune loop!)
$wStep = 0.20 # 150 BPM (32 steps = 6.4s)
$wMel = @(
  523.25, 659.25, 783.99, 1046.50, 987.77, 783.99, 880.00, 1046.50,
  659.25, 783.99, 987.77, 1318.51, 1174.66, 987.77, 1046.50, 1318.51,
  880.00, 1046.50, 1318.51, 1046.50, 987.77, 880.00, 783.99, 659.25,
  698.46, 880.00, 1046.50, 1174.66, 1318.51, 1174.66, 987.77, 783.99
)
$wBass = @(
  261.63, 196.00, 261.63, 196.00,
  329.63, 246.94, 329.63, 246.94,
  220.00, 164.81, 220.00, 164.81,
  174.61, 220.00, 196.00, 246.94
)
$wTotal = [int]($sampleRate * ($wMel.Length * $wStep))
$wBgm = New-Object double[] $wTotal
$wmPhase = 0.0
$wbPhase = 0.0
for ($i = 0; $i -lt $wTotal; $i++) {
  $t = $i / $sampleRate
  $sIdx = [Math]::Min($wMel.Length - 1, [int]($t / $wStep))
  $lt = $t - ($sIdx * $wStep)
  $wmPhase += 2 * [Math]::PI * $wMel[$sIdx] / $sampleRate
  $wbPhase += 2 * [Math]::PI * $wBass[[int]($sIdx / 2)] / $sampleRate

  $mEnv = [Math]::Exp(-$lt * 7.5) * [Math]::Min(1.0, $lt / 0.008)
  # Bright sparkly chiptune pulse+sine blend for Wonder Mode!
  $sq = if ([Math]::Sin($wmPhase) -ge 0) { 0.35 } else { -0.35 }
  $mWave = 0.55 * [Math]::Sin($wmPhase) + $sq + 0.15 * [Math]::Sin(3 * $wmPhase)

  $bl = $t % ($wStep * 2)
  $bEnv = [Math]::Exp(-$bl * 5.0) * [Math]::Min(1.0, $bl / 0.01)
  $bWave = [Math]::Sin($wbPhase)

  $edge = 1.0
  if ($i -lt $fadeSamples) { $edge = $i / $fadeSamples }
  elseif ($i -gt ($wTotal - $fadeSamples)) { $edge = ($wTotal - $i) / $fadeSamples }

  $wBgm[$i] = (($mWave * $mEnv * 0.32) + ($bWave * $bEnv * 0.25)) * $edge
}
Write-Wav (Join-Path $sfxDir "bgm_wonder.wav") $wBgm
Write-Output "[DONE] All offline chiptune BGM (normal + wonder) & SFX generated!"
