@echo off
rem probar_cebo.cmd - abre la sala de prueba PtCebo (el cebo: fuego + Suelo junto al brasero, el goblin lo pisa y la reja se abre; kit de Gondemunde mas suelo, Carga, rebote y buscar; Alt+F6 repone la sala). 28/12/2026.
cd /d "%~dp0.."
start "" "tools\Godot_v4.7.2-stable_win64.exe" --path . res://escenas/PruebaPtCebo.tscn
