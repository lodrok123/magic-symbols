@echo off
setlocal
cd /d "%~dp0"
powershell.exe -NoLogo -NoProfile -File "%~dp0herramientas\fisica_pc2\ejecutar.ps1" -SoloInteracciones
set "codigo=%errorlevel%"
pause
exit /b %codigo%
