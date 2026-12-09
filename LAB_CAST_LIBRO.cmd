@echo off
rem 9/12: el lab de VFX con el modo CASTEO CON LIBRO puesto (Ctrl+L dentro del lab hace lo mismo). Concepto del video de Kling del 9/12.
rem 1 frente (fuego) · 2 arriba (agua) · 3 suelo (tierra) · Espacio = apuntar (moja la pagina) / Espacio otra vez = soltar · Intro = todo seguido · Retroceso cancela
rem T ritmo juego / ritmo video · K pausa · L camara lenta · raton dcho. gira, rueda acerca.
cd /d "%~dp0"
set /p GODOT_REVISION=<tools\godot_local.txt
"%GODOT_REVISION%" --path "%~dp0." res://laboratorios/LabVfxComparativa3D.tscn -- cast-libro
