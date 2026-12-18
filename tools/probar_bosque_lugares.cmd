@echo off
rem probar_bosque_lugares.cmd - abre BosqueLugares01 (12/12/2026): el plano de BosqueProto02 con los nueve lugares unicos del bosque
rem en sus claros. Es un nivel de prueba, no de la ruta. Lo genera herramientas/generar_bosque_lugares.gd.
setlocal EnableExtensions DisableDelayedExpansion
set "GODOT=%GODOT_EXE%"
if not exist "%GODOT%" set "GODOT="
if not defined GODOT if exist "%~dp0godot_local.txt" set /p "GODOT="<"%~dp0godot_local.txt"
set "GODOT=%GODOT:"=%"
if not exist "%GODOT%" set "GODOT=%~dp0Godot_v4.7.2-stable_win64.exe"
start "" "%GODOT%" --path "%~dp0.." res://escenas/PruebaBosqueLugares01.tscn
