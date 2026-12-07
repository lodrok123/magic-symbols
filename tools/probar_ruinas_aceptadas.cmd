@echo off
rem 6/12/2026: ruinas generadas con SOLO salas de puzle aceptadas en playtest (lote ruinas_aceptadas).
rem Regenerar (otra semilla en herramientas\generador_mapas\lotes\ruinas_aceptadas.json):
rem   godot --headless --path . --script res://herramientas/generar_ruinas_aceptadas.gd -- --exportar
cd /d "%~dp0.."
start "" "C:\Users\pablo\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe" --path . res://escenas/PruebaRuinasAceptadas01.tscn
