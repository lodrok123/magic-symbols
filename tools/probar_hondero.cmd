@echo off
rem probar_hondero.cmd - abre la sala de prueba del goblin hondero (PtHondero): paginas puestas en 1..3, X cambia de tanda, Alt+R repite el combate. 28/12/2026.
cd /d "%~dp0.."
start "" "tools\Godot_v4.7.2-stable_win64.exe" --path . res://escenas/PruebaPtHondero.tscn
