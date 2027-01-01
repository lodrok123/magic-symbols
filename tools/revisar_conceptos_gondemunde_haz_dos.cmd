@echo off
rem Tanda de conceptos gondemunde_haz_dos: El haz de 2 casillas: dos salas de Gondemunde. Laboratorio de revision de conceptos.
cd /d "%~dp0.."
start "" "%~dp0Godot_v4.7.2-stable_win64.exe" --path . res://laboratorios/LabRevisionConceptos.tscn -- res://docs/conceptos/gondemunde_haz_dos
