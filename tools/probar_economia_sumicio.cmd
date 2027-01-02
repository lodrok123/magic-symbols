@echo off
rem LA ECONOMIA DE PRUEBA DE MONTE SUMICIO (olla, setas y verduras en la tienda). Uso: tools\probar_economia_sumicio.cmd
rem 30 de oro y 2 de carne de jabali, junto a la olla. Partida vacia; no se guarda nada.
setlocal
set "RAIZ=%~dp0.."
set "GODOT=%GODOT_EXE%"
if "%GODOT%"=="" if exist "%~dp0godot_local.txt" set /p GODOT=<"%~dp0godot_local.txt"
if not exist "%GODOT%" set "GODOT=%~dp0Godot_v4.7.2-stable_win64.exe"
if not exist "%GODOT%" (echo No se encuentra Godot. Revisa tools\godot_local.txt & pause & exit /b 1)
"%GODOT%" --path "%RAIZ%" res://escenas/PruebaEconomiaSumicio.tscn
