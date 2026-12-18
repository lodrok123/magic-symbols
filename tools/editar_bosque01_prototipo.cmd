@echo off
rem Bosque 01 (prototipo) en el EDITOR de Godot, para el ajuste fino (17/12/2026).
rem El nivel editable es mundo\datos_nivel\Nivel_Bosque01Prototipo01.tscn: suelo (GridMap), arboles del borde, decorado y marcadores
rem (braseros, goblins, salida). Lo que se toque ahi y se guarde (Ctrl+S) es lo que abre el juego.
rem Los puzles, las zonas y la camara siguen en mundo\datos_nivel\mapas\Bosque01Prototipo01.txt (lineas "; pieza", "; puzle", "; zona", "; camara").
rem Para jugarlo: tools\probar_bosque01_prototipo.cmd. No pulses F9 dentro del juego: volveria a hornear encima (deja copia).
start "" "%~dp0Godot_v4.7.2-stable_win64.exe" --path "%~dp0.." -e res://mundo/datos_nivel/Nivel_Bosque01Prototipo01.tscn
