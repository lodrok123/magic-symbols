@echo off
rem Sala oscura de prueba del canouro como jefe (12/12/2026): cuatro antorchas (fuego, duran 20 s) y un cofre con tres motes de luz (G).
setlocal EnableExtensions DisableDelayedExpansion
set "GODOT=%GODOT_EXE%"
if not defined GODOT if exist "%~dp0godot_local.txt" set /p "GODOT="<"%~dp0godot_local.txt"
set "GODOT=%GODOT:"=%"
if not exist "%GODOT%" (
    echo No se encuentra Godot. Revisa tools\godot_local.txt.
    pause
    exit /b 1
)
"%GODOT%" --path "%~dp0.." res://escenas/PruebaPtCanouroJefe.tscn
