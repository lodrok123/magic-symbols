@echo off
rem 24/12/2026 - Posicion bajo los pies. Teclas 1, 2 y 3: hechizos ya puestos. P apaga y enciende la regla nueva. Alt+1, Alt+2 y Alt+3 llevan a cada sitio.
rem Prueba: godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_posicion_pies.gd
setlocal
set "RAIZ=%~dp0.."
set "GODOT=%GODOT_EXE%"
if "%GODOT%"=="" set /p GODOT=<"%~dp0godot_local.txt"
if not exist "%GODOT%" set "GODOT=%~dp0Godot_v4.7.2-stable_win64.exe"
if not exist "%GODOT%" (echo No se encuentra Godot. Revisa tools\godot_local.txt & pause & exit /b 1)
"%GODOT%" --path "%RAIZ%" res://escenas/PruebaPtPosicion.tscn
