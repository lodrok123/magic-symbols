@echo off
setlocal
cd /d "%~dp0"
set "APPDATA=%TEMP%\MagicSymbols-Taller"
"tools\Godot_v4.7.2-stable_win64.exe" --path . res://laboratorios/TallerDeVinculos.tscn
if errorlevel 1 pause
