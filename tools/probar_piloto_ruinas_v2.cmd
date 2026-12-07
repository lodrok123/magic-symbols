@echo off
rem Piloto de arte de las ruinas V2 (7/12/2026): la ciudadela (patio, capilla, carcel, claustro, torre) con todas las piezas del pack.
rem   Ctrl+F1 alterna el piloto y la base - Ctrl+F2 paleta armonizada / luz de la V1 - Ins / Supr camara - Esc suelta el cursor
setlocal EnableExtensions DisableDelayedExpansion
set "GODOT=%GODOT_EXE%"
if not defined GODOT if exist "%~dp0godot_local.txt" set /p "GODOT="<"%~dp0godot_local.txt"
set "GODOT=%GODOT:"=%"
if not exist "%GODOT%" (
    echo No se encuentra Godot. Revisa tools\godot_local.txt.
    pause
    exit /b 1
)
"%GODOT%" --path "%~dp0.." res://laboratorios/piloto_ruinas/PilotoRuinasV2.tscn
