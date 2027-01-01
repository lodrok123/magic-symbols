@echo off
rem probar_balance.cmd - abre el nivel de prueba PtBalance (balance del combate R1 a R5 y guerrero que corre: seis zonas, kit demo; Alt+F3 compara con lo de antes; Alt+1..6 salta de zona). 27/12/2026.
cd /d "%~dp0.."
start "" "tools\Godot_v4.7.2-stable_win64.exe" --path . res://escenas/PruebaPtBalance.tscn
