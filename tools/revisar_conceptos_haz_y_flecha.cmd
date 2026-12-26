@echo off
rem Tanda de conceptos «haz_y_flecha» (18/12): la flecha golpea, el haz calienta. Laboratorio de revision de conceptos.
cd /d "%~dp0.."
start "" "%~dp0Godot_v4.7.2-stable_win64.exe" --path . res://laboratorios/LabRevisionConceptos.tscn -- res://docs/conceptos/haz_y_flecha
