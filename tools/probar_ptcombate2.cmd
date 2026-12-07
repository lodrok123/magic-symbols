@echo off
rem probar_ptcombate2.cmd - abre el nivel de playtest PtCombate2 (seis encuentros de combate con ventaja de escenario, kit demo: fuego, agua y tierra). Lo escribe el Generador (5/12/2026).
cd /d "%~dp0.."
start "" "tools\Godot_v4.7.2-stable_win64.exe" --path . res://escenas/PruebaPtCombate2.tscn
