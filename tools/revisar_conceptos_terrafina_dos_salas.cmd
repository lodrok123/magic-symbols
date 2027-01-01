@echo off
rem Tanda de conceptos terrafina_dos_salas: Cueva de Terra Fina: la sala del haz y la sala del muro. Laboratorio de revision de conceptos.
cd /d "%~dp0.."
start "" "%~dp0Godot_v4.7.2-stable_win64.exe" --path . res://laboratorios/LabRevisionConceptos.tscn -- res://docs/conceptos/terrafina_dos_salas
