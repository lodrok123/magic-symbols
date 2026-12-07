@echo off
rem probar_ptcombate3.cmd - abre el nivel de playtest PtCombate3 (cinco encuentros de DEFENSA: devolver la flecha, rojo y morado, dos saltos, no solo cubrirse y la pagina prestada; kit demo). Lo escribe el Generador (5/12/2026).
cd /d "%~dp0.."
start "" "tools\Godot_v4.7.2-stable_win64.exe" --path . res://escenas/PruebaPtCombate3.tscn
