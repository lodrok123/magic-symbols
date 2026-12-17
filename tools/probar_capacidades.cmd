@echo off
rem 17/12/2026 - Playtest del plan de capacidades (docs/PLAN_CAPACIDADES_2026-12-17.md).
rem Abre primero la Cueva de Terra Fina y, al cerrarla, BosquePiloto01. En los dos: Ctrl+F6 apaga y enciende las mejoras para comparar.
setlocal
set "RAIZ=%~dp0.."
set "GODOT=%GODOT_EXE%"
if "%GODOT%"=="" if exist "%~dp0godot_local.txt" set /p GODOT=<"%~dp0godot_local.txt"
if not exist "%GODOT%" set "GODOT=%~dp0Godot_v4.7.2-stable_win64.exe"
if not exist "%GODOT%" (echo No se encuentra Godot. Revisa tools\godot_local.txt & pause & exit /b 1)
echo Cueva de Terra Fina: Ctrl+F6 = mejoras si/no. Cierra la ventana para pasar al bosque.
"%GODOT%" --path "%RAIZ%" res://escenas/PruebaCuevaTerrafinaPrototipo01.tscn
echo BosquePiloto01: Ctrl+F6 = mejoras si/no.
"%GODOT%" --path "%RAIZ%" res://escenas/PruebaBosquePiloto01.tscn
