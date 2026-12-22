@echo off
powershell.exe -NoProfile -STA -File "%~dp0Launch-Pudge.ps1"
if errorlevel 1 pause
