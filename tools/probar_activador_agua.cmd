@echo off
rem 7/12/2026 - Embudo + flotador y surcos con cerrojo (PtActivadorAgua). Alt + numero: entrada de cada sala. R: reiniciar.
rem 1 Brasero y pila · 2 Todo con agua · 3 La reja que se seca · 4 Pila y placa
setlocal
set "RAIZ=%~dp0.."
set "GODOT=%GODOT_EXE%"
if "%GODOT%"=="" set /p GODOT=<"%~dp0godot_local.txt"
if not exist "%GODOT%" set "GODOT=%~dp0Godot_v4.7.2-stable_win64.exe"
if not exist "%GODOT%" (echo No se encuentra Godot. Revisa tools\godot_local.txt & pause & exit /b 1)
if not exist "%RAIZ%\escenas\PruebaPtActivadorAgua.tscn" (echo Falta el mapa: ejecuta herramientas\generar_activador_agua_demo.gd con -- --exportar & pause & exit /b 1)
"%GODOT%" --path "%RAIZ%" res://escenas/PruebaPtActivadorAgua.tscn
