@echo off
rem probar_ruta_demo.cmd - la ruta de la demo desde el principio (11/12/2026): Terra Fina -> Cueva de Terra Fina -> Bosque 01 y 02 (provisionales: BosqueProto01/02)
rem -> Puesto del guardabosques -> Cueva del Canouro -> Puesto -> Bosque 02 -> Monte Sumicio -> Gondemunde. La tabla esta en nucleo\niveles.gd (RUTA_DEMO).
rem   probar_ruta_demo.cmd            empieza en Terra Fina (como Nueva partida)
rem   probar_ruta_demo.cmd cueva      empieza en la cueva
rem   probar_ruta_demo.cmd sumicio    empieza en Monte Sumicio
setlocal EnableExtensions DisableDelayedExpansion
set "GODOT=%GODOT_EXE%"
if not exist "%GODOT%" set "GODOT="
if not defined GODOT if exist "%~dp0godot_local.txt" set /p "GODOT="<"%~dp0godot_local.txt"
set "GODOT=%GODOT:"=%"
if not exist "%GODOT%" set "GODOT=%~dp0Godot_v4.7.2-stable_win64.exe"
set "ESCENA=res://escenas/PruebaTerraFina.tscn"
if /i "%~1"=="cueva" set "ESCENA=res://escenas/CuevaTerraFina.tscn"
if /i "%~1"=="sumicio" set "ESCENA=res://escenas/PruebaMonteSumicio.tscn"
start "" "%GODOT%" --path "%~dp0.." %ESCENA%
