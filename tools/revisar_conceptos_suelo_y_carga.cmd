@echo off
rem Tanda de conceptos suelo_y_carga (28/12): cuatro salas que practican Suelo y Carga. Laboratorio de revision de conceptos.
cd /d "%~dp0.."
start "" "%~dp0Godot_v4.7.2-stable_win64.exe" --path . res://laboratorios/LabRevisionConceptos.tscn -- res://docs/conceptos/suelo_y_carga
