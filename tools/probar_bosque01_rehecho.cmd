@echo off
rem 31/12/2026 - REVISION: el Bosque 01 rehecho en la nube, para compararlo con el de la ruta (tools\probar_haz_bosque01.cmd). No guarda partida.
rem Se entra con fuego, flecha, haz y muro; el rebote lo da la laxe. Las dos salidas vuelven al principio.
rem Prueba: tools\gd_claude.ps1 prueba_camino_transitable -Extra "RevBosque01Rehecho"
setlocal
set "RAIZ=%~dp0.."
set "GODOT=%GODOT_EXE%"
if "%GODOT%"=="" set /p GODOT=<"%~dp0godot_local.txt"
if not exist "%GODOT%" set "GODOT=%~dp0Godot_v4.7.2-stable_win64.exe"
if not exist "%GODOT%" (echo No se encuentra Godot. Revisa tools\godot_local.txt & pause & exit /b 1)
"%GODOT%" --path "%RAIZ%" res://escenas/PruebaRevBosque01Rehecho.tscn
