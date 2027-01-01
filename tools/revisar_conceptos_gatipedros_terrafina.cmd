@echo off
rem Tanda de conceptos gatipedros_terrafina: Captura de Gatipedros en Terra Fina. Laboratorio de revision de conceptos.
cd /d "%~dp0.."
start "" "%~dp0Godot_v4.7.2-stable_win64.exe" --path . res://laboratorios/LabRevisionConceptos.tscn -- res://docs/conceptos/gatipedros_terrafina
