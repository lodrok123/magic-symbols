@echo off
rem probar_bosque02.cmd - abre Bosque 02 (11/12/2026). Para ver el encargo de Marimanta: el helecho esta en el claro de la linde (oeste del arroyo,
rem junto al inicio) y el nido en la pradera alta (este). Con el encargo recibido (desde Monte Sumicio) la flecha del borde los senala.
setlocal EnableExtensions DisableDelayedExpansion
set "GODOT=%GODOT_EXE%"
if not exist "%GODOT%" set "GODOT="
if not defined GODOT if exist "%~dp0godot_local.txt" set /p "GODOT="<"%~dp0godot_local.txt"
set "GODOT=%GODOT:"=%"
if not exist "%GODOT%" set "GODOT=%~dp0Godot_v4.7.2-stable_win64.exe"
start "" "%GODOT%" --path "%~dp0.." res://escenas/PruebaBosque02.tscn
