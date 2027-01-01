@echo off
rem probar_ruta_demo.cmd - la ruta de la demo desde el principio, como en docs\RUTA_DEMO.md: Cueva de Terra Fina -> Bosque 01 -> Bosque 02 -> Bosque 03 (el puesto)
rem -> Cueva del Canouro -> puesto -> Bosque 02 -> Monte Sumicio, donde acaba esta build (HiloDemo.FIN_DE_LA_BUILD). La tabla esta en nucleo\niveles.gd (RUTA_DEMO).
rem   probar_ruta_demo.cmd            empieza en la Cueva de Terra Fina (como Nueva partida)
rem   probar_ruta_demo.cmd canouro    empieza en la Cueva del Canouro
rem   probar_ruta_demo.cmd sumicio    empieza en Monte Sumicio
setlocal EnableExtensions DisableDelayedExpansion
set "GODOT=%GODOT_EXE%"
if not exist "%GODOT%" set "GODOT="
if not defined GODOT if exist "%~dp0godot_local.txt" set /p "GODOT="<"%~dp0godot_local.txt"
set "GODOT=%GODOT:"=%"
if not exist "%GODOT%" set "GODOT=%~dp0Godot_v4.7.2-stable_win64.exe"
set "ESCENA=res://escenas/TerrafinaC.tscn"
if /i "%~1"=="canouro" set "ESCENA=res://escenas/CuevaCanouro.tscn"
if /i "%~1"=="sumicio" set "ESCENA=res://escenas/PruebaMonteSumicio.tscn"
start "" "%GODOT%" --path "%~dp0.." %ESCENA%
