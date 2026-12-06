@echo off
rem Piloto de arte de la cueva V2 (6/12/2026): la cueva de prueba de Terra Fina con la camara A4 y el vestido del piloto.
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
"%GODOT%" --path "%~dp0.." res://laboratorios/piloto_cueva/PilotoCuevaV2.tscn
