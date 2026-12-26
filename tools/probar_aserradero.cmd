@echo off
rem 25/12/2026 - La rampa del aserradero: sala de prueba con carros y balanza (lamina 2). No toca la ruta.
rem Prueba: godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_aserradero.gd
setlocal
set "RAIZ=%~dp0.."
set "GODOT=%GODOT_EXE%"
if "%GODOT%"=="" set /p GODOT=<"%~dp0godot_local.txt"
if not exist "%GODOT%" set "GODOT=%~dp0Godot_v4.7.2-stable_win64.exe"
if not exist "%GODOT%" (echo No se encuentra Godot. Revisa tools\godot_local.txt & pause & exit /b 1)
"%GODOT%" --path "%RAIZ%" res://escenas/PruebaPtAserradero.tscn
