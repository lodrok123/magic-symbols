@echo off
rem Z alterna el plano y la ilustracion.
cd /d "%~dp0.."
start "" "%~dp0Godot_v4.7.2-stable_win64.exe" --path . res://laboratorios/LabRevisionConceptos.tscn -- res://docs/conceptos/bosque01_campana_carballo
