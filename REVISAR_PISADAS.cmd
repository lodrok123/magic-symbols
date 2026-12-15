@echo off
setlocal
cd /d "%~dp0"
set "GODOT_REVISION="
if exist "tools\godot_local.txt" set /p GODOT_REVISION=<"tools\godot_local.txt"
if not exist "%GODOT_REVISION%" set "GODOT_REVISION=%~dp0..\Godot_v4.7.2-stable_win64.exe"
if not exist "%GODOT_REVISION%" for %%G in (godot.exe Godot_v4.7.2-stable_win64.exe) do if exist "%%~$PATH:G" set "GODOT_REVISION=%%~$PATH:G"
if not exist "%GODOT_REVISION%" (
    echo No se encuentra Godot. Revisa tools\godot_local.txt
    pause
    exit /b 1
)
"%GODOT_REVISION%" --path "%~dp0." res://escenas/PruebaBosque01_v01.tscn
if errorlevel 1 pause
