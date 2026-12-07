@echo off
rem Piloto de arte de la cueva V4 (7/12/2026): zocalo al pie de las paredes, grupos en lo abierto, mina vestida y suelo con zonas.
rem   Ctrl+F2 alterna V4 y V3 · Ctrl+F1 alterna el piloto y la base · Ctrl+1..7 salta de sala · Ins / Supr camara · Esc suelta el cursor
setlocal EnableExtensions DisableDelayedExpansion
set "GODOT=%GODOT_EXE%"
if not defined GODOT if exist "%~dp0godot_local.txt" set /p "GODOT="<"%~dp0godot_local.txt"
set "GODOT=%GODOT:"=%"
if not exist "%GODOT%" (
    echo No se encuentra Godot. Revisa tools\godot_local.txt.
    pause
    exit /b 1
)
"%GODOT%" --path "%~dp0.." res://laboratorios/piloto_cueva/PilotoCuevaV4.tscn
