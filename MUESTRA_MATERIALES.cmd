@echo off
setlocal
cd /d "%~dp0"
set "APPDATA=%~dp0output\muestra_materiales_2026-12-02\appdata"
if not exist "%APPDATA%" mkdir "%APPDATA%"
"%~dp0tools\Godot_v4.7.2-stable_win64.exe" --path "%~dp0." --resolution 1600x1000 res://escenas/PruebaMuestraMateriales.tscn --log-file "%~dp0output\muestra_materiales_2026-12-02\juego.log" %*
endlocal
