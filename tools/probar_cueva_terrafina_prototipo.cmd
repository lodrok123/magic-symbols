@echo off
rem 16/12/2026 - Prototipo de la Cueva de Terra Fina (guion de Pablo del 16/12): lote cueva_terrafina_v3, receta cueva_terrafina_v3. R: reiniciar.
rem Se regenera con: godot --headless --path . --script res://herramientas/crear_cueva_terrafina_v3.gd
setlocal
set "RAIZ=%~dp0.."
set "GODOT=%GODOT_EXE%"
if "%GODOT%"=="" set /p GODOT=<"%~dp0godot_local.txt"
if not exist "%GODOT%" set "GODOT=%~dp0Godot_v4.7.2-stable_win64.exe"
if not exist "%GODOT%" (echo No se encuentra Godot. Revisa tools\godot_local.txt & pause & exit /b 1)
if not exist "%RAIZ%\escenas\PruebaCuevaTerrafinaPrototipo01.tscn" (echo Falta el nivel: ejecuta herramientas\crear_cueva_terrafina_v3.gd & pause & exit /b 1)
"%GODOT%" --path "%RAIZ%" res://escenas/PruebaCuevaTerrafinaPrototipo01.tscn
