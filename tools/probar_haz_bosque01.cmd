@echo off
rem 29/12/2026 - El haz de 2 casillas en el Bosque 01: las dos salas de antorchas rehechas, en el nivel de la ruta.
rem Alt+2: Las cuatro antorchas del tronco. Alt+3: Las antorchas de la esquina. Alt+1: El vallecito.
rem Prueba: herramientas/prueba_bosque01_haz_esquina.gd
setlocal
set "RAIZ=%~dp0.."
set "GODOT=%GODOT_EXE%"
if "%GODOT%"=="" set /p GODOT=<"%~dp0godot_local.txt"
if not exist "%GODOT%" set "GODOT=%~dp0Godot_v4.7.2-stable_win64.exe"
if not exist "%GODOT%" (echo No se encuentra Godot. Revisa tools\godot_local.txt & pause & exit /b 1)
"%GODOT%" --path "%RAIZ%" res://escenas/PruebaCuestasBosque01.tscn
