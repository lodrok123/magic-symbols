@echo off
rem Laboratorio de alturas (8/12/2026): -1 foso y poza, 0, +1 y +2 con el acabado C de las paredes (docs\CONCEPTO_ALTURAS_2026-12-08.md).
rem   probar_lab_alturas.cmd            bosque
rem   probar_lab_alturas.cmd cueva      cueva
rem   probar_lab_alturas.cmd ruinas     ruinas
rem   Ctrl+F1 alterna antes (como hoy) y despues (acabado C). El resto, las teclas del juego.
setlocal EnableExtensions DisableDelayedExpansion
set "GODOT=%GODOT_EXE%"
if not defined GODOT if exist "%~dp0godot_local.txt" set /p "GODOT="<"%~dp0godot_local.txt"
set "GODOT=%GODOT:"=%"
if not exist "%GODOT%" (
    echo No se encuentra Godot. Revisa tools\godot_local.txt.
    pause
    exit /b 1
)
set "ESCENA=res://laboratorios/lab_alturas/LabAlturasBosque.tscn"
if /i "%~1"=="cueva" set "ESCENA=res://laboratorios/lab_alturas/LabAlturasCueva.tscn"
if /i "%~1"=="ruinas" set "ESCENA=res://laboratorios/lab_alturas/LabAlturasRuinas.tscn"
"%GODOT%" --path "%~dp0.." %ESCENA%