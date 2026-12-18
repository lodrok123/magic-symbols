@echo off
setlocal
cd /d "%~dp0"
set "APPDATA=%TEMP%\MagicSymbols-Fundicion"
"tools\Godot_v4.7.2-stable_win64.exe" --path . res://laboratorios/LaFundicion.tscn
if errorlevel 1 pause
