@echo off
setlocal
cd /d "%~dp0"
set "APPDATA=%~dp0output\eco_app"
if not exist "%APPDATA%" mkdir "%APPDATA%"
"tools\Godot_v4.7.2-stable_win64.exe" --path . --resolution 1280x800 --log-file "%~dp0output\eco_demo.log" --script res://herramientas/prueba_eco.gd -- --demo
