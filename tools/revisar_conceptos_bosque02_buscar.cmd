@echo off
rem Puzle de buscar del Bosque 02 (18/12, opcion A: farol en via dentro de la ruina) en el laboratorio de revision. Tecla J: fotos del juego.
cd /d "%~dp0.."
start "" "%~dp0Godot_v4.7.2-stable_win64.exe" --path . res://laboratorios/LabRevisionConceptos.tscn -- res://docs/conceptos/bosque02_buscar
