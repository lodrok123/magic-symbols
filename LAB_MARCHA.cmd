@echo off
rem 15/12/2026: lab de los clips de marcha. Abre la sala de magia con un panel: Alt+1..Alt+6 enciende y apaga cada bloque mientras juegas.
setlocal
cd /d "%~dp0"
set "GODOT_REVISION="
if exist "tools\godot_local.txt" set /p GODOT_REVISION=<"tools\godot_local.txt"
if not exist "%GODOT_REVISION%" set "GODOT_REVISION=%~dp0..\Godot_v4.7.2-stable_win64.exe"
if not exist "%GODOT_REVISION%" (
    echo No se encuentra Godot. Revisa tools\godot_local.txt
    pause
    exit /b 1
)
"%GODOT_REVISION%" --path "%~dp0." --script res://herramientas/lab_marcha.gd
if errorlevel 1 pause
