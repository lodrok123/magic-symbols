@echo off
rem 8/12/2026 - Revision de laminas de agua y tierra, tanda 1 (PtRevisionLaminas2). Alt + numero: entrada de cada sala. R: reiniciar.
rem 1 Puente en llamas - 2 Cuenco tras el muro - 3 Ni una gota de mas - 4 Camino de basalto - 5 Dragon del pasillo - 6 Trampa de vapor
rem 7 Ola que avanza - 8 Cuna y compuerta - 9 Pulso del otro lado - 10 Camino que nace - 11 Muro que despeja - 12 Muro de la esquina
setlocal
set "RAIZ=%~dp0.."
set "GODOT=%GODOT_EXE%"
if "%GODOT%"=="" set /p GODOT=<"%~dp0godot_local.txt"
if not exist "%GODOT%" set "GODOT=%~dp0Godot_v4.7.2-stable_win64.exe"
if not exist "%GODOT%" (echo No se encuentra Godot. Revisa tools\godot_local.txt & pause & exit /b 1)
if not exist "%RAIZ%\escenas\PruebaPtRevisionLaminas2.tscn" (echo Falta el mapa: ejecuta herramientas\generar_revision_meshy.gd con -- --exportar revision_laminas2 & pause & exit /b 1)
"%GODOT%" --path "%RAIZ%" res://escenas/PruebaPtRevisionLaminas2.tscn
