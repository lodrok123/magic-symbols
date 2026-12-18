@echo off
rem Laboratorio general de fisicas: menu con todos los casos (15/12). Con un id abre ese caso: LAB_FISICAS.cmd montana
cd /d "%~dp0.."
if "%~1"=="" (start "" "%~dp0Godot_v4.7.2-stable_win64.exe" --path . res://laboratorios/LabFisicas.tscn) else (start "" "%~dp0Godot_v4.7.2-stable_win64.exe" --path . res://laboratorios/LabFisicas.tscn -- %1)
