@echo off
rem Double-click to CLEAN. Tier-1 caches are cleaned automatically,
rem everything else asks you first. Right-click "Run as administrator"
rem to also clean Windows temp / Update cache.
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\cleanup.ps1" -Clean
echo.
pause
