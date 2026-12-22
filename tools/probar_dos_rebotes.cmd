@echo off
rem 22/12/2026 - Bosque 01: el sitio que pide reescribir (docs\PROPUESTA_RUTA_REESCRIBIR_2026-12-22.md). Se llega con flecha + rebote; al norte, la antorcha de los dos rebotes.
setlocal
set "RAIZ=%~dp0.."
set "GODOT=%GODOT_EXE%"
if "%GODOT%"=="" set /p GODOT=<"%~dp0godot_local.txt"
if not exist "%GODOT%" set "GODOT=%~dp0Godot_v4.7.2-stable_win64.exe"
if not exist "%GODOT%" (echo No se encuentra Godot. Revisa tools\godot_local.txt & pause & exit /b 1)
"%GODOT%" --path "%RAIZ%" res://escenas/ProbarDosRebotes.tscn
