@echo off
rem 25/12/2026 - Surco de la vibora (provisional). V: 1 o 3 viboras. U: surco Sutil, Normal o Marcado. Y: reiniciar. R no, porque cambia de consumible.
rem Prueba: godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_vibora_surco.gd
setlocal
set "RAIZ=%~dp0.."
set "GODOT=%GODOT_EXE%"
if "%GODOT%"=="" set /p GODOT=<"%~dp0godot_local.txt"
if not exist "%GODOT%" set "GODOT=%~dp0Godot_v4.7.2-stable_win64.exe"
if not exist "%GODOT%" (echo No se encuentra Godot. Revisa tools\godot_local.txt & pause & exit /b 1)
"%GODOT%" --path "%RAIZ%" res://escenas/PruebaPtViboraSurco.tscn
