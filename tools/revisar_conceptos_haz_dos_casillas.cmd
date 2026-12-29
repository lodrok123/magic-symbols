@echo off
rem Tanda de conceptos haz_dos_casillas: El haz de 2 casillas: dos salas del Bosque 01. Laboratorio de revision de conceptos.
cd /d "%~dp0.."
start "" "%~dp0Godot_v4.7.2-stable_win64.exe" --path . res://laboratorios/LabRevisionConceptos.tscn -- res://docs/conceptos/haz_dos_casillas
