@echo off
setlocal
cd /d "%~dp0"
set "APPDATA=%TEMP%\MagicSymbols-Deposito"
"tools\Godot_v4.7.2-stable_win64.exe" --path . res://laboratorios/DepositoCuatroElementos.tscn
if errorlevel 1 pause
