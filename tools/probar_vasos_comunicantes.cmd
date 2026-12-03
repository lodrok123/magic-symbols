@echo off
setlocal
set "PROYECTO=%~dp0.."
set /p GODOT=<"%~dp0godot_local.txt"
if not exist "%GODOT%" set "GODOT=%~dp0Godot_v4.7.2-stable_win64.exe"
start "" "%GODOT%" --path "%PROYECTO%" --resolution 1600x1000 --windowed res://escenas/PruebaPtVasosComunicantes.tscn

