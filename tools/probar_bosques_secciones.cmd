@echo off
rem probar_bosques_secciones.cmd - 01/01/2027: hierba por secciones, camino y recolectables en los dos bosques de la ruta.
rem   probar_bosques_secciones.cmd      abre el Bosque 01
rem   probar_bosques_secciones.cmd 2    abre el Bosque 02
setlocal EnableExtensions DisableDelayedExpansion
set "GODOT=%GODOT_EXE%"
if not exist "%GODOT%" set "GODOT="
if not defined GODOT if exist "%~dp0godot_local.txt" set /p "GODOT="<"%~dp0godot_local.txt"
set "GODOT=%GODOT:"=%"
if not exist "%GODOT%" set "GODOT=%~dp0Godot_v4.7.2-stable_win64.exe"
set "ESCENA=res://escenas/PruebaBosque01Prototipo01.tscn"
if "%~1"=="2" set "ESCENA=res://escenas/PruebaBosqueProto02.tscn"
start "" "%GODOT%" --path "%~dp0.." %ESCENA%
