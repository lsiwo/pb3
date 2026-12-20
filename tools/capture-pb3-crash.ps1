# PB3 crash capture helper for Windows PowerShell
# Usage: powershell -ExecutionPolicy Bypass -File .\tools\capture-pb3-crash.ps1
# This only clears the in-memory logcat buffer, launches PB3, and writes diagnostic text files.
$ErrorActionPreference = "Stop"
$Package = "net.apex_designs.pb3"
$OutDir = Join-Path (Get-Location) ("PB3-diagnostics-" + (Get-Date -Format "yyyyMMdd-HHmmss"))
New-Item -ItemType Directory -Path $OutDir | Out-Null

$adb = Get-Command adb -ErrorAction SilentlyContinue
if (-not $adb) {
    throw "adb was not found. Install Android Platform Tools and add platform-tools to PATH."
}

$devices = & adb devices
$devices | Set-Content (Join-Path $OutDir "adb-devices.txt")
$online = $devices | Select-String -Pattern "^[^\s]+\s+device$"
if (-not $online) {
    throw "No authorized Android device found. Enable USB debugging, connect the phone and approve the RSA prompt."
}

& adb shell dumpsys package $Package 2>&1 | Set-Content (Join-Path $OutDir "package.txt")
& adb shell getprop ro.build.version.release 2>&1 | Set-Content (Join-Path $OutDir "android-release.txt")
& adb shell getprop ro.build.version.sdk 2>&1 | Set-Content (Join-Path $OutDir "android-sdk.txt")
& adb shell getprop ro.product.model 2>&1 | Set-Content (Join-Path $OutDir "device-model.txt")
& adb shell getprop ro.product.cpu.abilist 2>&1 | Set-Content (Join-Path $OutDir "abi-list.txt")
& adb shell df -h /data 2>&1 | Set-Content (Join-Path $OutDir "storage.txt")
& adb shell dumpsys gpu 2>&1 | Set-Content (Join-Path $OutDir "gpu.txt")

# Remove old logcat entries so the capture is limited to this reproduction.
& adb logcat -c
Write-Host "Launching Payback 3 now. Do not interact with the phone for 20 seconds."
& adb shell monkey -p $Package 1 2>&1 | Set-Content (Join-Path $OutDir "launch.txt")
Start-Sleep -Seconds 20

& adb logcat -d -b all -v threadtime 2>&1 | Set-Content (Join-Path $OutDir "PB3-crash-log.txt")
& adb shell dumpsys activity exit-info $Package 2>&1 | Set-Content (Join-Path $OutDir "exit-info.txt")
& adb shell dumpsys activity activities 2>&1 | Set-Content (Join-Path $OutDir "activities.txt")

Write-Host ""
Write-Host "Diagnostics saved to: $OutDir"
Write-Host "Send the entire folder ZIP or PB3-crash-log.txt plus exit-info.txt."
