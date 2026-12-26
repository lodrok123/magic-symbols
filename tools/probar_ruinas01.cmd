@echo off
rem Ruinas 01, Gondemunde entera (22/12/2026), empezando con fuego y agua (el agua se gana en Monte Sumicio): tres obras (molino, pozo, antorchas), Torre da Hedra y tierra.
rem   La tierra abre el umbral del patio, que lleva al transito al pantano (fin de la demo).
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
