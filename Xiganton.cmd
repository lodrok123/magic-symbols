@echo off
cd /d "E:\magic-symbols" || exit /b 1
start "" "tools\Godot_v4.7.2-stable_win64.exe" --path . --script res://herramientas/jugar_xiganton_cueva.gd -- arena
