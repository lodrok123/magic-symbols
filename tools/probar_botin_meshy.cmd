@echo off
rem Muestra del botin de Meshy (31/12/2026): los doce objetos en el suelo del Bosque. X los vuelve a soltar. Partida aparte.
setlocal
cd /d "%~dp0.."
set "GODOT_GEN="
if exist "tools\godot_local.txt" set /p GODOT_GEN=<"tools\godot_local.txt"
if defined GODOT_GEN if not exist "%GODOT_GEN%" set "GODOT_GEN="
if not defined GODOT_GEN set "GODOT_GEN=%CD%\tools\Godot_v4.7.2-stable_win64.exe"
if not exist "%GODOT_GEN%" (
	echo No encuentro Godot. Pon su ruta en tools\godot_local.txt o deja tools\Godot_v4.7.2-stable_win64.exe.
	pause
	exit /b 1
)
"%GODOT_GEN%" --path "%CD%" res://laboratorios/MuestraBotin.tscn
