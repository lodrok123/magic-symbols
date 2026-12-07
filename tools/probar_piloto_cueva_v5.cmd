@echo off
rem Piloto de arte de la cueva V5 (7/12/2026): recorrido en el suelo, masas en la galeria, un hito por sala, musgo plano, huella completa, mina con logica.
rem   Ctrl+F2 alterna V5 y V3 (la V4 esta en probar_piloto_cueva_v4.cmd) · Ctrl+F1 alterna el piloto y la base · Ctrl+1..7 salta de sala · Ins / Supr camara · Esc suelta el cursor
setlocal EnableExtensions DisableDelayedExpansion
set "GODOT=%GODOT_EXE%"
if not defined GODOT if exist "%~dp0godot_local.txt" set /p "GODOT="<"%~dp0godot_local.txt"
set "GODOT=%GODOT:"=%"
if not exist "%GODOT%" (
    echo No se encuentra Godot. Revisa tools\godot_local.txt.
    pause
    exit /b 1
)
"%GODOT%" --path "%~dp0.." res://laboratorios/piloto_cueva/PilotoCuevaV5.tscn
