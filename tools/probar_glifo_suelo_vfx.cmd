@echo off
rem Laboratorio de VFX con la comparativa de la trampa del glifo de Suelo puesta (Ctrl+G la quita y la pone).
setlocal EnableExtensions DisableDelayedExpansion
set "RAIZ=%~dp0.."
set "GODOT=%GODOT_EXE%"
if not exist "%GODOT%" set "GODOT="
if not defined GODOT if exist "%~dp0godot_local.txt" set /p "GODOT="<"%~dp0godot_local.txt"
if not exist "%GODOT%" set "GODOT=%~dp0Godot_v4.7.2-stable_win64.exe"
if not exist "%GODOT%" (echo No se encuentra Godot. Revisa tools\godot_local.txt o GODOT_EXE. & pause & exit /b 1)
"%GODOT%" --path "%RAIZ%" res://laboratorios/LabVfxComparativa3D.tscn -- glifo-suelo %*
