@echo off
rem ver_hondero.cmd - abre el laboratorio de humanoides con el goblin hondero disparando en bucle (clip DisparoHonda). Arrastrar = orbitar, rueda = zoom, Espacio = pausa, 5 = camara del juego; en el panel se cambia de clip y de velocidad. 28/12/2026.
cd /d "%~dp0.."
start "" "tools\Godot_v4.7.2-stable_win64.exe" --path . res://laboratorios/LabHumanoide3D.tscn -- goblin_hondero DisparoHonda
