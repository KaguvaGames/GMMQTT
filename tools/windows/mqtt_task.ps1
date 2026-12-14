# Runs mqtt_run.ps1 as a one-time task in the logged-in desktop session and prints its transcript
$base = 'C:\gmx\mqtt\task'
New-Item -ItemType Directory -Force $base | Out-Null
$log = "$base\task.log"; $done = "$base\task.done"; $cmd = "$base\task.cmd"; $wrap = "$base\task_wrap.ps1"
Remove-Item $log, $done -ErrorAction SilentlyContinue
Set-Content -Path $wrap -Encoding ascii -Value "Start-Transcript -Path `"$log`" -Force | Out-Null`r`n& 'C:\gmx\mqtt\repo\tools\windows\mqtt_run.ps1'`r`nStop-Transcript | Out-Null`r`nSet-Content -Path `"$done`" -Value done"
Set-Content -Path $cmd -Encoding ascii -Value "@echo off`r`npowershell -NoProfile -ExecutionPolicy Bypass -File `"$wrap`""
schtasks /Create /TN gmx_mqtt /TR "`"$cmd`"" /SC ONCE /ST 00:00 /RU $env:USERNAME /IT /F | Out-Null
schtasks /Run /TN gmx_mqtt | Out-Null
$t0 = Get-Date
while (-not (Test-Path $done) -and ((Get-Date) - $t0).TotalSeconds -lt 700) { Start-Sleep -Seconds 2 }
schtasks /Delete /TN gmx_mqtt /F | Out-Null
if (Test-Path $log) { Get-Content $log } else { 'TIMEOUT: no output (is anyone logged on?)' }
