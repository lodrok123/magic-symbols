@echo off
rem Cabaña pintada con los árboles por distancia. Tecla L: original <-> por distancia.
rem Radio (u) opcional: CABANA_ARBOLES_DISTANCIA.cmd 24
if not "%~1"=="" set ARBOLES_DISTANCIA=%~1
"%~dp0tools\Godot_v4.7.2-stable_win64.exe" --path "%~dp0." res://laboratorios/CabanaArbolesDistancia.tscn
if errorlevel 1 pause
