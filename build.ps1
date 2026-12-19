# Builds XJ 220 Racing for Windows into .\dist
# Needs the .NET 9 SDK (or newer) once, on the build machine only.
# Players just need the dist folder: XJ220Racing.exe + the game folder.

$ErrorActionPreference = 'Stop'
$root = $PSScriptRoot
$dist = Join-Path $root 'dist'

if (Test-Path $dist) { Remove-Item $dist -Recurse -Force }
dotnet publish (Join-Path $root 'app\XJ220Racing.csproj') -c Release -o $dist
if ($LASTEXITCODE -ne 0) { throw "Build failed" }

Write-Host ""
Write-Host "Done. Start the game with: $dist\XJ220Racing.exe" -ForegroundColor Green
