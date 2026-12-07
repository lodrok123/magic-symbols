@echo off
rem probar_ptcombate4.cmd - abre el nivel de playtest PtCombate4 (tres encuentros de JARRONES CARGADOS: la jarra de resina, agua en tinajas y humo y baba; kit demo). Lo escribe el Generador (6/12/2026).
cd /d "%~dp0.."
start "" "tools\Godot_v4.7.2-stable_win64.exe" --path . res://escenas/PruebaPtCombate4.tscn
