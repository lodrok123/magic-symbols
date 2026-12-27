@echo off
rem probar_escudos.cmd - abre el nivel de prueba PtEscudos (bloqueo del escudo de madera y de metal: cuatro zonas, kit demo; Alt+F5 compara con el bloqueo de antes; Alt+1..4 salta de zona). 27/12/2026.
cd /d "%~dp0.."
start "" "tools\Godot_v4.7.2-stable_win64.exe" --path . res://escenas/PruebaPtEscudos.tscn
