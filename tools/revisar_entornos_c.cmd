@echo off
setlocal
cd /d "%~dp0.."
"tools\Godot_v4.7.2-stable_win64.exe" --path . res://laboratorios/LabRevisionConceptos.tscn -- res://docs/conceptos/entornos_c
if errorlevel 1 pause
