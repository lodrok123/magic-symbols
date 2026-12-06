@echo off
rem Concepto del pasadizo de Terra Fina (6/12/2026): ruinas abandonadas y cueva, linea y barrera legendarias, y el elemental del bosque al final.
rem   WASD mover - raton apuntar - el libro como en la demo - Esc suelta el cursor
setlocal EnableExtensions DisableDelayedExpansion
set "GODOT=%GODOT_EXE%"
if not defined GODOT if exist "%~dp0godot_local.txt" set /p "GODOT="<"%~dp0godot_local.txt"
set "GODOT=%GODOT:"=%"
if not exist "%GODOT%" (
    echo No se encuentra Godot. Revisa tools\godot_local.txt.
    pause
    exit /b 1
)
"%GODOT%" --path "%~dp0.." res://escenas/PruebaPasadizoTerraFina.tscn
