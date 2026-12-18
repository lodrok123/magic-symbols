@echo off
rem Tanda de conceptos del Bosque 01: puzles que no se pasan con flecha (17/12) en el laboratorio de revision
cd /d "%~dp0.."
start "" "%~dp0Godot_v4.7.2-stable_win64.exe" --path . res://laboratorios/LabRevisionConceptos.tscn -- res://docs/conceptos/bosque01_sin_flecha
