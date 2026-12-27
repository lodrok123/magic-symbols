@echo off
rem probar_ia_goblins.cmd - abre el nivel de prueba PtIaGoblins (IA nueva de los goblins guerrero y arquero: cuatro zonas, kit demo; Alt+F8 compara con la de antes; Alt+1..4 salta de zona). 27/12/2026.
cd /d "%~dp0.."
start "" "tools\Godot_v4.7.2-stable_win64.exe" --path . res://escenas/PruebaPtIaGoblins.tscn
