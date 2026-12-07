@echo off
rem Playtest de los dos puzles de linea de la cueva (7/12/2026): «La fila que se apaga» (haz) y «Las raices que rebrotan» (muro de fuego).
rem   Alt+1 = las raices · Alt+2 = la fila. Documento: docs\PUZLES_LINEA_CUEVA_2026-12-07.md
setlocal EnableExtensions DisableDelayedExpansion
set "GODOT=%GODOT_EXE%"
if not defined GODOT if exist "%~dp0godot_local.txt" set /p "GODOT="<"%~dp0godot_local.txt"
set "GODOT=%GODOT:"=%"
if not exist "%GODOT%" (
    echo No se encuentra Godot. Revisa tools\godot_local.txt.
    pause
    exit /b 1
)
"%GODOT%" --path "%~dp0.." res://escenas/PruebaPtLineaCueva.tscn
