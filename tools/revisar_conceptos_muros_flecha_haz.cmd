@echo off
rem Tanda de conceptos muros_flecha_haz: Paredes que doblan el tiro: parejas de Flecha y Haz. Laboratorio de revision de conceptos.
cd /d "%~dp0.."
start "" "%~dp0Godot_v4.7.2-stable_win64.exe" --path . res://laboratorios/LabRevisionConceptos.tscn -- res://docs/conceptos/muros_flecha_haz
