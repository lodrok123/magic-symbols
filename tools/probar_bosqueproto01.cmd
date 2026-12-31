@echo off
rem probar_bosqueproto01.cmd - abre BosqueProto01 (11/12/2026), el Bosque 01 de la ruta de la demo hasta el 31/12/2026 (ahora, Bosque01Prototipo01). Para ver las tres salas cambiadas
rem (la manada al salto, el eje de resina y la arena reactiva) y los rotulos de sala sin pista.
setlocal EnableExtensions DisableDelayedExpansion
set "GODOT=%GODOT_EXE%"
if not exist "%GODOT%" set "GODOT="
if not defined GODOT if exist "%~dp0godot_local.txt" set /p "GODOT="<"%~dp0godot_local.txt"
set "GODOT=%GODOT:"=%"
if not exist "%GODOT%" set "GODOT=%~dp0Godot_v4.7.2-stable_win64.exe"
start "" "%GODOT%" --path "%~dp0.." res://escenas/PruebaBosqueProto01.tscn
