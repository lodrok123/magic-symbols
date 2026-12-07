@echo off
rem 6/12/2026 - Nivel de muestra de las salas combinadas (tools\combinar_puzles.py). Alt + numero: entrada de cada sala. R: reiniciar.
setlocal
set "RAIZ=%~dp0.."
set "GODOT=%GODOT_EXE%"
if "%GODOT%"=="" set /p GODOT=<"%~dp0godot_local.txt"
if not exist "%GODOT%" set "GODOT=%~dp0Godot_v4.7.2-stable_win64.exe"
if not exist "%GODOT%" (echo No se encuentra Godot. Revisa tools\godot_local.txt & pause & exit /b 1)
if not exist "%RAIZ%\escenas\PruebaPtCombinados.tscn" (echo Falta el mapa: ejecuta herramientas\generar_combinados_demo.gd con -- --exportar & pause & exit /b 1)
"%GODOT%" --path "%RAIZ%" res://escenas/PruebaPtCombinados.tscn
