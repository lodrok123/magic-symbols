@echo off
rem probar_ruta_demo.cmd - la ruta de la demo desde el principio (11/12/2026; 26/12: la cueva y el Bosque 01 son los prototipos): Cueva de Terra Fina -> Bosque 01 y 02
rem -> Monte Sumicio -> Bosque del Guardabosques (salida al este de la llegada a Sumicio). La tabla esta en nucleo\niveles.gd (RUTA_DEMO).
rem   probar_ruta_demo.cmd            empieza en la Cueva de Terra Fina (como Nueva partida)
rem   probar_ruta_demo.cmd terrafina  empieza en el pueblo de Terra Fina
rem   probar_ruta_demo.cmd sumicio    empieza en Monte Sumicio
setlocal EnableExtensions DisableDelayedExpansion
set "GODOT=%GODOT_EXE%"
if not exist "%GODOT%" set "GODOT="
if not defined GODOT if exist "%~dp0godot_local.txt" set /p "GODOT="<"%~dp0godot_local.txt"
set "GODOT=%GODOT:"=%"
if not exist "%GODOT%" set "GODOT=%~dp0Godot_v4.7.2-stable_win64.exe"
set "ESCENA=res://escenas/PruebaCuevaTerrafinaPrototipo01.tscn"
if /i "%~1"=="terrafina" set "ESCENA=res://escenas/PruebaTerraFina.tscn"
if /i "%~1"=="sumicio" set "ESCENA=res://escenas/PruebaMonteSumicio.tscn"
start "" "%GODOT%" --path "%~dp0.." %ESCENA%
