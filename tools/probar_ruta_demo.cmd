@echo off
rem probar_ruta_demo.cmd - la ruta de la demo desde el principio (31/12/2026): Cueva de Terra Fina -> Bosque 01 (Bosque01Prototipo01) -> Bosque 02 (provisional: BosqueProto02)
rem -> Monte Sumicio -> Bosque del Guardabosques -> Cueva del Canouro. La tabla esta en nucleo\niveles.gd (RUTA_DEMO).
rem   probar_ruta_demo.cmd            empieza en la cueva (como Nueva partida)
rem   probar_ruta_demo.cmd bosque     empieza en el Bosque 01
rem   probar_ruta_demo.cmd sumicio    empieza en Monte Sumicio
setlocal EnableExtensions DisableDelayedExpansion
set "GODOT=%GODOT_EXE%"
if not exist "%GODOT%" set "GODOT="
if not defined GODOT if exist "%~dp0godot_local.txt" set /p "GODOT="<"%~dp0godot_local.txt"
set "GODOT=%GODOT:"=%"
if not exist "%GODOT%" set "GODOT=%~dp0Godot_v4.7.2-stable_win64.exe"
set "ESCENA=res://escenas/CuevaTerraFina.tscn"
if /i "%~1"=="bosque" set "ESCENA=res://escenas/PruebaBosque01Prototipo01.tscn"
if /i "%~1"=="sumicio" set "ESCENA=res://escenas/PruebaMonteSumicio.tscn"
start "" "%GODOT%" --path "%~dp0.." %ESCENA%
