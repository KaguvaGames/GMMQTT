param([string]$Out = "$env:TEMP\GMMQTT\android", [string]$TestFiles = "")
# Builds the GMMQTT demo APK on this laptop, from a COPY of the project (never the repo folder).
#   powershell -ExecutionPolicy Bypass -File tools\android\build_android_apk.ps1 [-TestFiles <folder>]
# -TestFiles: every file of that folder is added to the copy as an included file. Android has no environment variables,
# so an autotest APK carries gmmqtt_autotest_settings.txt (lines NAME=value, the names at the top of scr_mqtt_demo) and
# the throwaway broker's gmmqtt_autotest_ca.crt / _client.crt / _client.key. Never ship such an APK.
#   On the Mac mini's emulator the host's loopback is 10.0.2.2: start the broker with GMMQTT_BIND=127.0.0.1.
#   GMMQTT_LOCAL_BROKER=1 in that file makes the demo use its own broker in GML on 127.0.0.1 (no outside machine).
# Output: <Out>\gmmqtt-debugkey-<yyyyMMdd-HHmm>.apk, a release build signed with Android's debug key.
# Toolchain and the Gradle signing step: as in GMSensors' tools\android\build_android.ps1 (D:\Android: jdk17, sdk and
# gm_user, a copy of GameMaker's user folder). Runtime 2024.14.4.268.
$ErrorActionPreference = "Continue"  # PowerShell 5 turns a native tool's stderr into errors: failures are checked below
$repo = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
$rt = "C:\ProgramData\GameMakerStudio2\Cache\runtimes\runtime-2024.14.4.268"
$env:JAVA_HOME = "D:\Android\jdk17"; $env:ANDROID_HOME = "D:\Android\sdk"; $env:ANDROID_SDK_ROOT = "D:\Android\sdk"
$env:GRADLE_OPTS = "-Dorg.gradle.daemon=false"
$stamp = Get-Date -Format "yyyyMMdd-HHmm"
$src = "$Out\src_$stamp"
New-Item -ItemType Directory -Force $src | Out-Null
robocopy "$repo\source\GMMQTT_gml" $src /E /XD "$repo\source\GMMQTT_gml\extensions\GMMQTT\source" /NFL /NDL /NJH /NJS /NP | Out-Null
$pkg = "com.kaguva.gmmqtt"
if ($TestFiles) {
    New-Item -ItemType Directory -Force "$src\datafiles" | Out-Null
    $entries = Get-ChildItem $TestFiles -File | ForEach-Object {
        Copy-Item $_.FullName "$src\datafiles\"
        '    {"$GMIncludedFile":"","%Name":"' + $_.Name + '","CopyToMask":-1,"filePath":"datafiles","name":"' + $_.Name + '","resourceType":"GMIncludedFile","resourceVersion":"2.0",},'
    }
    $yyp = "$src\GMMQTT_Demo.yyp"
    $text = [IO.File]::ReadAllText($yyp)
    if (-not $text.Contains('"IncludedFiles": []')) { throw "IncludedFiles isn't empty in the .yyp: check this script" }
    [IO.File]::WriteAllText($yyp, $text.Replace('"IncludedFiles": []', "`"IncludedFiles`": [`n" + ($entries -join "`n") + "`n  ]"))
}
$log = "$Out\igor_$stamp.log"
Start-Process -WindowStyle Hidden "$env:ANDROID_HOME\platform-tools\adb.exe" "start-server"; Start-Sleep 3
Push-Location $src   # Igor writes output\<Project> under the folder it starts from: keep it in the copy
& "$rt\bin\igor\windows\x64\Igor.exe" -j=2 "--project=$src\GMMQTT_Demo.yyp" "--user=D:\Android\gm_user" "--runtimePath=$rt" "--cache=$src\_cache" "--temp=$src\_temp" "--config=Default" "--tf=$src\GMMQTT.apk" -- Android Package *> $log
Pop-Location
$proj = "$src\_cache\android\Default"
$gradle = "$proj\$pkg\build.gradle"
if (-not (Test-Path $gradle)) { throw "Igor made no Gradle project: see $log" }
$g = [IO.File]::ReadAllText($gradle)
$g = [regex]::Replace($g, "(?s)\tsigningConfigs \{.*?\n    \}\r?\n", "", 1)
$g = $g.Replace("signingConfig signingConfigs.release", "")
$g = $g.Replace("getIsDefault().set(true)", "getIsDefault().set(true)`n`t`t`tsigningConfig signingConfigs.debug")
[IO.File]::WriteAllText($gradle, $g)
Remove-Item "$proj\$pkg\build\outputs\apk\release\*.apk" -ErrorAction SilentlyContinue
& cmd /c "`"$proj\gradle\gradlew.bat`" -p `"$proj`" assembleRelease" *>> $log
$apk = Get-ChildItem "$proj\$pkg\build\outputs\apk\release\*.apk" -ErrorAction SilentlyContinue | Select-Object -First 1 -ExpandProperty FullName
if (-not $apk) { throw "No APK: see $log" }
$final = "$Out\gmmqtt-debugkey-$stamp.apk"
Copy-Item $apk $final
"APK: $final ($([math]::Round((Get-Item $final).Length/1MB, 1)) MB)"
"Log: $log"
