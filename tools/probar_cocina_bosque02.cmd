@echo off
setlocal
cd /d "%~dp0.."
set "APPDATA=%LOCALAPPDATA%\MagicSymbols-Cocina\Bosque02"
if not exist "%APPDATA%" mkdir "%APPDATA%"
if not exist "%APPDATA%" exit /b 1
set "GODOT=%GODOT_EXE%"
if not defined GODOT set "GODOT=%CD%\tools\Godot_v4.7.2-stable_win64.exe"
"%GODOT%" --path . res://escenas/PruebaBosqueProto02.tscn
