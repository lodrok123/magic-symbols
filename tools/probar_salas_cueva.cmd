@echo off
rem Las dos salas dedicadas de la Cueva de Terra Fina (28/12/2026). Sin nada: la del haz. Con muro: la del muro, con el haz ya ganado.
setlocal EnableExtensions DisableDelayedExpansion
set "GODOT=%GODOT_EXE%"
if not defined GODOT if exist "%~dp0godot_local.txt" set /p "GODOT="<"%~dp0godot_local.txt"
set "GODOT=%GODOT:"=%"
if not exist "%GODOT%" (
    echo No se encuentra Godot. Revisa tools\godot_local.txt.
    pause
    exit /b 1
)
"%GODOT%" --path "%~dp0.." --script res://herramientas/jugar_salas_cueva.gd -- %*