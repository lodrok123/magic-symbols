@echo off
rem Puzle de doble rebote del Bosque 01 (17/12) en el laboratorio de revision. Tecla J: fotos del juego.
cd /d "%~dp0.."
start "" "%~dp0Godot_v4.7.2-stable_win64.exe" --path . res://laboratorios/LabRevisionConceptos.tscn -- res://docs/conceptos/bosque01_doble_rebote
