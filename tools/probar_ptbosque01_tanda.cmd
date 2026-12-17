@echo off
rem 17/12/2026 - Nivel de revision PtBosque01Tanda: los cinco puzles de la tanda bosque01_sin_flecha montados (plantillas b1_*). R: reiniciar.
rem Se regenera con: godot --headless --path . --script res://herramientas/crear_ptbosque01_tanda.gd
setlocal
set "RAIZ=%~dp0.."
set "GODOT=%GODOT_EXE%"
if "%GODOT%"=="" set /p GODOT=<"%~dp0godot_local.txt"
if not exist "%GODOT%" set "GODOT=%~dp0Godot_v4.7.2-stable_win64.exe"
if not exist "%GODOT%" (echo No se encuentra Godot. Revisa tools\godot_local.txt & pause & exit /b 1)
if not exist "%RAIZ%\escenas\PruebaPtBosque01Tanda.tscn" (echo Falta el nivel: ejecuta herramientas\crear_ptbosque01_tanda.gd & pause & exit /b 1)
"%GODOT%" --path "%RAIZ%" res://escenas/PruebaPtBosque01Tanda.tscn
