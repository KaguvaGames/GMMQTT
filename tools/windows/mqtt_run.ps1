# GMMQTT demo: build with Igor and run the autotest (GMMQTT_AUTOTEST=1). Run inside the desktop session (mqtt_task.ps1).
# The broker is the throwaway Mosquitto on another machine: C:\gmx\mqtt\broker.txt holds host;password, and
# C:\gmx\mqtt\certs holds its ca.crt, client.crt and client.key.
$ErrorActionPreference = 'Continue'
$proj = 'C:\gmx\mqtt\repo\source\GMMQTT_gml\GMMQTT_Demo.yyp'
$work = 'C:\gmx\mqtt\work'
$out = "$work\out"
New-Item -ItemType Directory -Force $work, $out | Out-Null
Get-ChildItem $out -File | Remove-Item -Force
$rtRoot = 'C:\ProgramData\GameMakerStudio2\Cache\runtimes'
$rt = (Get-ChildItem $rtRoot -Directory -Filter 'runtime-*' | Sort-Object { [version]($_.Name -replace 'runtime-', '') } -Descending | Select-Object -First 1).FullName
$igor = Join-Path $rt 'bin\igor\windows\x64\Igor.exe'
$runner = Join-Path $rt 'windows\x64\Runner.exe'
$uf = Get-ChildItem "$env:APPDATA\GameMakerStudio2" -Directory | Where-Object { Test-Path (Join-Path $_.FullName 'licence.plist') } | Select-Object -First 1
"runtime: $rt"
Remove-Item -Recurse -Force "$work\cache", "$work\temp", "$work\game.zip" -ErrorAction SilentlyContinue
$bin = "$work\bin"
Remove-Item -Recurse -Force $bin -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Force $bin | Out-Null
Push-Location $work
& $igor -j=8 "--project=$proj" "--rp=$rt" "--uf=$($uf.FullName)" "--cache=$work\cache" "--temp=$work\temp" "--of=$bin\game.win" "--tf=$work\game.zip" -r=VM -- windows PackageZip *> "$out\igor.log"
Pop-Location
$errs = @(Select-String -Path "$out\igor.log" -Pattern '^Error|: Error|error :|ERROR' | ForEach-Object { $_.Line } | Select-Object -Unique)
if (-not (Test-Path "$work\game.zip")) { 'COMPILE FAILED'; $errs | Select-Object -First 40; Get-Content "$out\igor.log" -Tail 25; exit 1 }
'build ok'
Expand-Archive "$work\game.zip" -DestinationPath $bin -Force
Get-ChildItem $bin -Filter *.dll | ForEach-Object { "  bin: $($_.Name) $($_.Length)" }
$save = Join-Path $env:LOCALAPPDATA 'GMMQTT_Demo'
New-Item -ItemType Directory -Force $save | Out-Null
Get-ChildItem $save -Filter 'gmmqtt_autotest_*' -ErrorAction SilentlyContinue | Remove-Item -Force
Copy-Item 'C:\gmx\mqtt\certs\ca.crt' "$save\gmmqtt_autotest_ca.crt"
Copy-Item 'C:\gmx\mqtt\certs\client.crt' "$save\gmmqtt_autotest_client.crt"
Copy-Item 'C:\gmx\mqtt\certs\client.key' "$save\gmmqtt_autotest_client.key"
$h, $pw = (Get-Content 'C:\gmx\mqtt\broker.txt' -Raw).Trim() -split ';'
$env:GMMQTT_AUTOTEST = '1'; $env:GMMQTT_HOST = $h; $env:GMMQTT_TCP = '1883'; $env:GMMQTT_AUTH = '1884'
$env:GMMQTT_USER = 'gmmqtt_test'; $env:GMMQTT_PASSWORD = $pw; $env:GMMQTT_TLS = '8883'; $env:GMMQTT_MTLS = '8884'
$env:GMMQTT_WS = '9101'; $env:GMMQTT_WSS = '9543'
$p = Start-Process -FilePath $runner -ArgumentList "-game `"$bin\data.win`" -debugoutput `"$out\runner.log`"" -WorkingDirectory $bin -PassThru
if (-not $p.WaitForExit(400000)) { $p.Kill(); 'TIMEOUT' }
"exit code: $($p.ExitCode)"
Get-ChildItem $save -Filter 'gmmqtt_autotest_*' -ErrorAction SilentlyContinue | Where-Object { $_.Name -notlike '*.key' } | Copy-Item -Destination $out
Remove-Item "$save\gmmqtt_autotest_client.key" -ErrorAction SilentlyContinue
if (Test-Path "$out\gmmqtt_autotest_log.txt") { Get-Content "$out\gmmqtt_autotest_log.txt" } else { 'no gmmqtt_autotest_log.txt' }
Select-String -Path "$out\runner.log" -Pattern 'ERROR|exception|Exception' | ForEach-Object { $_.Line } | Select-Object -First 40
