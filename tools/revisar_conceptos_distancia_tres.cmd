@echo off
rem Tanda de conceptos distancia_tres: La distancia cuenta: tres puzles de Gondemunde. Laboratorio de revision de conceptos.
cd /d "%~dp0.."
start "" "%~dp0Godot_v4.7.2-stable_win64.exe" --path . res://laboratorios/LabRevisionConceptos.tscn -- res://docs/conceptos/distancia_tres
