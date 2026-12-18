@echo off
rem probar_demo_novedades.cmd - abre la DEMO DE NOVEDADES (15/12/2026): un nivel corto con un ejemplo de cada componente nuevo
rem (puente de tablas, campana, caldera de niebla, colmena, mazo colgado, balsa bajo la viga, torno con contrapeso y reactivos).
setlocal EnableExtensions DisableDelayedExpansion
set "GODOT=%GODOT_EXE%"
if not exist "%GODOT%" set "GODOT="
if not defined GODOT if exist "%~dp0godot_local.txt" set /p "GODOT="<"%~dp0godot_local.txt"
set "GODOT=%GODOT:"=%"
if not exist "%GODOT%" set "GODOT=%~dp0Godot_v4.7.2-stable_win64.exe"
start "" "%GODOT%" --path "%~dp0.." res://escenas/PruebaDemoNovedades.tscn
