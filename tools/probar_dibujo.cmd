@echo off
rem 21/12/2026 - Dibujar hechizos con gusto (tres tandas, docs\PROPUESTA_DIBUJO_SATISFACTORIO_2026-12-21.md). Abre un nivel de playtest con el libro verde: T abre el libro.
setlocal
set "RAIZ=%~dp0.."
set "GODOT=%GODOT_EXE%"
if "%GODOT%"=="" set /p GODOT=<"%~dp0godot_local.txt"
if not exist "%GODOT%" set "GODOT=%~dp0Godot_v4.7.2-stable_win64.exe"
if not exist "%GODOT%" (echo No se encuentra Godot. Revisa tools\godot_local.txt & pause & exit /b 1)
"%GODOT%" --path "%RAIZ%" res://escenas/PruebaPtNuevos1.tscn
