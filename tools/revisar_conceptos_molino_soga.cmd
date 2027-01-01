@echo off
rem Tanda de conceptos molino_soga: El molino: donde va la soga. Laboratorio de revision de conceptos.
cd /d "%~dp0.."
start "" "%~dp0Godot_v4.7.2-stable_win64.exe" --path . res://laboratorios/LabRevisionConceptos.tscn -- res://docs/conceptos/molino_soga
