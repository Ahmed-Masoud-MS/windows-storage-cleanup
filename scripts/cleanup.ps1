# windows-storage-cleanup — report and clean regenerable caches & system junk on Windows.
#
#   .\cleanup.ps1            scan (default): report sizes. Changes NOTHING.
#   .\cleanup.ps1 -Clean     delete Tier-1 caches automatically, ask Y/N for Tier-2 items.
#
# CLIENT-MACHINE SAFE BY DESIGN:
#   - Never touches Documents, Desktop, Downloads, Pictures, or any user-created file.
#   - Never touches OneDrive / SharePoint synced folders or network drives.
#   - Never touches browser profiles, passwords, cookies, or signed-in sessions.
#   - Never edits the registry, never disables services, never uninstalls anything.
#   - Recycle Bin is only emptied after an explicit Y (it may hold files someone wants back).
#
# Works on Windows PowerShell 5.1 (preinstalled everywhere) and PowerShell 7+.

param([switch]$Clean)

$ErrorActionPreference = 'SilentlyContinue'
$IsAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()
           ).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)

function Section($t) { Write-Host "`n== $t ==" -ForegroundColor Cyan }
function Note($t)    { Write-Host "  $t" -ForegroundColor Yellow }

function Get-FolderMB($path) {
    if (-not (Test-Path $path)) { return $null }
    $b = (Get-ChildItem $path -Recurse -Force -ErrorAction SilentlyContinue |
          Measure-Object -Property Length -Sum).Sum
    if ($null -eq $b) { $b = 0 }
    [math]::Round($b / 1MB)
}

function Show-Row($path, $label) {
    $mb = Get-FolderMB $path
    if ($null -ne $mb) {
        if (-not $label) { $label = $path }
        Write-Host ("  {0,8} MB  {1}" -f $mb, $label)
    }
}

function Ask($question) {
    $reply = Read-Host "  $question [y/N]"
    return ($reply -eq 'y' -or $reply -eq 'Y')
}

function Zap($path, $label) {
    # Deletes CONTENTS of a cache folder. Locked/in-use files are skipped automatically.
    if (-not (Test-Path $path)) { return }
    $mb = Get-FolderMB $path
    Get-ChildItem $path -Force -ErrorAction SilentlyContinue |
        Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
    if (-not $label) { $label = $path }
    Write-Host ("  cleaned ~{0} MB  {1}" -f $mb, $label) -ForegroundColor Green
}

function Zap-OldFiles($path, $days, $label) {
    # Deletes only files older than $days inside a temp folder; skips anything locked.
    if (-not (Test-Path $path)) { return }
    $cutoff = (Get-Date).AddDays(-$days)
    $old = Get-ChildItem $path -Recurse -Force -ErrorAction SilentlyContinue |
           Where-Object { $_.LastWriteTime -lt $cutoff }
    $mb = [math]::Round((($old | Measure-Object -Property Length -Sum).Sum) / 1MB)
    $old | Sort-Object FullName -Descending |
        Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
    Write-Host ("  cleaned ~{0} MB  {1} (files older than {2} days)" -f $mb, $label, $days) -ForegroundColor Green
}

# ---------------------------------------------------------------- scan

$drive = Get-CimInstance Win32_LogicalDisk -Filter "DeviceID='C:'"
$freeBefore = $drive.FreeSpace

Section "Disk"
Write-Host ("  C:  {0} GB total, {1} GB free ({2}%)" -f `
    [math]::Round($drive.Size / 1GB), [math]::Round($drive.FreeSpace / 1GB),
    [math]::Round(100 * $drive.FreeSpace / $drive.Size))
if (-not $IsAdmin) { Note "Not elevated - system-wide items (Windows Temp, Update cache) are reported but need 'Run as administrator' to clean." }

Section "Temp & system junk"
Show-Row $env:TEMP                                        "User temp ($env:TEMP)"
Show-Row "$env:windir\Temp"                               "Windows temp"
Show-Row "$env:windir\SoftwareDistribution\Download"      "Windows Update download cache"
Show-Row "$env:windir\ServiceProfiles\NetworkService\AppData\Local\Microsoft\Windows\DeliveryOptimization" "Delivery Optimization cache"
Show-Row "$env:LOCALAPPDATA\Microsoft\Windows\WER"        "Error reports (user)"
Show-Row "$env:ProgramData\Microsoft\Windows\WER"         "Error reports (system)"
Show-Row "$env:LOCALAPPDATA\Microsoft\Windows\Explorer"   "Thumbnail cache"
Show-Row "$env:LOCALAPPDATA\Microsoft\Windows\INetCache"  "Legacy IE/Office web cache"
Show-Row "C:\Windows.old"                                 "Windows.old (previous Windows - remove via Disk Cleanup)"
if (Test-Path "$env:SystemDrive\hiberfil.sys") {
    $h = [math]::Round((Get-Item "$env:SystemDrive\hiberfil.sys" -Force).Length / 1MB)
    Write-Host ("  {0,8} MB  hiberfil.sys (hibernation - informational only, not deleted)" -f $h)
}

Section "Browser caches (profiles/passwords are NOT part of this)"
Show-Row "$env:LOCALAPPDATA\Microsoft\Edge\User Data\Default\Cache"        "Edge cache"
Show-Row "$env:LOCALAPPDATA\Google\Chrome\User Data\Default\Cache"         "Chrome cache"
Show-Row "$env:LOCALAPPDATA\BraveSoftware\Brave-Browser\User Data\Default\Cache" "Brave cache"
Show-Row "$env:LOCALAPPDATA\Mozilla\Firefox\Profiles"                      "Firefox profiles folder (caches inside)"

Section "App & dev caches"
Show-Row "$env:APPDATA\Microsoft\Teams"                   "Teams (classic) cache"
Show-Row "$env:LOCALAPPDATA\Packages\MSTeams_8wekyb3d8bbwe\LocalCache" "Teams (new) cache"
Show-Row "$env:LOCALAPPDATA\npm-cache"                    "npm cache"
Show-Row "$env:LOCALAPPDATA\pip\cache"                    "pip cache"
Show-Row "$env:LOCALAPPDATA\NuGet\v3-cache"               "NuGet cache"
Show-Row "$env:LOCALAPPDATA\Temp\chocolatey"              "Chocolatey temp"

Section "Largest folders in LocalAppData (top 10 - review only, nothing here is auto-deleted)"
Get-ChildItem $env:LOCALAPPDATA -Directory -ErrorAction SilentlyContinue | ForEach-Object {
    [pscustomobject]@{ MB = Get-FolderMB $_.FullName; Path = $_.FullName }
} | Sort-Object MB -Descending | Select-Object -First 10 | ForEach-Object {
    Write-Host ("  {0,8} MB  {1}" -f $_.MB, $_.Path)
}
Note "Folders for apps you have UNINSTALLED can be removed - verify the app is really gone first."

if (-not $Clean) {
    Write-Host "`nScan only - nothing was deleted. Run with -Clean to clean." -ForegroundColor Green
    exit 0
}

# ---------------------------------------------------------------- clean

Section "Tier 1: cleaning regenerable caches"
Zap-OldFiles $env:TEMP 2 "User temp"
Zap "$env:LOCALAPPDATA\Microsoft\Windows\INetCache" "Legacy web cache"
Zap "$env:LOCALAPPDATA\Microsoft\Windows\WER"       "Error reports (user)"
if (Get-Command npm  -ErrorAction SilentlyContinue) { npm cache clean --force 2>$null | Out-Null; Write-Host "  npm cache cleaned" -ForegroundColor Green }
if (Get-Command pip  -ErrorAction SilentlyContinue) { pip cache purge 2>$null | Out-Null; Write-Host "  pip cache purged" -ForegroundColor Green }

if ($IsAdmin) {
    Zap-OldFiles "$env:windir\Temp" 2 "Windows temp"
    Zap-OldFiles "$env:windir\SoftwareDistribution\Download" 10 "Windows Update download cache"
    Zap "$env:ProgramData\Microsoft\Windows\WER" "Error reports (system)"
    if (Get-Command Delete-DeliveryOptimizationCache -ErrorAction SilentlyContinue) {
        Delete-DeliveryOptimizationCache -Force
        Write-Host "  Delivery Optimization cache cleared" -ForegroundColor Green
    }
} else {
    Note "Skipped Windows temp / Update cache / system error reports (needs Run as administrator)."
}

Section "Tier 2: optional - asked one by one"
if (Ask "Clear browser HTTP caches (close browsers first; keeps you signed in, bookmarks/passwords untouched)?") {
    Zap "$env:LOCALAPPDATA\Microsoft\Edge\User Data\Default\Cache"                "Edge cache"
    Zap "$env:LOCALAPPDATA\Microsoft\Edge\User Data\Default\Code Cache"           "Edge code cache"
    Zap "$env:LOCALAPPDATA\Google\Chrome\User Data\Default\Cache"                 "Chrome cache"
    Zap "$env:LOCALAPPDATA\Google\Chrome\User Data\Default\Code Cache"            "Chrome code cache"
    Zap "$env:LOCALAPPDATA\BraveSoftware\Brave-Browser\User Data\Default\Cache"   "Brave cache"
}
if ((Test-Path "$env:APPDATA\Microsoft\Teams") -and (Ask "Clear classic Teams cache (Teams must be closed; first start afterwards is slower)?")) {
    Zap "$env:APPDATA\Microsoft\Teams\Cache" "Teams cache"
    Zap "$env:APPDATA\Microsoft\Teams\Service Worker\CacheStorage" "Teams service-worker cache"
}
if (Ask "Empty the Recycle Bin? CAREFUL on someone else's PC - it may hold files they still want back") {
    Clear-RecycleBin -Force -ErrorAction SilentlyContinue
    Write-Host "  Recycle Bin emptied" -ForegroundColor Green
}
if ($IsAdmin -and (Ask "Run Windows component-store cleanup (DISM StartComponentCleanup - official, safe, can take 10+ min)?")) {
    Dism.exe /Online /Cleanup-Image /StartComponentCleanup
}
if (Test-Path "C:\Windows.old") {
    Note "Windows.old found - do NOT delete by hand. Use: Disk Cleanup (cleanmgr) -> 'Previous Windows installation(s)'."
}

Section "Result"
$freeAfter = (Get-CimInstance Win32_LogicalDisk -Filter "DeviceID='C:'").FreeSpace
Write-Host ("  C: free now: {0} GB  (~{1} MB recovered)" -f `
    [math]::Round($freeAfter / 1GB), [math]::Round(($freeAfter - $freeBefore) / 1MB)) -ForegroundColor Green
Note "Nothing outside caches/temp was touched. Documents, Downloads, OneDrive and all personal files are untouched."
