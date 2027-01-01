# Builds XJ 220 Racing for Windows into .\build
# Needs, on the build machine only:
#   - Godot 4.8 (standard version): put Godot_v4.8-stable_win64.exe in .\tools
#   - the matching export templates (in Godot: Editor > Manage Export Templates)
# Players just need the build folder.

$ErrorActionPreference = 'Stop'

function Invoke-Godot([string[]]$Options) {
    # the console version of Godot cannot handle spaces in the path, and the normal one has to be waited for
    $line = (@("--headless", "--path", "`"$project`"") + $Options) -join " "
    $run = Start-Process $godot -ArgumentList $line -Wait -PassThru -NoNewWindow
    if ($run.ExitCode -ne 0) { throw "Godot stopped with code $($run.ExitCode)" }
}
$root = $PSScriptRoot
$godot = Join-Path $root 'tools\Godot_v4.8-stable_win64.exe'
$project = Join-Path $root 'project'
$build = Join-Path $root 'build'
if (-not (Test-Path $godot)) { throw "Godot not found: $godot. Get Godot 4.8 from https://godotengine.org/download/archive/4.8-stable/" }

# test settings must not end up in the game
$test = Join-Path $project 'override.cfg'
$aside = Join-Path $project 'dev\override.cfg'
if (Test-Path $test) { Move-Item $test $aside -Force }
try {
    New-Item -ItemType Directory -Force $build | Out-Null
    if (-not (Test-Path (Join-Path $project '.godot\imported'))) {
        Write-Host 'First build: preparing textures and models. This can take a quarter of an hour.'
        Invoke-Godot "--import"
    }
    Invoke-Godot "--export-release", "Windows", "`"$(Join-Path $build "XJ220Racing.exe")`""
    Copy-Item (Join-Path $root 'CREDITS.md'), (Join-Path $root 'LICENSE-Rocketbox.md') $build
    Copy-Item (Join-Path $project 'assets\fonts\OFL-*.txt') $build
}
finally { if (Test-Path $aside) { Move-Item $aside $test -Force } }

Write-Host "`nDone. Start the game with: $build\XJ220Racing.exe" -ForegroundColor Green
