@echo off
rem 22/12/2026 - Los cinco puzles de rampas y pesos en ruinas (plantillas cr_*). Alt + numero: ir a la sala. Intro: revisarla. R: reiniciar.
rem Se regenera con: godot --headless --path . --script res://herramientas/crear_ptcuestas_ruinas.gd
setlocal
set "RAIZ=%~dp0.."
set "GODOT=%GODOT_EXE%"
if "%GODOT%"=="" set /p GODOT=<"%~dp0godot_local.txt"
if not exist "%GODOT%" set "GODOT=%~dp0Godot_v4.7.2-stable_win64.exe"
if not exist "%GODOT%" (echo No se encuentra Godot. Revisa tools\godot_local.txt & pause & exit /b 1)
"%GODOT%" --path "%RAIZ%" res://escenas/PruebaPtCuestasRuinas.tscn
