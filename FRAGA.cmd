@echo off
cd /d "%~dp0"
setlocal
set "APPDATA=%LOCALAPPDATA%\MagicSymbols-Fraga\Revision"
if not exist "%APPDATA%" mkdir "%APPDATA%"
if not exist "%APPDATA%" exit /b 1
set "GODOT=%GODOT_EXE%"
if not defined GODOT set /p "GODOT="<"tools\godot_local.txt"
"%GODOT%" --path . -- --fraga
