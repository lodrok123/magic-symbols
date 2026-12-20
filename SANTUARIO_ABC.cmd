@echo off
setlocal
cd /d "%~dp0"
set "APPDATA=%~dp0output\santuario_abc\appdata"
if not exist "%APPDATA%" mkdir "%APPDATA%"
set "MS_ESTILO_PINTADO=1"
if /I "%~1"=="medir" (
  "tools\Godot_v4.7.2-stable_win64.exe" --path . --disable-vsync --audio-driver Dummy --resolution 1600x900 --log-file "%APPDATA%\medicion.log" --script res://herramientas/medir_santuario_abc.gd
) else (
  "tools\Godot_v4.7.2-stable_win64.exe" --path . --resolution 1600x900 res://laboratorios/SantuarioABC.tscn
)
if errorlevel 1 exit /b 1
