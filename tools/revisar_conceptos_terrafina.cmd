@echo off
rem Tanda de conceptos del prototipo de la Cueva de Terra Fina (16/12) en el laboratorio de revision
cd /d "%~dp0.."
start "" "%~dp0Godot_v4.7.2-stable_win64.exe" --path . res://laboratorios/LabRevisionConceptos.tscn -- res://docs/conceptos/terrafina_1612
