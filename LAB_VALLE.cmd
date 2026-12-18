@echo off
setlocal
cd /d "%~dp0"
set "APPDATA=%TEMP%\MagicSymbols-Valle"
"tools\Godot_v4.7.2-stable_win64.exe" --path . res://laboratorios/ValleDeLosElementos.tscn
if errorlevel 1 pause
