@echo off
rem 18/12/2026 - Nivel de revision PtHazElementos: los cinco puzles de agua y tierra de la tanda haz_por_elemento (plantillas hz_*). R: reiniciar.
rem Se regenera con: godot --headless --path . --script res://herramientas/crear_pthazelementos.gd
setlocal
set "RAIZ=%~dp0.."
set "GODOT=%GODOT_EXE%"
if "%GODOT%"=="" set /p GODOT=<"%~dp0godot_local.txt"
if not exist "%GODOT%" set "GODOT=%~dp0Godot_v4.7.2-stable_win64.exe"
if not exist "%GODOT%" (echo No se encuentra Godot. Revisa tools\godot_local.txt & pause & exit /b 1)
if not exist "%RAIZ%\escenas\PruebaPtHazElementos.tscn" (echo Falta el nivel: ejecuta herramientas\crear_pthazelementos.gd & pause & exit /b 1)
"%GODOT%" --path "%RAIZ%" res://escenas/PruebaPtHazElementos.tscn
