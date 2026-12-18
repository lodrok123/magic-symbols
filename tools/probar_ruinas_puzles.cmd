@echo off
rem 16/12/2026 - Mazmorra de ruinas con los puzles de hoy: agua, fuego, peso y la pieza logica (8 salas). Alt + numero: entrada de cada sala. R: reiniciar.
setlocal
set "RAIZ=%~dp0.."
set "GODOT=%GODOT_EXE%"
if "%GODOT%"=="" set /p GODOT=<"%~dp0godot_local.txt"
if not exist "%GODOT%" set "GODOT=%~dp0Godot_v4.7.2-stable_win64.exe"
if not exist "%GODOT%" (echo No se encuentra Godot. Revisa tools\godot_local.txt & pause & exit /b 1)
if not exist "%RAIZ%\escenas\PruebaPtRuinasPuzles.tscn" (echo Falta el mapa: ejecuta herramientas\generar_ruinas_puzles.gd con -- --exportar & pause & exit /b 1)
"%GODOT%" --path "%RAIZ%" res://escenas/PruebaPtRuinasPuzles.tscn
