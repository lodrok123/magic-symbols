@echo off
setlocal EnableExtensions DisableDelayedExpansion
set "GODOT=%GODOT_EXE%"
if not defined GODOT if exist "%~dp0godot_local.txt" set /p "GODOT="<"%~dp0godot_local.txt"
set "GODOT=%GODOT:"=%"
if not exist "%GODOT%" (
    echo Revisa GODOT_EXE o tools\godot_local.txt.
    pause
    exit /b 1
)
"%GODOT%" --path "%~dp0.." res://escenas/PruebaTerraFina.tscn
