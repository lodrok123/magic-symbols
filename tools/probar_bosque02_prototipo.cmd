@echo off
rem 19/12/2026 - PROTOTIPO del Bosque 02 (kit bosque02): se entra con fuego, flecha, haz, muro y rebote (3 huecos); el apostadero da buscar y la nota del portón.
rem Se regenera con: godot --headless --path . --script res://herramientas/crear_bosque02_prototipo.gd
rem Prueba: godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_bosque02_prototipo.gd
setlocal
set "RAIZ=%~dp0.."
set "GODOT=%GODOT_EXE%"
if "%GODOT%"=="" set /p GODOT=<"%~dp0godot_local.txt"
if not exist "%GODOT%" set "GODOT=%~dp0Godot_v4.7.2-stable_win64.exe"
if not exist "%GODOT%" (echo No se encuentra Godot. Revisa tools\godot_local.txt & pause & exit /b 1)
if not exist "%RAIZ%\escenas\PruebaBosque02Prototipo01.tscn" (echo Falta el nivel: ejecuta herramientas\crear_bosque02_prototipo.gd & pause & exit /b 1)
"%GODOT%" --path "%RAIZ%" res://escenas/PruebaBosque02Prototipo01.tscn
