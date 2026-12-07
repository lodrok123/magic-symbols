@echo off
rem Cueva de Terra Fina rehecha (7/12/2026): pasillo con ramales, 8 puzles aceptados y el cofre de la linea al final.
rem   Documento: docs\CUEVA_TERRAFINA_2026-12-07.md · plano: docs\capturas\cueva_terrafina_2026-12-07\plano.png
setlocal EnableExtensions DisableDelayedExpansion
set "GODOT=%GODOT_EXE%"
if not defined GODOT if exist "%~dp0godot_local.txt" set /p "GODOT="<"%~dp0godot_local.txt"
set "GODOT=%GODOT:"=%"
if not exist "%GODOT%" (
    echo No se encuentra Godot. Revisa tools\godot_local.txt.
    pause
    exit /b 1
)
"%GODOT%" --path "%~dp0.." res://escenas/PruebaCueva_Terrafina.tscn
