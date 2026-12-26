@echo off
rem El Canouro en la cabana de Leonardo (25/12/2026): abre la casa justo antes de la escena. Espacio la omite, R la repite.
rem   Las partidas de esta prueba no tocan las de verdad.
setlocal EnableExtensions DisableDelayedExpansion
set "GODOT=%GODOT_EXE%"
if not defined GODOT if exist "%~dp0godot_local.txt" set /p "GODOT="<"%~dp0godot_local.txt"
set "GODOT=%GODOT:"=%"
if not exist "%GODOT%" (
    echo No se encuentra Godot. Revisa tools\godot_local.txt.
    pause
    exit /b 1
)
"%GODOT%" --path "%~dp0.." --script res://herramientas/jugar_canouro_cabana.gd -- %1
