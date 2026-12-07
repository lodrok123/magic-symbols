@echo off
setlocal EnableExtensions DisableDelayedExpansion
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0probar_puzles_concepto.ps1" %*
if errorlevel 1 pause
