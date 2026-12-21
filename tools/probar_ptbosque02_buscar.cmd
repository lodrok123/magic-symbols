@echo off
rem 18/12/2026 - Nivel de revision PtBosque02Buscar: el farol que no para y el farol que se balancea en la ruina (b2_farol_ruina). R: reiniciar.
rem Se regenera con: godot --headless --path . --script res://herramientas/crear_ptbosque02_buscar.gd
setlocal
set "RAIZ=%~dp0.."
set "GODOT=%GODOT_EXE%"
if "%GODOT%"=="" set /p GODOT=<"%~dp0godot_local.txt"
if not exist "%GODOT%" set "GODOT=%~dp0Godot_v4.7.2-stable_win64.exe"
if not exist "%GODOT%" (echo No se encuentra Godot. Revisa tools\godot_local.txt & pause & exit /b 1)
if not exist "%RAIZ%\escenas\PruebaPtBosque02Buscar.tscn" (echo Falta el nivel: ejecuta herramientas\crear_ptbosque02_buscar.gd & pause & exit /b 1)
"%GODOT%" --path "%RAIZ%" res://escenas/PruebaPtBosque02Buscar.tscn
