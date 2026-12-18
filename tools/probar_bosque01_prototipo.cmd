@echo off
rem 17/12/2026 - PROTOTIPO del Bosque 01 (kit del 17/12): se entra con fuego, flecha y haz (3 huecos); la piedra da el muro y la laxe el rebote.
rem HORNEADO el 17/12 para el ajuste fino: abre mundo\datos_nivel\Nivel_Bosque01Prototipo01.tscn (se edita con tools\editar_bosque01_prototipo.cmd).
rem Ya NO se regenera con crear_bosque01_prototipo.gd: el exportador se niega mientras exista el horneado (no pisa el ajuste a mano).
rem Prueba: godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_bosque01_prototipo.gd
setlocal
set "RAIZ=%~dp0.."
set "GODOT=%GODOT_EXE%"
if "%GODOT%"=="" set /p GODOT=<"%~dp0godot_local.txt"
if not exist "%GODOT%" set "GODOT=%~dp0Godot_v4.7.2-stable_win64.exe"
if not exist "%GODOT%" (echo No se encuentra Godot. Revisa tools\godot_local.txt & pause & exit /b 1)
if not exist "%RAIZ%\escenas\PruebaBosque01Prototipo01.tscn" (echo Falta el nivel: ejecuta herramientas\crear_bosque01_prototipo.gd & pause & exit /b 1)
"%GODOT%" --path "%RAIZ%" res://escenas/PruebaBosque01Prototipo01.tscn
