@echo off
rem revisar_lugares_bosque.cmd - abre el laboratorio de conceptos con la tanda de lugares unicos del bosque (11/12/2026).
rem Aceptado / A cambiar / Rechazado y comentario en cada lugar. La tanda se regenera con: python herramientas\tanda_lugares_bosque.py
setlocal EnableExtensions DisableDelayedExpansion
set "GODOT=%GODOT_EXE%"
if not exist "%GODOT%" set "GODOT="
if not defined GODOT if exist "%~dp0godot_local.txt" set /p "GODOT="<"%~dp0godot_local.txt"
set "GODOT=%GODOT:"=%"
if not exist "%GODOT%" set "GODOT=%~dp0Godot_v4.7.2-stable_win64.exe"
start "" "%GODOT%" --path "%~dp0.." res://laboratorios/LabRevisionConceptos.tscn -- res://docs/conceptos/lugares_bosque
