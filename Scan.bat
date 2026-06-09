@echo off
rem Double-click to SCAN only - reports what is taking space, changes nothing.
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\cleanup.ps1"
echo.
pause
