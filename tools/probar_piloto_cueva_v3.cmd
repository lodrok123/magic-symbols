@echo off
rem Piloto de arte de la cueva V3 (7/12/2026): focos por sala, afloramientos, musgo propio, pozos con forma y presupuesto de sombras.
rem   Ctrl+F1 alterna el piloto y la base · Ctrl+1..7 salta de sala · Ins / Supr camara · Esc suelta el cursor
setlocal EnableExtensions DisableDelayedExpansion
set "GODOT=%GODOT_EXE%"
if not defined GODOT if exist "%~dp0godot_local.txt" set /p "GODOT="<"%~dp0godot_local.txt"
set "GODOT=%GODOT:"=%"
if not exist "%GODOT%" (
    echo No se encuentra Godot. Revisa tools\godot_local.txt.
    pause
    exit /b 1
)
"%GODOT%" --path "%~dp0.." res://laboratorios/piloto_cueva/PilotoCuevaV3.tscn
