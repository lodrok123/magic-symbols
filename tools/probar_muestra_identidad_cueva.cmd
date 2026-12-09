@echo off
rem Sala de muestra de la identidad de la Cueva de Terra Fina (7/12/2026): sala del cofre de la linea con rostro, arcos y savia.
rem   Ctrl+F2 muestra / sin muestra - Ctrl+F1 luz piloto / base - Ctrl+F3 volver a la sala - Ins camara - Esc suelta el cursor
setlocal EnableExtensions DisableDelayedExpansion
set "GODOT=%GODOT_EXE%"
if not defined GODOT if exist "%~dp0godot_local.txt" set /p "GODOT="<"%~dp0godot_local.txt"
set "GODOT=%GODOT:"=%"
if not exist "%GODOT%" (
    echo No se encuentra Godot. Revisa tools\godot_local.txt.
    pause
    exit /b 1
)
"%GODOT%" --path "%~dp0.." res://laboratorios/identidad_cueva/MuestraIdentidadCueva.tscn
