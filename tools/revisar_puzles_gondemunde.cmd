@echo off
rem Laboratorio de conceptos con las quince salas de Gondemunde (22/12/2026). Tecla J: fotos del juego.
setlocal EnableExtensions DisableDelayedExpansion
set "GODOT=%GODOT_EXE%"
if not defined GODOT if exist "%~dp0godot_local.txt" set /p "GODOT="<"%~dp0godot_local.txt"
set "GODOT=%GODOT:"=%"
if not exist "%GODOT%" (
    echo No se encuentra Godot. Revisa tools\godot_local.txt.
    pause
    exit /b 1
)
"%GODOT%" --path "%~dp0.." res://laboratorios/LabRevisionConceptos.tscn -- res://docs/conceptos/gondemunde_subniveles
