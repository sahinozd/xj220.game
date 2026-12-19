# Downloads the car model from Sketchfab as glTF into game/models/car and makes it the default car.
# Needs your own Sketchfab API token in the SKETCHFAB_TOKEN environment variable
# (sketchfab.com > Settings > Password & API > API Token). The token is only sent to api.sketchfab.com.
param([string]$ModelId = 'b9266126580a4788acdc96e9c2f486f0')
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$token = $env:SKETCHFAB_TOKEN
if (-not $token) { throw 'Set SKETCHFAB_TOKEN to your Sketchfab API token first.' }

$info = Invoke-RestMethod "https://api.sketchfab.com/v3/models/$ModelId/download" -Headers @{ Authorization = "Token $token" }
if (-not $info.gltf.url) { throw 'Sketchfab did not offer a glTF download for this model.' }

$tmp = Join-Path ([IO.Path]::GetTempPath()) ("gcr-model-" + [guid]::NewGuid())
New-Item -ItemType Directory $tmp | Out-Null
try {
  $zip = Join-Path $tmp 'model.zip'
  Invoke-WebRequest $info.gltf.url -OutFile $zip
  $out = Join-Path $tmp 'x'
  Expand-Archive $zip $out
  $gltf = Get-ChildItem $out -Recurse -Filter scene.gltf | Select-Object -First 1
  if (-not $gltf) { throw 'The download has no scene.gltf.' }

  $dest = Join-Path $root 'game\models\car'
  if (Test-Path $dest) { Remove-Item $dest -Recurse -Force }
  New-Item -ItemType Directory $dest | Out-Null
  Copy-Item (Join-Path $gltf.DirectoryName '*') $dest -Recurse

  $cfg = Join-Path $root 'game\models\car.json'
  if (-not (Test-Path $cfg)) { Copy-Item (Join-Path $root 'game\models\car.json.example') $cfg }
  "Model installed in $dest"
} finally { Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue }
