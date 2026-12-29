@echo off
rem probar_haz_rebote.cmd - abre el nivel de prueba PtHazRebote (el haz que rebota en la pared: cuatro zonas, paginas puestas en 1..3, X cambia de tanda; Alt+F10 cambia el largo del haz, 2, 3 y 4 casillas; Alt+1..4 salta de zona). 28/12/2026.
cd /d "%~dp0.."
start "" "tools\Godot_v4.7.2-stable_win64.exe" --path . res://escenas/PruebaPtHazRebote.tscn
