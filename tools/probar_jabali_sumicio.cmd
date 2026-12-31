@echo off
rem 31/12/2026 - Bosque 02 de la ruta, junto al jabali del este y el sumicio que tiene al lado: su embestida tambien le hiere. F6: volver a la casilla.
setlocal
set "RAIZ=%~dp0.."
set "GODOT=%GODOT_EXE%"
if "%GODOT%"=="" if exist "%~dp0godot_local.txt" set /p GODOT=<"%~dp0godot_local.txt"
if not exist "%GODOT%" set "GODOT=%~dp0Godot_v4.7.2-stable_win64.exe"
if not exist "%GODOT%" (echo No se encuentra Godot. Revisa tools\godot_local.txt & pause & exit /b 1)
"%GODOT%" --path "%RAIZ%" res://escenas/ProbarSitio.tscn -- escena=res://escenas/PruebaBosqueProto02.tscn celda=84,44
