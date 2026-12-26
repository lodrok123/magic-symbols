@echo off
rem 22/12/2026 - Los once puzles de quimica del entorno (plantillas qe_*) en tres niveles. Al cerrar uno se abre el siguiente. R: reiniciar.
rem Uno solo: probar_quimica_puzles.cmd Cueva   (o Bosque, o Ruinas)
rem Se regeneran con: godot --headless --path . --script res://herramientas/crear_ptquimica.gd
setlocal
set "RAIZ=%~dp0.."
set "GODOT=%GODOT_EXE%"
if "%GODOT%"=="" set /p GODOT=<"%~dp0godot_local.txt"
if not exist "%GODOT%" set "GODOT=%~dp0Godot_v4.7.2-stable_win64.exe"
if not exist "%GODOT%" (echo No se encuentra Godot. Revisa tools\godot_local.txt & pause & exit /b 1)
set "CUALES=Cueva Bosque Ruinas"
if not "%~1"=="" set "CUALES=%~1"
for %%N in (%CUALES%) do "%GODOT%" --path "%RAIZ%" res://escenas/PruebaPtQuimica%%N.tscn
