@echo off
rem Ruinas 01, Gondemunde dentro del juego (20/12/2026): llegada, barrio, carcel y patio con la jugadora, el libro y la camara del juego.
rem   Sin puzles todavia. La rampa de la Torre da Hedra esta cerrada abajo. La salida del patio lleva a Ruinas 02, que aun no existe.
setlocal EnableExtensions DisableDelayedExpansion
set "GODOT=%GODOT_EXE%"
if not defined GODOT if exist "%~dp0godot_local.txt" set /p "GODOT="<"%~dp0godot_local.txt"
set "GODOT=%GODOT:"=%"
if not exist "%GODOT%" (
    echo No se encuentra Godot. Revisa tools\godot_local.txt.
    pause
    exit /b 1
)
"%GODOT%" --path "%~dp0.." res://escenas/PruebaRuinas01.tscn
