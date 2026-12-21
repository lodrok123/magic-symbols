@echo off
rem Tanda de conceptos haz_reactivos (19/12): puzles con reactivos pensados para el haz (toda la fila a la vez y sostener). Laboratorio de revision de conceptos.
cd /d "%~dp0.."
start "" "%~dp0Godot_v4.7.2-stable_win64.exe" --path . res://laboratorios/LabRevisionConceptos.tscn -- res://docs/conceptos/haz_reactivos
