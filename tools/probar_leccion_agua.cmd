@echo off
rem LA LECCION DE AGUA DE MARIMANTA (Monte Sumicio). Uso: tools\probar_leccion_agua.cmd [torre|corral|camino|hoja]
rem F6 reinicia la parada, F7 pasa a la siguiente. Partida vacia; no se guarda nada.
setlocal
set "RAIZ=%~dp0.."
set "GODOT=%GODOT_EXE%"
if "%GODOT%"=="" if exist "%~dp0godot_local.txt" set /p GODOT=<"%~dp0godot_local.txt"
if not exist "%GODOT%" set "GODOT=%~dp0Godot_v4.7.2-stable_win64.exe"
if not exist "%GODOT%" (echo No se encuentra Godot. Revisa tools\godot_local.txt & pause & exit /b 1)
set "PARADA=%~1"
if "%PARADA%"=="" set "PARADA=torre"
"%GODOT%" --path "%RAIZ%" res://escenas/PruebaLeccionAgua.tscn -- parada=%PARADA%
