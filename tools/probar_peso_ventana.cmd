@echo off
rem 29/12/2026 - El peso tras la ventana (plantilla b2_peso_lejos), suelto y con el libro del Bosque 02. Alt+1: ir a la sala. Intro: revisarla. R: reiniciar.
rem Se regenera con: godot --headless --path . --script res://herramientas/crear_ptpesoventana.gd
setlocal
set "RAIZ=%~dp0.."
set "GODOT=%GODOT_EXE%"
if "%GODOT%"=="" if exist "%~dp0godot_local.txt" set /p GODOT=<"%~dp0godot_local.txt"
if not exist "%GODOT%" set "GODOT=%~dp0Godot_v4.7.2-stable_win64.exe"
if not exist "%GODOT%" (echo No se encuentra Godot. Revisa tools\godot_local.txt & pause & exit /b 1)
"%GODOT%" --path "%RAIZ%" res://escenas/PruebaPtPesoVentana.tscn
