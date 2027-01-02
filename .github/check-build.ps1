# Checks a finished build: all files are there and the game starts without errors (no window, no sound).
$ErrorActionPreference = 'Stop'
$build = Join-Path (Split-Path $PSScriptRoot) 'build'
foreach ($f in 'XJ220Racing.exe', 'XJ220Racing.pck', 'CREDITS.md', 'LICENSE-Rocketbox.md') {
    if (-not (Test-Path (Join-Path $build $f))) { throw "Missing from the build: $f" }
}
if ((Get-Item (Join-Path $build 'XJ220Racing.pck')).Length -lt 400MB) { throw 'XJ220Racing.pck is too small: part of the game is missing' }
$log = Join-Path ([IO.Path]::GetTempPath()) 'xj220-check.log'
Remove-Item $log -ErrorAction SilentlyContinue
$run = Start-Process (Join-Path $build 'XJ220Racing.exe') -ArgumentList '--headless', '--audio-driver', 'Dummy', '--quit-after', '300', '--log-file', "`"$log`"" -PassThru
if (-not $run.WaitForExit(300000)) { $run.Kill(); throw 'The game did not stop by itself within 5 minutes' }
$text = Get-Content $log
$text | Select-Object -Last 40
if ($run.ExitCode -ne 0) { throw "The game stopped with code $($run.ExitCode)" }
$bad = $text | Select-String 'SCRIPT ERROR|Failed loading resource|Cannot open file|Parse Error'
if ($bad) { throw "Errors while starting: $($bad[0])" }
Write-Host 'The build starts without errors.' -ForegroundColor Green
