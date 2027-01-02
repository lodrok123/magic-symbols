@echo off
rem 02/01/2027 - Bosque 01 de la ruta, al empezar la vereda de las zarzas y justo antes de la campana (MS-1184). F6: volver a la casilla.
setlocal
set "RAIZ=%~dp0.."
set "GODOT=%GODOT_EXE%"
if "%GODOT%"=="" if exist "%~dp0godot_local.txt" set /p GODOT=<"%~dp0godot_local.txt"
if not exist "%GODOT%" set "GODOT=%~dp0Godot_v4.7.2-stable_win64.exe"
if not exist "%GODOT%" (echo No se encuentra Godot. Revisa tools\godot_local.txt & pause & exit /b 1)
"%GODOT%" --path "%RAIZ%" res://escenas/ProbarSitio.tscn -- escena=res://escenas/Bosque01C.tscn celda=31,82
