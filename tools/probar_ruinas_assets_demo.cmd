@echo off
setlocal EnableExtensions DisableDelayedExpansion
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0probar_ruinas_assets_demo.ps1" %*
if errorlevel 1 pause
