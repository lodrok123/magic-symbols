@echo off
rem probar_senuelos.cmd - abre la PRUEBA DE SENUELOS (15/12/2026): la campana que atrae a los goblins y la caldera cuyo vapor tapa la vista.
setlocal EnableExtensions DisableDelayedExpansion
set "GODOT=%GODOT_EXE%"
if not exist "%GODOT%" set "GODOT="
if not defined GODOT if exist "%~dp0godot_local.txt" set /p "GODOT="<"%~dp0godot_local.txt"
set "GODOT=%GODOT:"=%"
if not exist "%GODOT%" set "GODOT=%~dp0Godot_v4.7.2-stable_win64.exe"
start "" "%GODOT%" --path "%~dp0.." res://escenas/PruebaSenuelos.tscn
