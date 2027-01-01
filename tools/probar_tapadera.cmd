@echo off
rem probar_tapadera.cmd - abre el nivel de prueba PtTapadera (la tapadera de metal que se calienta y se suelta: seis zonas, kit demo; Alt+1..6 salta de zona; Alt+F6 repone los goblins de la zona; Alt+F2 apaga o enciende el calentarse; Alt+F10 compara el chorro corto y mantenido con el de antes). 27/12/2026.
cd /d "%~dp0.."
start "" "tools\Godot_v4.7.2-stable_win64.exe" --path . res://escenas/PruebaPtTapadera.tscn
