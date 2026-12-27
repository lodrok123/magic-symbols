@echo off
rem probar_haz_corto.cmd - abre el nivel de prueba PtHazCorto (haz corto con dano sostenido y guerrero que corre: cuatro zonas, kit demo; Alt+F10 compara con el haz de antes; Alt+1..4 salta de zona). 27/12/2026.
cd /d "%~dp0.."
start "" "tools\Godot_v4.7.2-stable_win64.exe" --path . res://escenas/PruebaPtHazCorto.tscn
