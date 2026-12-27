@echo off
rem probar_animaciones_chaman.cmd - abre el visor del chaman y el druida (escenas/PruebaChaman.tscn): teclas 5-0, T, V, R y C para los clips nuevos (27/12/2026).
cd /d "%~dp0.."
start "" "tools\Godot_v4.7.2-stable_win64.exe" --path . res://escenas/PruebaChaman.tscn
