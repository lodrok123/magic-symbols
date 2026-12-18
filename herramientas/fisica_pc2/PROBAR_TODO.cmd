@echo off
setlocal
cd /d "%~dp0"
if not exist "project.godot" (
 echo Extrae primero el paquete completo en una ruta corta como C:\MS.
 pause
 exit /b 2
)
powershell.exe -NoLogo -NoProfile -File "%~dp0herramientas\fisica_pc2\ejecutar.ps1"
set "codigo=%errorlevel%"
if not "%codigo%"=="0" echo Revisa el resumen o el error mostrado arriba.
pause
exit /b %codigo%
